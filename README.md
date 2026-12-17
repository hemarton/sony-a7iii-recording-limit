# Recording Limit Unlock for Sony A7 III (macOS)

> [!IMPORTANT]
> **Works only with this combination:**
> - **Camera:** Sony A7 III (ILCE-7M3), firmware 4.04. No other Sony camera, not even the A7R III, A7S III or A7 IV.
> - **Computer:** a Mac with Apple silicon (M1 or newer), macOS 14 Sonoma or newer. Not Intel Macs, Windows or Linux.
>
> If either doesn't match, this tool is not for you.
>
> **Csak ezzel a párosítással működik:** Sony A7 III (ILCE-7M3) 4.04-es firmware-rel, és Apple chipes (M1 vagy újabb) Mac macOS 14 vagy újabb rendszerrel. Más kamerán, Intel Macen, Windowson és Linuxon nem működik.

Raises the Sony A7 III (ILCE-7M3) video recording limit from 29m50s to 13h01m, using the camera's service mode. It comes as a Mac app with a step-by-step guide in English and Hungarian, and as the original command-line tool.

This is a fork of [markwienands/sony-a7iii-recording-limit](https://github.com/markwienands/sony-a7iii-recording-limit). It adds the macOS app and fixes that were needed on a European A7 III (see [Changes in this fork](#changes-in-this-fork)).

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

## Tested configurations

| | Original author | This fork |
|---|---|---|
| Camera | ILCE-7M3, firmware 4.04 | ILCE-7M3, firmware 4.04 |
| Region code | `CX62201_AP2` | `CX62201_CEC` (Europe) |
| Settings version | `37114_13.2026020901` | `37114_13.2026020901` |
| Mass Storage USB ID | `054C:0C01` | `054C:0C02` |
| Computer | Apple silicon Mac, Python 3.9 (command line) | Apple silicon Mac, macOS 26 (Mac app) |
| Result | Read 13h01m after a reconnect, then recorded past 30 minutes | Read 13h01m after a reconnect, then recorded 4K past 1 hour |

Both are single cameras. The tool refuses any other model or settings version. An earlier write by the same method on firmware 3.01 did not survive a restart; the reason is unknown.

**Not yet tried on a real camera:** Undo, the save-to-disk fallback, a settings reset, and recording in HD. Intel Macs, Windows and Linux are not supported.

## Before you start

- Update to firmware 4.04 with Sony's own updater.
- Use a fully charged battery. If a memory card is in the camera, back it up first.
- Use a tested USB data cable in good condition, plugged directly into the Mac, not through a hub. Do not move the camera or the cable while the tool is working.
- On the camera, set USB Connection to **Mass Storage** and Power Save Start Time to 30 minutes.
- USB LUN Setting can be Single or Multi; both were tested. A memory card is not needed: the settings are in the camera's own memory, and the read-only check was tested without a card. Extend was tested with a card inserted.
- Close Sony software (Imaging Edge, the firmware updater) and disconnect other cameras.

## Mac app

Requires an Apple silicon Mac with macOS 14 or newer. Everything it needs is bundled: no Terminal, Python or Homebrew.

1. Download the zip from [Releases](../../releases), unzip it and move the app to Applications.
2. The app is not notarized by Apple. The first time, right-click it and choose **Open**, then confirm. If macOS still refuses, open System Settings → Privacy & Security and choose **Open Anyway**.
3. Follow the steps in the app. **Try a demo** rehearses the whole flow without a camera. **Help & sources** opens the full instructions.

The app first reads the camera and changes nothing. If you continue, it writes only after a typed confirmation (`EXTEND` or `UNDO`), and repeats every check before writing; the camera can stay connected. After a successful write it asks you to restart the camera once and checks again, to prove the new limit survived switching off. At the end of every session it unmounts the camera's drives (its built-in PMHOME drive and any cards) again, so macOS doesn't warn about a disk that wasn't ejected when you switch the camera off.

**Why it asks for your password:** on macOS, talking to the camera's USB service interface needs administrator rights. A "Recording Limit Unlock" prompt asks for your Mac password and passes it straight to `sudo`, which runs the bundled helper as root. The password is not stored or logged. You can read the helper's source in [`desktop.py`](desktop.py) and the launcher in [`Mac/Flow.swift`](Mac/Flow.swift).

The app opens in Hungarian on a Mac set to Hungarian and in English otherwise. You can switch at lower left.

### Build it yourself

    ./setup.sh               # fetch Sony-PMCA-RE at a pinned commit, apply the patch
    bash Mac/package.sh      # build, sign ad hoc, self-test, zip

`Mac/package.sh` expects the portable Python runtime and Homebrew libraries used for the release build; see `Mac/engine.sh` and `Mac/build-pins.txt`.

## Command line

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

`./run.sh undo` puts 29m50s back.

## After the change

Record for 35 minutes in the format you intend to use, and play the clip back. Heat, battery and card space can still end a recording. Don't leave the camera unattended during long recordings.

## Troubleshooting

| Problem | What helps |
|---|---|
| "Connect exactly one Sony camera" | Use Mass Storage mode, one camera, a direct cable. Some units report USB ID `054C:0C02`; this fork accepts it. |
| "USB communication failed" | Close Sony software, try another known-good cable and port, then reconnect. |
| "Stored settings has unexpected differences" | The camera changes some runtime bytes after every start. Small differences are allowed; a different recording limit or layout is not. Keep the log and open an issue without attaching backups. |

## How it works

It reads the whole settings block, changes the three limit bytes and the checksum, writes the block back, and compares. Every command goes through an allowlist: `check` can only read; `write` allows one exact payload, once, and at most one save. Because the whole block is written back, a counter that changes in the moment between reading and writing can be set back. The app rebuilds the payload from the latest read just before writing to keep that window short.

## Changes in this fork

- macOS app (SwiftUI) with a guided flow, a demo mode, an English and Hungarian interface, and a bundled offline runtime.
- Accepts Mass Storage USB product ID `0x0C02` as well as `0x0C01`.
- Reads the macOS disk and USB registry correctly on macOS 26.
- Allows the small runtime differences the camera makes between its memory and stored settings copies, and between restarts. The recording limit, camera identity and settings layout must still match exactly.
- Runs the helper with `sudo` and a password prompt instead of an AppleScript administrator prompt. The AppleScript route could not open the camera's USB interface on macOS 26.

## Privacy

Settings copies and logs contain your camera's **serial number**. The app keeps them in private `A7-Limit-` folders under `/Users/Shared`; the command line keeps them in `backups/` and `logs/`, which Git ignores. Never attach these files to an issue or post them publicly.

## Credits and license

- [Sony-PMCA-RE](https://github.com/ma1co/Sony-PMCA-RE) by ma1co, which found the setting and the service-mode protocol.
- [sony-a7iii-recording-limit](https://github.com/markwienands/sony-a7iii-recording-limit) by markwienands, the command-line tool this fork is based on.
- Written with AI coding assistants (Codex, Claude Code).

MIT License, see [LICENSE](LICENSE). Bundled third-party components and their licenses are listed in [THIRD_PARTY.md](THIRD_PARTY.md). Sony, Alpha and A7 are trademarks of Sony Group Corporation; they are used here only to say which camera this tool works with.

## Magyarul

**Csak a Sony A7 III-hoz (ILCE-7M3) és Apple chipes Machez (M1 vagy újabb, macOS 14 vagy újabb).** Más Sony kamerával az eszköz nem működik, és nem is próbálkozik vele. A háttér: az EU vámszabályai szerint az a fényképezőgép, amely egyhuzamban legalább 30 percet tud rögzíteni, videokamerának számított, és magasabb vám terhelte, ezért a gyártók 30 perc alatt korlátozták a felvételt. A régebbi, telepíthető PlayMemories Camera appokat futtató Sony gépeken (nagyjából a 2016-ig megjelent modellek) ez az [OpenMemories-Tweak](https://github.com/ma1co/OpenMemories-Tweak) appal feloldható. A 2018-as A7 III már nem futtat ilyen appokat, de még azelőtt készült, hogy az EU megszüntette volna a videokamerák vámját, és a Sony szoftverfrissítéssel sem oldotta fel a korlátot. Ezért ez az eszköz a kamera szervizmódján keresztül csak a felvételi korlát beállítását módosítja.

A Sony A7 III (ILCE-7M3) videófelvételi korlátját 29 perc 50 másodpercről 13 óra 1 percre emeli a kamera szervizmódján keresztül. **Nem hivatalos, nem a Sony terméke, és saját felelősségre használható.** Egy megszakított vagy hibás írás használhatatlanná teheti a kamerát, és érintheti a garanciát.

- **Kipróbált beállítás:** ILCE-7M3, 4.04-es firmware, `CX62201_CEC` (európai) régió, Apple chipes Mac, macOS 26. Utána 4K-ban egy órán túl is rögzített.
- **Előkészítés:** frissítsd a firmware-t 4.04-re, mentsd a kártyát, töltsd fel teljesen az akkut. Kipróbált, jó állapotú USB-adatkábelt használj, közvetlenül a Machez csatlakoztatva, és működés közben ne mozgasd a kamerát és a kábelt. A kamera USB-kapcsolati beállítása legyen **Mass Storage** (háttértár). Zárd be a Sony programjait.
- **Az app:** töltsd le a zipet a [Releases](../../releases) oldalról, és tedd az appot az Alkalmazások mappába. Az app nincs hitelesítve az Apple-nél, ezért először jobb kattintással nyisd meg, és válaszd a **Megnyitás** lehetőséget. A részletes leírást az appban a **Súgó és források** gomb nyitja meg. A **Kipróbálás** menüben kamera nélkül is végigpróbálhatod a folyamatot.
- **Jelszó:** a kamera USB-eléréséhez rendszergazdai jog kell. A „Recording Limit Unlock” ablak a Mac jelszavát közvetlenül a `sudo` parancsnak adja át, nem tárolja és nem naplózza.
- **Adatvédelem:** a mentések és naplók tartalmazzák a kamera sorozatszámát. Ne oszd meg őket, és ne csatold őket hibajelentéshez.
