# Storm Island over Wi-Fi

[Back to Wii Hub](../README.md)

Use an original Wii Sports Resort disc, a compatible Wii, and your own copies of [Riivolution](https://riivolution.github.io/wiki/Riivolution/), [Storm Island XF](https://gamebanana.com/mods/322739), and the [RiiFS C# v1.03 source](https://riivolution.github.io/wiki/RiiFS/). Basic homebrew uploads work without this setup.

## Prepare the Mac

Complete the [launcher setup](../README.md#quick-start) first. Extract the mod locally. Place the two mod folders directly under `StormIsland` so they act as the root of the network filesystem.

```text
~/WiiMods/
├── settings.json
├── boot.elf                     Riivolution
├── server/
│   └── RiiFS-Wii.exe            built below
└── StormIsland/
    ├── riivolution/
    │   ├── WiiSportsResort.XML
    │   └── codehandler.bin
    └── WSR/
        └── MainPatch/
```

Use Mono with `mcs` available on PATH and `mono` at `/opt/homebrew/bin/mono`. From the repository root, point the build tool to the extracted folder containing `Server.cs`.

```sh
python3 tools/build_server.py "$HOME/Downloads/Riifs-server-cs/source"
python3 tools/disc_audio.py
```

The server build applies [a patch](../tools/riifs.patch) to a temporary copy of upstream source. It restricts file connections and discovery replies to the configured Wii address, prevents renames in read-only mode, and exits a failed connection instead of repeatedly logging the same exception. Stop the server before changing settings or files. Use a trusted LAN and keep TCP and UDP port 1137 off the public internet.

The second command is optional for US discs. It adds **NTSC Disc Audio** to the XF menu, skipping the bulk textures and music folder replacements. It preserves the original choices and saves a copy at `~/WiiMods/review/original-XF.xml`. To undo it, restore that backup to `StormIsland/riivolution/WiiSportsResort.XML` while the server is stopped.

## Launch

1. Insert the disc and open the Homebrew Channel on the Wii.
2. On your Mac choose **Launch Riivolution**. Check Activity for a patch request.
3. On a US disc, select **NTSC Disc Audio** if installed, or **NTSC** for the complete assets. Set **Home Button Song** to **Enabled**. Leave other options disabled for the first test.
4. Choose **Launch**. Keep your Mac awake with the lid open. A black screen can occur while files are streaming. Check Activity for new read requests.
5. Exit the game before pressing **Stop server**. A server started by Wii Hub stays running after the window closes and prevents idle sleep until stopped.

External save redirection needs writable storage. Leave **SaveStates** off. Normal in-game progress can still update your Wii save. The XF release used during development had missing optional file references. Run the following from the repository root to list them locally.

```sh
checker="$PWD/Launcher/verify.py"
(cd ~/WiiMods && python3 "$checker")
```
