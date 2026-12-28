"""Local Wii Hub helper. Runs in ~/WiiMods, never executes downloaded Wii programs on macOS."""
from pathlib import Path
import json
from configure import address
import fcntl, hashlib, os, signal, socket, struct, subprocess as sp, sys, time, zlib
from contextlib import contextmanager
ROOT = Path.cwd()
CACHE = ROOT / 'Hub Library'
LOG = ROOT / 'riifs.log'
EXE = ROOT / 'server/RiiFS-Wii.exe'

def settings():
    try:
        values = json.loads((ROOT / 'settings.json').read_text())
        return (address(values['wii']), address(values['mac']))
    except Exception as error:
        raise ValueError('Run Launcher/configure.py with your Wii and Mac addresses.') from error
LIMIT = 16 * 1024 ** 2
CAT = {'WiiPhysics': 'd87a151ba2ef1af61afeb6cc710954e3', 'WiiSPACE': 'e442a85fb01a8f5f9d48eb0d1f3cb17d', 'WiiX-Ball': 'f05d89adb51493cd590ac582864fccad', 'VC_Test': '6b4c56dd8a6a73428f8b421c467ab1ec', '240pSuite': 'feeed7800507697eea43951742537c5d'}

def check(ok, msg):
    if not ok:
        raise ValueError(msg)

@contextmanager
def lock(name):
    with (ROOT / 'review' / name).open('a') as f:
        try:
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise ValueError('Another operation is running. Wait for it to finish.')
        yield

def lsof(*args):
    p = sp.run(['/usr/sbin/lsof', '-nP', *args], capture_output=True, text=True, timeout=5)
    return p.stdout

def status():
    WII, MAC = settings()
    p = lsof('-t', '-iTCP:1137', '-sTCP:LISTEN').strip()
    if not p:
        return 'Off'
    if not p.isdigit() or 'n' + str(EXE) not in lsof('-a', '-p', p, '-d', 'txt', '-Fn').splitlines():
        return 'Port busy'
    lines = lsof('-a', '-p', p, '-iTCP:1137')
    if MAC + ':1137 (LISTEN)' not in lines:
        return 'Port busy'
    if '->' + WII + ':' in lines and '(ESTABLISHED)' in lines:
        return 'Connected'
    return 'Listening'

def server():
    WII, MAC = settings()
    with lock('hub-server.lock'):
        state = status()
        check(state != 'Port busy', 'Port 1137 belongs to another server.')
        if state != 'Off':
            return
        print('Checking Storm Island files…')
        result = sp.run([sys.executable, str(Path(__file__).with_name('verify.py'))], capture_output=True, timeout=15)
        check(result.returncode == 0, 'Storm Island check failed. Check verify.py and the patch files.')
        check(EXE.is_file(), 'Run tools/build_server.py to build the read-only server.')
        with LOG.open('ab') as f:
            proc = sp.Popen(['/opt/homebrew/bin/mono', str(EXE), '-r', str(ROOT / 'StormIsland'), '1137'], env=dict(os.environ, HUB_MAC=MAC, HUB_WII=WII), stdin=sp.DEVNULL, stdout=f, stderr=f, start_new_session=True)
        for _ in range(25):
            time.sleep(0.16)
            check(proc.poll() is None, 'RiiFS exited. Check the server log and Mac IP ' + MAC + '.')
            if status() in ('Listening', 'Connected') and lsof('-t', '-iTCP:1137', '-sTCP:LISTEN').strip() == str(proc.pid) and lsof('-a', '-p', str(proc.pid), '-iUDP:1137'):
                sp.Popen(['/usr/bin/caffeinate', '-i', '-w', str(proc.pid)], stdin=sp.DEVNULL, stdout=sp.DEVNULL, stderr=sp.DEVNULL, start_new_session=True)
                return
        if proc.poll() is None:
            proc.terminate()
        raise ValueError('Could not confirm RiiFS on TCP and UDP 1137.')

def stop():
    with lock('hub-server.lock'):
        pid = lsof('-t', '-iTCP:1137', '-sTCP:LISTEN').strip()
        if not pid:
            return
        check(pid.isdigit() and status() in ('Listening', 'Connected') and ('n' + str(EXE) in lsof('-a', '-p', pid, '-d', 'txt', '-Fn').splitlines()), 'Refusing to stop an unrelated server.')
        os.kill(int(pid), signal.SIGTERM)
        for _ in range(20):
            time.sleep(0.15)
            if status() == 'Off':
                return
        raise ValueError('Port 1137 is still in use.')

