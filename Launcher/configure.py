"""Write machine-local settings. Never store network addresses in the app bundle."""
import argparse
import ipaddress
import json
from pathlib import Path


def address(text):
    ip = ipaddress.IPv4Address(text)
    if not any(ip in ipaddress.ip_network(block) for block in
               ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")):
        raise argparse.ArgumentTypeError("Use a private IPv4 address on your LAN.")
    return str(ip)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--wii", required=True, type=address)
    parser.add_argument("--mac", required=True, type=address)
    options = parser.parse_args()
    if options.mac == options.wii:
        parser.error("The Mac and Wii need different addresses.")
    root = Path.home() / "WiiMods"
    (root / "review").mkdir(parents=True, exist_ok=True)
    dest = root / "settings.json"
    dest.write_text(json.dumps(vars(options), indent=2) + "\n")
    print("Saved", dest)
