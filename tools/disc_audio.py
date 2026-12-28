"""Add a lighter XF launch choice to a local XML, keeping the original in review/."""
import copy
from pathlib import Path
import xml.etree.ElementTree as ET


def add_choice(root):
    path = root / "StormIsland/riivolution/WiiSportsResort.XML"
    raw = path.read_bytes()
    tree = ET.fromstring(raw)
    patch = tree.find("patch[@id='RTZ1']")
    option = tree.find(".//option[choice]")
    if tree.find("patch[@id='NTSCDiscAudio']") is not None:
        print("NTSC Disc Audio is already present.")
        return
    if patch is None or option is None or option.find("choice/patch[@id='RTZ1']") is None:
        raise ValueError("Expected the Storm Island XF NTSC layout.")
    lite = copy.deepcopy(patch)
    lite.set("id", "NTSCDiscAudio")
    for child in list(lite):
        if child.tag == "folder" or child.get("external", "").lower().endswith(".brstm"):
            lite.remove(child)
    if len(lite.findall("file")) != 7:
        raise ValueError("Unexpected XF file list. Leaving the XML untouched.")
    choice = b'        <choice name="NTSC Disc Audio"><patch id="NTSCDiscAudio" /></choice>\n'
    output = raw.replace(b"      </option>", choice + b"      </option>", 1)
    output = output.replace(b"</wiidisc>", ET.tostring(lite) + b"</wiidisc>")
    parsed = ET.fromstring(output)
    if parsed.find(".//option/choice/patch[@id='NTSCDiscAudio']") is None:
        raise ValueError("Unexpected XML formatting.")
    backup = root / "review/original-XF.xml"
    backup.parent.mkdir(exist_ok=True)
    if not backup.exists():
        backup.write_bytes(raw)
    if backup.read_bytes() != raw:
        raise ValueError("Backup differs from current XML. No change made.")
    temporary = backup.with_suffix(".tmp")
    with temporary.open("xb") as f:
        f.write(output)
    temporary.replace(path)
    print("Added NTSC Disc Audio. Original XML saved in", backup)


if __name__ == "__main__":
    add_choice(Path.home() / "WiiMods")
