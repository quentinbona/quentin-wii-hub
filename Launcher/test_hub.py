import unittest, tempfile, contextlib, io, struct
from unittest.mock import patch, MagicMock
from pathlib import Path
import hub

@patch.object(hub, 'settings', return_value=('wii.test', 'mac.test'))
class TestHub(unittest.TestCase):

    def test_sender(self, addresses):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'boot.elf'
            payload = b'\x7fELF\x01\x02' + bytes(12) + b'\x00\x14' + bytes(range(256)) * 50
            path.write_bytes(payload)
            data = hub.packet(path)
            self.assertEqual(struct.unpack('>4sBBHII', data[:16]), (b'HAXX', 0, 5, 10, len(data) - 26, len(payload)))
            self.assertEqual(hub.zlib.decompress(data[16:-10]), payload)
            self.assertEqual(data[-10:], b'boot.elf\x00\x00')
        sock = MagicMock()
        with patch.object(hub.socket, 'create_connection', side_effect=[TimeoutError(), sock]), patch.object(hub.time, 'sleep'), contextlib.redirect_stdout(io.StringIO()) as out:
            hub.send(data)
        self.assertEqual(data, b''.join((call.args[0] for call in sock.sendall.call_args_list)))
        self.assertIn('PROGRESS 100', out.getvalue())

    def test_dol(self, addresses):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / 'sample.dol'
            path.write_bytes(bytes(512))
            with self.assertRaises(ValueError):
                hub.packet(path)
            b = bytearray(512)
            struct.pack_into('>I', b, 0, 256)
            struct.pack_into('>I', b, 144, 256)
            path.write_bytes(b)
            self.assertEqual(hub.zlib.decompress(hub.packet(path)[16:]), b)

    def test_invalid_cache(self, addresses):
        with tempfile.TemporaryDirectory() as d, patch.object(hub, 'CACHE', Path(d)):
            path = Path(d) / 'WiiPhysics' / 'boot.dol'
            path.parent.mkdir()
            path.write_bytes(b'bad')
            with self.assertRaises(ValueError):
                hub.obtain('WiiPhysics')

    def test_wrong_pid(self, addresses):
        with tempfile.TemporaryDirectory() as d, patch.object(hub, 'ROOT', Path(d)), patch.object(hub, 'lsof', return_value='111'), patch.object(hub.os, 'kill') as k:
            (Path(d) / 'review').mkdir()
            with self.assertRaises(ValueError):
                hub.stop()
            k.assert_not_called()

    def test_refused(self, addresses):
        with patch.object(hub.socket, 'create_connection', side_effect=ConnectionRefusedError()), patch.object(hub.time, 'sleep'), contextlib.redirect_stdout(io.StringIO()):
            with self.assertRaisesRegex(ValueError, 'Homebrew Channel'):
                hub.send(b'1234')
if __name__ == '__main__':
    unittest.main()
