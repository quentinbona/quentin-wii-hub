![Wii Hub by Quentin Bona — a wireless homebrew launcher for macOS](docs/masthead.svg)

# Wii Hub

A native SwiftUI launcher for sending homebrew from an Apple Silicon Mac to an original Wii. Open the Homebrew Channel, choose an app, and follow the transfer in **Activity**. For disc mods, Wii Hub can also serve Storm Island files from your Mac using a read-only RiiFS server.

[Download for Apple Silicon](https://github.com/quentinbona/quentin-wii-hub/releases/download/v1.0.0/Wii-Hub-1.0.0-macOS-arm64.zip) · [Quick start](#quick-start) · [Storm Island](docs/storm-island.md) · [Troubleshooting](#troubleshooting) · [Design](DESIGN.md) · [Changelog](CHANGELOG.md)

![Wii Hub showing the app library, Riivolution controls and recent activity](docs/launcher.png)

## Quick start

You need an Apple Silicon Mac running macOS 14 or later, Homebrew Python 3.11 or later at `/opt/homebrew/bin/python3`, and a Wii with the [Homebrew Channel](https://wiibrew.org/wiki/Homebrew_Channel) installed. Connect both devices to the same trusted local network.

1. Download and unzip the [Mac release](https://github.com/quentinbona/quentin-wii-hub/releases/tag/v1.0.0). Open Terminal, type `cd ` with a trailing space, drag the extracted folder into Terminal and press **Return**.
2. In the Homebrew Channel, press **HOME** to find the Wii’s IPv4 address. Find the Mac’s address under **System Settings → Wi-Fi → Details → TCP/IP**.
3. Replace both example addresses below and run the commands in that folder. Configuration replaces any previous Wii Hub address settings.

```sh
/opt/homebrew/bin/python3 Launcher/configure.py --wii 10.0.0.20 --mac 10.0.0.10
open "Wii Hub.app"
```

4. Return to the Homebrew Channel’s main screen. When its network icon lights up, choose **Send a file** or a catalog app on the Mac. Allow local network access if macOS asks.

The download is ad hoc signed and has no Apple notarization. If macOS blocks it, [build from source](#development) and run the configuration command above from the cloned folder.

Wii Hub sends one executable into memory without installing a channel or changing the Wii System Menu. The transfer works without an SD card or USB drive. Some apps still need storage for assets or saves.

For Storm Island, supply your original Wii Sports Resort disc and obtain the mod and Riivolution from their publishers. The [disc setup guide](docs/storm-island.md) covers the additional tools and files.

## Library

| Control | What happens |
| --- | --- |
| **Send a file** | Checks the layout of a trusted Wii `.dol` or PowerPC `.elf` up to 16 MiB and sends it using the [Wiiload](https://wiibrew.org/wiki/Wiiload) protocol. |
| **Games** | Offers [WiiPhysics](https://oscwii.org/library/app/WiiPhysics), [WiiSPACE](https://oscwii.org/library/app/WiiSPACE), and [WiiX-Ball](https://oscwii.org/library/app/WiiX-Ball). |
| **Utilities** | Offers [Controller Test](https://oscwii.org/library/app/VC_Test) and [240p Test Suite](https://oscwii.org/library/app/240pSuite). |
| **Launch Riivolution** | Starts or reuses RiiFS, sends your local Riivolution executable, and checks for a fresh XML request. [Set up disc mods first](docs/storm-island.md). |
| **Activity** | Shows recent uploads and the latest RiiFS log entries. |

On first use, a catalog entry asks before downloading its executable from Open Shop Channel. Wii Hub checks the published MD5 for that release to catch unexpected file changes. This is a consistency check, not a security guarantee. Only send software you trust.

## Local data

Wii Hub keeps settings in `~/WiiMods/settings.json`, downloads in `~/WiiMods/Hub Library/`, and the server log in `~/WiiMods/riifs.log`. Keep these private. If your router changes either IP, stop RiiFS, quit Wii Hub, repeat the configuration command and reopen the app.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Dark Homebrew Channel network icon | Exit and reopen the channel. Press **HOME** to confirm the IP before sending. |
| Upload interrupted | Dismiss the error on the Wii, return to the channel and retry once its network icon lights up. Wiiload uses TCP 4299. |
| RiiFS shows **Listening** | The Mac is waiting for Riivolution. **Connected** means a file session exists. Neither state measures Homebrew Channel readiness. |
| Port busy | Another process owns port 1137. Wii Hub leaves it running. Stop it from the app that started it. |
| Checksum mismatch | Check the linked catalog page for an updated release. The launcher refuses to send a changed binary. |

## Development

Install Xcode Command Line Tools and the Python runtime listed above, then run the following in Terminal.

```sh
git clone https://github.com/quentinbona/quentin-wii-hub.git
cd quentin-wii-hub
python3 -B Launcher/test_hub.py
zsh Launcher/build.sh
codesign --verify --deep --strict "Wii Hub.app"
```

The offline tests use synthetic executables and a simulated receiver. They exercise packet framing, connection retries, cache checks and server ownership. They cannot confirm that a game boots on a physical Wii.

The [QB Design System](https://github.com/quentinbona/qb-design-system) supplies the visual conventions. This project is independent of Nintendo, Riivolution, Open Shop Channel and the Storm Island team. Game images, mod assets and third-party executables are excluded.


## License

The [MIT license](LICENSE) covers Quentin Bona’s original Wii Hub code. Upstream RiiFS code shown in [the patch](tools/riifs.patch) remains subject to its original terms. Third-party apps, mods, games and trademarks belong to their respective owners.
