"""Apply the local-only RiiFS changes to a temporary copy of the upstream 1.03 sources."""
import argparse
from pathlib import Path
import subprocess
import tempfile


def build(source, output):
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        files = []
        for name in ("BigEndianConverter", "Connection", "EndianReader",
                     "LittleEndianConverter", "Pair", "Program", "Server", "Util"):
            filename = name + ".cs"
            files.append(filename)
            (work / filename).write_text((source / filename).read_text(encoding="utf-8-sig"))
        patch = Path(__file__).resolve().with_name("riifs.patch")
        subprocess.run(["patch", "-p1", "-F", "0", "-i", str(patch)], cwd=work, check=True)
        subprocess.run(["mcs", "-out:" + str(output.resolve()), *files], cwd=work, check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Folder containing Server.cs")
    args = parser.parse_args()
    target = Path.home() / "WiiMods/server/RiiFS-Wii.exe"
    if target.exists():
        parser.error("Move the existing server executable aside before rebuilding.")
    build(args.source, target)
    print("Built", target)
