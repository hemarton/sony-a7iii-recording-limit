# Recording Limit Unlock for Sony A7 III (macOS)

> [!IMPORTANT]
> **Works only with this combination:**
> - **Camera:** Sony A7 III (ILCE-7M3), firmware 4.04. No other camera.
> - **Computer:** a Mac with Apple silicon (M1 or newer), macOS 14 Sonoma or newer. Not Intel Macs, Windows or Linux.
>
> If either doesn't match, this tool is not for you.
>
> `HU` **Csak ezzel a párosítással működik:** Sony A7 III (ILCE-7M3) 4.04-es firmware-rel, és Apple chipes (M1 vagy újabb) Mac macOS 14 vagy újabb rendszerrel. Más kamerán, Intel Macen, Windowson és Linuxon nem működik.

A Mac app that raises the Sony A7 III (ILCE-7M3) video recording limit from 29m50s to 13h01m, using the camera's service mode. You download it, open it and follow the steps on screen, in English or Hungarian. No Terminal needed.

This is a fork of [markwienands/sony-a7iii-recording-limit](https://github.com/markwienands/sony-a7iii-recording-limit). It adds the Mac app and fixes that were needed on a European A7 III (see [Changes in this fork](#changes-in-this-fork)).

<p align="center"><img src="docs/screenshot.png" width="720" alt="The app's Camera report screen after a read-only check: ILCE-7M3, region CX62201_CEC, current limit 00:29:50, proposed limit 13:01:00"></p>

> [!WARNING]
> **Unofficial and at your own risk.** An interrupted or wrong write could damage your camera's settings or make it unusable, and may affect your warranty. The settings copies this tool saves are not a guaranteed recovery. Not affiliated with or endorsed by Sony. If that is not acceptable, use an external HDMI recorder instead.

*Magyarul: [lent](#magyarul).*

## Only for the Sony A7 III (ILCE-7M3)

**This tool works only with the A7 III.** It checks the model and the settings version and refuses any other camera. Don't try to adapt it to another body.

Why the A7 III needs its own tool:

- **Where the limit came from.** Under EU customs rules, a camera that could record 30 minutes or more in one clip counted as a video camera, which carried a higher import duty. To stay in the cheaper "still camera" category, manufacturers capped recording at just under 30 minutes, worldwide.
- **Older Sony cameras already have a fix.** Cameras that run Sony's installable PlayMemories Camera Apps, roughly those released up to 2016 (such as the A7 II, A7S II, A7R II and A6500), can remove the limit with the [OpenMemories-Tweak](https://github.com/ma1co/OpenMemories-Tweak) app.
- **The A7 III fell in between.** Released in 2018, it no longer supports PlayMemories Camera Apps, so that fix can't be installed. It also came out before the EU dropped the duty on camcorders under the expanded WTO Information Technology Agreement, and Sony never removed the limit by firmware update. Newer Sony bodies, designed after that change, don't need a workaround.

This tool uses the camera's service mode instead, the method found by [Sony-PMCA-RE](https://github.com/ma1co/Sony-PMCA-RE), to change only the recording-limit setting.

## Before you start

- Update the camera to firmware 4.04 with Sony's own updater.
- Use a fully charged battery. A memory card is not needed, because the settings are in the camera's own memory. If a card is in the camera, back it up first.
- Use a tested USB data cable in good condition, plugged directly into the Mac, not through a hub. Do not move the camera or the cable while the app is working.
- On the camera, set USB Connection to **Mass Storage** and Power Save Start Time to 30 minutes. USB LUN Setting can be Single or Multi.
- Close Sony software (Imaging Edge, the firmware updater) and disconnect other cameras.

## Install and use the app

1. Download the zip from [Releases](../../releases) and double-click it to unzip. Move the app to your Applications folder.
2. Open the app. It is not notarized by Apple, so macOS blocks it the first time:
   - **macOS 15 Sequoia or newer:** macOS says it can't verify the app. Click **Done**. Open **System Settings → Privacy & Security**, scroll down to the Security section, click **Open Anyway** (shown for about an hour after the first try), enter your Mac password, then click **Open** in the warning that follows.
   - **macOS 14 Sonoma:** right-click (or Control-click) the app, choose **Open**, then click **Open** again.

   After this, the app opens normally.
3. Follow the steps in the app. **Try a demo** rehearses the whole flow without a camera. **Help & sources** opens the full guide in the app's language.

The app first reads the camera and changes nothing. If you continue, it writes only after you type `EXTEND` (or `UNDO`), and it repeats every check before writing; the camera can stay connected. After a successful write it asks you to restart the camera once and checks again, to prove the new limit survived switching off. At the end of every session it unmounts the camera's drives (its built-in PMHOME drive and any cards), so macOS doesn't warn about a disk that wasn't ejected when you switch the camera off.

**Why it asks for your password:** on macOS, talking to the camera's USB service interface needs administrator rights. A "Recording Limit Unlock" prompt asks for your Mac password and passes it straight to `sudo`, which runs the app's bundled helper as root. The password is not stored or logged. You can read the helper's source in [`desktop.py`](desktop.py) and the launcher in [`Mac/Flow.swift`](Mac/Flow.swift).

The app opens in Hungarian on a Mac set to Hungarian and in English otherwise. You can switch at lower left.

## After the change

Record a test clip of at least 35 minutes in the format you intend to use, and play it back. Heat, battery and card space can still end a recording. Don't leave the camera unattended during long recordings.

## Troubleshooting

| Problem | What helps |
|---|---|
| macOS won't open the app | See step 2 of [Install and use the app](#install-and-use-the-app). |
| "Connect exactly one Sony camera" | Switch the camera on, set USB Connection to Mass Storage, connect only one camera, directly to the Mac. |
| "USB communication failed" | Close Sony software, try another known-good cable and USB port, then try again. |
| "Stored settings has unexpected differences" | The camera changes a few runtime bytes after every start. Small differences are allowed; a different recording limit or settings layout is not. Keep the log and open an issue, without attaching backups. |

## Tested configurations

| | Original author | This fork |
|---|---|---|
| Camera | ILCE-7M3, firmware 4.04 | ILCE-7M3, firmware 4.04 |
| Region code | `CX62201_AP2` | `CX62201_CEC` (Europe) |
| Settings version | `37114_13.2026020901` | `37114_13.2026020901` |
| Mass Storage USB ID | `054C:0C01` | `054C:0C02` |
| Computer | Apple silicon Mac, Python 3.9 (command line) | Apple silicon Mac, macOS 26 (Mac app) |
| Result | Read 13h01m after a reconnect, then recorded past 30 minutes | Read 13h01m after a restart, then recorded 4K past 1 hour |

Both are single cameras. The tool refuses any other model or settings version. An earlier write by the same method on firmware 3.01 did not survive a restart; the reason is unknown.

The read-only check was also tested with USB LUN Setting Single and Multi, and without a memory card.

**Not yet tried on a real camera:** Undo; Extend straight after the check without reconnecting (the successful Extend above used a reconnect in between); Extend without a memory card (the successful Extend had a card inserted); the save-to-disk fallback; a settings reset; recording in HD; macOS 14 and 15.

## Privacy

Settings copies and logs contain your camera's **serial number**. The app keeps them in private `A7-Limit-` folders under `/Users/Shared`; After a check, **Last backup** in the app opens that session's folder. Never attach these files to an issue or post them publicly.

## How it works

The app reads the camera's whole settings block, changes the three limit bytes and the checksum, writes the block back, and compares. Every command goes through an allowlist: a check can only read; a write allows one exact payload, once, and at most one save. Because the whole block is written back, a counter that changes in the moment between reading and writing can be set back. The app rebuilds the payload from the latest read just before writing to keep that window short.

## Changes in this fork

- Mac app (SwiftUI) with a guided flow, a demo mode, an English and Hungarian interface, a guide in both languages and a bundled offline runtime.
- Accepts Mass Storage USB product ID `0x0C02` as well as `0x0C01`.
- Reads the macOS disk and USB registry correctly on macOS 26.
- Allows the small runtime differences the camera makes between its memory and stored settings copies, and between restarts. The recording limit, camera identity and settings layout must still match exactly.
- Runs the helper with `sudo` and a password prompt instead of an AppleScript administrator prompt. The AppleScript route could not open the camera's USB interface on macOS 26.
- One restart instead of three; the camera's drives are unmounted again at the end of each session; no memory card needed.

## For developers

### Build the app yourself

You need an Apple silicon Mac, the Xcode Command Line Tools (`xcode-select --install`, which also provides Git and Swift) and [uv](https://docs.astral.sh/uv/getting-started/installation/). The build was tested on macOS 26 with Swift 6.2; the app it makes runs on macOS 14 or newer. The first run downloads the pinned Sony-PMCA-RE source, Python 3.13.18 and the pinned build packages.

    bash Mac/bootstrap.sh    # Sony-PMCA-RE at a pinned commit plus the patch in patches/,
                             # Python 3.13.18 (via uv) and Mac/build-pins.txt, all inside this folder
    bash Mac/package.sh      # build, sign ad hoc, self-test, zip

`Mac/package.sh` writes the app and the zip next to this repository folder, not inside it. Like the release, the build is ad hoc signed and not notarized.

Tests, after `Mac/bootstrap.sh`:

    output/portable/bin/python -I tests/test_desktop.py
    output/portable/bin/python -I tests/test_offline.py

### Command-line tool

The original author's command-line tool is still included. It needs Terminal and Python 3. This fork changed it to accept USB ID `0x0C02` and to retry opening the USB connection once, and shares its code with the app's helper, but has not run the command-line version on a camera.

    ./setup.sh
    ./run.sh check     # read-only

Follow the prompts. Continue only if `check` shows `ILCE-7M3`, the settings version above and `0h 29m 50s`, for both memory and the stored copy.

    ./run.sh write

Type `YES` only if it shows 4 or 5 bytes changing and `from 0h29m50s to 13h01m00s`. Then don't touch the camera, cable or Mac until `FINISHED`.

| You see | Do this |
|---|---|
| `STORED VERIFIED` | Power switch off, wait 10 seconds, unplug. Restart and run `./run.sh check`; it should say 13h. |
| `NOT STORED`, `A write WAS attempted`, or any error after `YES` | Leave the camera on and connected. Do not retry. Keep the log. |
| `Nothing was written`, or an error before `YES` | No settings were written. |

`./run.sh undo` puts 29m50s back. The command-line tool keeps settings copies and logs in `backups/` and `logs/`, which Git ignores.

## Credits and license

- [Sony-PMCA-RE](https://github.com/ma1co/Sony-PMCA-RE) by ma1co, which found the setting and the service-mode protocol.
- [sony-a7iii-recording-limit](https://github.com/markwienands/sony-a7iii-recording-limit) by markwienands, the command-line tool this fork is based on.
- Written with AI coding assistants (Codex, Claude Code).

MIT License, see [LICENSE](LICENSE). Bundled third-party components and their licenses are listed in [THIRD_PARTY.md](THIRD_PARTY.md). Sony, Alpha and A7 are trademarks of Sony Group Corporation; they are used here only to say which camera this tool works with.

## Magyarul

**Csak a Sony A7 III-hoz (ILCE-7M3) és Apple chipes Machez (M1 vagy újabb, macOS 14 vagy újabb).** Más Sony kamerával az eszköz nem működik, és nem is próbálkozik vele. A háttér: az EU vámszabályai szerint az a fényképezőgép, amely egyhuzamban legalább 30 percet tud rögzíteni, videokamerának számított, és magasabb vám terhelte, ezért a gyártók 30 perc alatt korlátozták a felvételt. A régebbi, telepíthető PlayMemories Camera appokat futtató Sony gépeken (nagyjából a 2016-ig megjelent modellek) ez az [OpenMemories-Tweak](https://github.com/ma1co/OpenMemories-Tweak) appal feloldható. A 2018-as A7 III már nem futtat ilyen appokat, de még azelőtt készült, hogy az EU megszüntette volna a videokamerák vámját, és a Sony szoftverfrissítéssel sem oldotta fel a korlátot. Ezért ez az eszköz a kamera szervizmódján keresztül csak a felvételi korlát beállítását módosítja.

Az app a Sony A7 III (ILCE-7M3) videófelvételi korlátját 29 perc 50 másodpercről 13 óra 1 percre emeli. Letöltöd, megnyitod, és a képernyőn végigvezet a lépéseken; Terminálra nincs szükség. **Nem hivatalos, nem a Sony terméke, és saját felelősségre használható.** Egy megszakított vagy hibás írás használhatatlanná teheti a kamerát, és érintheti a garanciát.

- **Kipróbált beállítás:** ILCE-7M3, 4.04-es firmware, `CX62201_CEC` (európai) régió, Apple chipes Mac, macOS 26. Utána 4K-ban egy órán túl is rögzített.
- **Előkészítés:** frissítsd a firmware-t 4.04-re, és töltsd fel teljesen az akkut. Kártya nem kell; ha van a gépben, előtte mentsd. Kipróbált, jó állapotú USB-adatkábelt használj, közvetlenül a Machez csatlakoztatva, és működés közben ne mozgasd a kamerát és a kábelt. A kamera USB-kapcsolati beállítása legyen **Mass Storage** (háttértár). Zárd be a Sony programjait.
- **Telepítés:** töltsd le a zipet a [Releases](../../releases) oldalról, bontsd ki dupla kattintással, és tedd az appot az Alkalmazások mappába. Az appot az Apple nem hitelesítette, ezért első indításkor a macOS letiltja:
  - **macOS 15 Sequoia vagy újabb:** kattints a **Kész** gombra, majd nyisd meg a **Rendszerbeállítások → Adatvédelem és biztonság** oldalt, görgess le a Biztonság részhez, kattints a **Megnyitás mindenképp** gombra (az első próbálkozás után nagyjából egy óráig látható), add meg a Mac jelszavadat, majd a következő figyelmeztetésben kattints a **Megnyitás** gombra.
  - **macOS 14 Sonoma:** jobb kattintással (vagy Control-kattintással) válaszd a **Megnyitás** parancsot, majd kattints újra a **Megnyitás** gombra.
- **Használat:** a részletes leírást az appban a **Súgó és források** gomb nyitja meg, az app nyelvén. A **Kipróbálás** menüben kamera nélkül is végigpróbálhatod a folyamatot.
- **Jelszó:** a kamera USB-eléréséhez rendszergazdai jog kell. A „Recording Limit Unlock” ablak a Mac jelszavát közvetlenül a `sudo` parancsnak adja át, nem tárolja és nem naplózza.
- **Adatvédelem:** a mentések és naplók tartalmazzák a kamera sorozatszámát. Ne oszd meg őket, és ne csatold őket hibajelentéshez.