def obtain(key):
    dest = CACHE / key / 'boot.dol'
    expected = CAT[key]
    if not dest.exists():
        print('Downloading from Open Shop Channel…')
        dest.parent.mkdir(parents=True, exist_ok=True)
        url = f'https://hbb1.oscwii.org/unzipped_apps/{key}/apps/{key}/boot.dol'
        tmp = dest.with_suffix('.part')
        p = sp.run(['/usr/bin/curl', '-fsSL', '--proto', '=https', '--max-time', '75', '--max-filesize', str(LIMIT), '-o', str(tmp), url], capture_output=True, text=True)
        check(p.returncode == 0, 'Download failed. ' + p.stderr.strip())
        check(hashlib.md5(tmp.read_bytes()).hexdigest() == expected, 'Download differs from the listed release. Nothing sent.')
        tmp.replace(dest)
    check(hashlib.md5(dest.read_bytes()).hexdigest() == expected, 'Cached file failed its checksum. Nothing sent.')
    return dest

def packet(path):
    check(path.is_file() and 256 <= path.stat().st_size <= LIMIT, 'Select a Wii executable up to 16 MiB.')
    data = path.read_bytes()
    suffix = path.suffix.lower()
    if suffix == '.elf':
        check(data[:6] == b'\x7fELF\x01\x02' and data[18:20] == b'\x00\x14', 'Expected a 32-bit PowerPC Wii ELF.')
    elif suffix == '.dol':
        offsets = struct.unpack_from('>18I', data)
        sizes = struct.unpack_from('>18I', data, 144)
        check(any(sizes[:7]) and all((o >= 256 and o + s <= len(data) for o, s in zip(offsets, sizes) if s)), 'Invalid DOL section table.')
    else:
        raise ValueError('Choose a .dol or .elf file.')
    args = ('boot' + suffix).encode() + b'\x00\x00'
    buf = zlib.compress(data, 6)
    return struct.pack('>4sBBHII', b'HAXX', 0, 5, len(args), len(buf), len(data)) + buf + args

def send(blob):
    WII, _ = settings()
    for i in range(1, 5):
        print(f'Connecting to Homebrew Channel · {i}/4')
        try:
            sock = socket.create_connection((WII, 4299), timeout=4)
            break
        except OSError:
            if i == 4:
                raise ValueError('Open Homebrew Channel. Press HOME and check for ' + WII + '.')
            time.sleep(2)
    with sock:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 32768)
        sock.settimeout(20)
        try:
            for i in range(0, len(blob), 4096):
                sock.sendall(blob[i:i + 4096])
                if i % 32768 == 0:
                    print('PROGRESS', i * 100 // len(blob))
                time.sleep(0.012)
            sock.shutdown(socket.SHUT_WR)
        except OSError as e:
            raise ValueError('Upload interrupted. Dismiss the Wii error, reopen Homebrew Channel and retry. ' + str(e))
    print('PROGRESS 100')

def launch(key):
    settings()
    with lock('send.lock'):
        storm = key == 'storm'
        if storm:
            path = ROOT / 'boot.elf'
            check(path.is_file(), 'Place Riivolution boot.elf in ~/WiiMods first.')
            server()
            pos = LOG.stat().st_size
        elif key in CAT:
            path = obtain(key)
        else:
            path = Path(key)
        print('Preparing ' + path.name)
        send(packet(path))
        if storm:
            print('Sent. Waiting for Riivolution to request the XML…')
            with LOG.open('rb') as f:
                f.seek(pos)
                for _ in range(45):
                    if b'WiiSportsResort.XML' in f.read(262144):
                        print('Patch requested. Select NTSC Disc Audio if available, enable Home Button Song, then Launch.')
                        return
                    time.sleep(1)
            print('Sent. No patch request seen yet. Check your Wii screen.')
        else:
            print('Upload sent. Check your Wii screen.')
if __name__ == '__main__':
    try:
        action = sys.argv[1]
        if action == 'status':
            print(status())
        elif action == 'start':
            server()
            print('Read-only server ready. Keep your Mac awake.')
        elif action == 'stop':
            stop()
            print('Server stopped.')
        elif action == 'launch':
            launch(sys.argv[2])
    except Exception as e:
        print('ERROR ' + str(e))
        sys.exit(1)
