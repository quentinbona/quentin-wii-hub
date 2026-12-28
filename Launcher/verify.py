"""Check the extracted XF layout without downloading or modifying any game data."""
from pathlib import Path
import xml.etree.ElementTree as ET


def verify(root):
    xml = root / "riivolution/WiiSportsResort.XML"
    if root.is_symlink() or any(p.is_symlink() for p in root.rglob("*")):
        raise ValueError("Symlinks are not allowed in the shared directory.")
    doc = ET.parse(xml)
    patches = {p.attrib["id"]: p for p in doc.findall("patch")}
    required = {"RTZ1", "hotli"}
    if not required.issubset(patches) or len(patches) != len(doc.findall("patch")):
        raise ValueError("Expected unique Storm Island XF patches.")
    for item in doc.findall(".//choice/patch"):
        if item.attrib["id"] not in patches:
            raise ValueError("Unknown patch " + item.attrib["id"])
    missing = []
    for name, patch in patches.items():
        for element in patch:
            ref = element.get("external") or element.get("valuefile")
            if not ref or element.tag == "savegame":
                continue
            path = root / ref[1:] if ref.startswith("/") else xml.parent / ref
            if not path.resolve().is_relative_to(root.resolve()):
                raise ValueError("Invalid external path")
            if element.tag == "folder":
                exists = path.is_dir() and any(path.iterdir())
            else:
                exists = path.is_file() and path.stat().st_size > 0
            if not exists:
                missing.append((name, ref))
    for name, ref in missing:
        print(name, ref)
    if any(name in required | {"NTSCDiscAudio"} for name, _ in missing):
        raise ValueError("Missing required patch files.")


if __name__ == "__main__":
    verify(Path.cwd() / "StormIsland")
