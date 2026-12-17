import SwiftUI
import AppKit

let ink = Color(red: 0.095, green: 0.135, blue: 0.165)
let quiet = Color(red: 0.315, green: 0.362, blue: 0.405)
let accent = Color(red: 0.0, green: 0.40, blue: 0.38)
let mint = Color(red: 0.46, green: 0.89, blue: 0.78)
let orange = Color(red: 0.72, green: 0.26, blue: 0.09)

struct MainButton: ButtonStyle {
    var caution: Bool
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 14, weight: .semibold)).padding(.horizontal, 18)
            .frame(height: 42).foregroundStyle(.white)
            .background((enabled ? (caution ? orange : accent) : Color.gray.opacity(0.65))
                .opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 11))
    }
}
struct Guide: View {
    @ObservedObject var f: Flow
    // Start in Hungarian on a Hungarian Mac, otherwise English. The switch lasts for this session only.
    @State var hu = Locale.preferredLanguages.first?.hasPrefix("hu") == true
    func t(_ en: String, _ huText: String) -> String { hu ? huText : en }
    var step: Int {
        switch f.stage {
        case .prepare: return 0
        case .review: return 2
        case .saved, .done: return 4
        default: return f.mode == .verify ? 4 : (f.mode.writing ? 3 : 1)
        }
    }
    var action: String { f.next == .undo ? t("Undo", "Visszaállítás") : t("Extend", "Hosszabbítás") }
    var off: String {
        f.released == true
            ? t("The app has unmounted the camera's drives. Switch the camera off, wait 10 seconds, then unplug the cable.", "Az app leválasztotta a kamera meghajtóit. Kapcsold ki a kamerát, várj 10 másodpercet, majd húzd ki a kábelt.")
            : t("If a camera drive (PMHOME or a card) is still mounted, eject it in Finder. Then switch the camera off, wait 10 seconds and unplug the cable.", "Ha a kamera valamelyik meghajtója (PMHOME vagy kártya) még csatlakoztatva van, add ki a Finderben. Ezután kapcsold ki a kamerát, várj 10 másodpercet, majd húzd ki a kábelt.")
    }
    var danger: String { t("Leave the camera on and connected. Do not retry, unplug or use Undo. Keep the log and seek qualified service advice.", "Hagyd bekapcsolva és csatlakoztatva. Ne próbálkozz újra, ne húzd ki a kábelt, és ne használd a visszaállítást. Őrizd meg a naplót, és kérj segítséget szakszerviztől.") }
    func primary(_ title: String, _ enabled: Bool = true, caution: Bool = false, go: @escaping () -> Void) -> some View {
        Button(action: go) { HStack(spacing: 10) { Text(title); Image(systemName: "arrow.right") } }
            .buttonStyle(MainButton(caution: caution)).disabled(!enabled)
    }
    func note(_ text: String, warn: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: warn ? "exclamationmark.triangle.fill" : "info.circle.fill")
                .foregroundStyle(warn ? orange : accent).font(.system(size: 15))
            Text(text).font(.system(size: 13)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }.padding(14).background((warn ? Color.orange : accent).opacity(0.085), in: RoundedRectangle(cornerRadius: 12))
    }
    func head(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 29, weight: .bold)).tracking(-0.65)
            Text(body).font(.system(size: 15)).foregroundStyle(quiet).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
        }
    }
    func row(_ key: String, _ value: String) -> some View {
        HStack { Text(key).foregroundStyle(quiet); Spacer(); Text(value).font(.system(size: 13, weight: .medium, design: .monospaced)).textSelection(.enabled) }.font(.system(size: 14))
    }
    func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 13, content: content).padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(ink.opacity(0.10)))
    }
    var sidebar: some View {
        let steps = [t("Prepare", "Előkészítés"), t("Read camera", "Kiolvasás"), t("Review", "Ellenőrzés"),
                     t("Change limit", "Módosítás"), t("Verify", "Megerősítés")]
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 11) {
                Image(systemName: "camera.aperture").font(.system(size: 34)).foregroundStyle(mint)
                Text("Recording Limit Unlock").font(.system(size: 19, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
            }.padding(.top, 55)
            Text(t("for Sony A7 III · unofficial", "Sony A7 III-hoz · nem hivatalos")).font(.system(size: 15, weight: .medium))
                .padding(.top, 13)
            Text("ILCE-7M3 • Firmware 4.04").font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.70)).padding(.top, 6)
            Spacer().frame(height: 33)
            ForEach(0..<5, id: \.self) { i in
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(i == step ? mint : Color.white.opacity(0.08))
                        if i < step { Image(systemName: "checkmark").foregroundStyle(mint) }
                        else { Text("\(i+1)").foregroundStyle(i == step ? ink : .white.opacity(0.65)) }
                    }.frame(width: 27, height: 27).font(.system(size: 13, weight: .bold))
                    Text(steps[i]).font(.system(size: 14, weight: i == step ? .semibold : .regular))
                        .foregroundStyle(.white.opacity(i == step ? 1 : 0.68))
                }.frame(height: 49)
            }
            Spacer()
            VStack(alignment: .leading, spacing: 18) {
                if !f.folder.isEmpty && !f.practice {
                    Button { NSWorkspace.shared.open(URL(fileURLWithPath: f.folder)) } label: {
                        Label(t("Last backup", "Utolsó mentés"), systemImage: "folder")
                    }
                }
                Button {
                    if let file = Bundle.main.url(forResource: hu ? "Guide-HU" : "Guide-EN", withExtension: "txt") { NSWorkspace.shared.open(file) }
                } label: { Label(t("Help & sources", "Súgó és források"), systemImage: "questionmark.circle") }
                Button { hu.toggle() } label: { Label(hu ? "English" : "Magyar", systemImage: "globe") }
            }.foregroundStyle(.white.opacity(0.86)).buttonStyle(.plain).padding(.bottom, 28)
        }.padding(.horizontal, 24).frame(width: 228, alignment: .leading).background(ink).foregroundStyle(.white)
    }
    @ViewBuilder var prep: some View {
        let lines = [
            t("My camera is an ILCE-7M3. Menu → Setup 7 → Version → Body shows 4.04.", "A kamera ILCE-7M3. A Menü → Beállítás 7 → Verzió → Váz értéke 4.04."),
            t("The battery is full. If a card is in the camera, I backed it up.", "Az akkumulátor tele van. Ha kártya van a gépben, készítettem róla mentést."),
            t("USB Connection is set to Mass Storage.", "Az USB Connection beállítása Mass Storage (háttértár)."),
            t("Power Save Start Time is set to 30 minutes.", "A Power Save Start Time (energiatakarékosság) értéke 30 perc."),
            t("I closed Sony apps and disconnected other cameras. I use a tested USB data cable in good condition, plugged directly into the Mac.", "Bezártam a Sony alkalmazásokat, leválasztottam a többi kamerát. Kipróbált, jó állapotú USB-adatkábelt használok, közvetlenül a Machez csatlakoztatva.")]
        head(t("Prepare your camera", "Készítsd elő a kamerát"), t("Start with a read-only check. You’ll see the current limit before deciding whether to change it.", "Elsőként csak kiolvassuk az adatokat. A jelenlegi időkorlát ismeretében dönthetsz a módosításról."))
        card {
            ForEach(0..<5, id: \.self) { i in
                Toggle(isOn: $f.checks[i]) { Text(lines[i]).fixedSize(horizontal: false, vertical: true) }
                    .toggleStyle(.checkbox).font(.system(size: 14)).disabled(f.practice)
                if i < 4 { Divider() }
            }
        }
        note(t("Unofficial tool. A failed write can disable the camera and may affect warranty coverage. A backup cannot guarantee recovery.", "Nem hivatalos eszköz. Egy hibás írás használhatatlanná teheti a kamerát, és a garanciát is érintheti. A mentés nem garantálja a helyreállítást."), warn: true)
        HStack {
            if !f.practice {
                Menu(t("Try a demo", "Kipróbálás")) {
                    Button(t("Extend the limit", "Hosszabbítás")) { f.reset(true) }
                    Button(t("Undo an extension", "Visszaállítás")) { f.reset(true, extended: true) }
                }.fixedSize()
            }
            Spacer()
            primary(t("Next", "Tovább"), f.checks.allSatisfy{$0}) { f.connect(.check) }
        }
    }
    @ViewBuilder var connection: some View {
        head(f.mode == .check ? t("Connect one camera", "Csatlakoztass egy kamerát") : t("Restart the camera", "Indítsd újra a kamerát"),
             f.cable
                ? t("Keep the camera on and connected. Do not move the camera or the cable until the result appears.", "A kamera maradjon bekapcsolva és csatlakoztatva. Ne mozgasd a kamerát és a kábelt, amíg meg nem jelenik az eredmény.")
                : f.mode == .check ? t("Switch the camera on and connect it. If it is already connected, leave it as it is.", "Kapcsold be és csatlakoztasd a kamerát. Ha már csatlakoztatva van, hagyd úgy.") : off)
        if f.wait < 0 {
            primary(t("Off and unplugged", "Kikapcsoltam és kihúztam")) { f.countdown(10) }
        } else if f.wait > 0 {
            card {
                Text(f.cable ? t("Waiting for the USB connection", "Várakozás az USB-kapcsolatra") : t("Keep the camera disconnected", "A kamera maradjon leválasztva"))
                Text("\(f.wait) s").font(.system(size: 34, weight: .medium, design: .monospaced))
            }
        } else if !f.cable {
            card {
                Label(t("Turn on the camera.", "Kapcsold be a kamerát."), systemImage: "power")
                Label(t("Connect it directly to the Mac, if it isn't already. Avoid hubs.", "Csatlakoztasd közvetlenül a Machez, ha még nincs. Elosztót ne használj."), systemImage: "cable.connector")
                Label(t("Wait for Mass Storage on the camera display.", "Várd meg a Mass Storage feliratot a kijelzőn."), systemImage: "externaldrive")
            }
            primary(t("Connected", "Csatlakoztattam")) { f.cable = true; f.countdown(8) }
        } else {
            note(t("A \"Recording Limit Unlock\" prompt will ask for your Mac administrator password for USB access. The app unmounts only the identified camera drives and temporarily uses service mode.", "Egy „Recording Limit Unlock” ablak kéri a Mac rendszergazdai jelszavát az USB-eléréshez. Az app csak az azonosított kamerameghajtókat választja le, és ideiglenesen szervizmódot használ."))
            if f.mode.writing {
                primary(t("Review \(action)", "\(action) áttekintése")) { f.stage = .approve }
            } else {
                note(t("This reads settings and saves private copies on your Mac. No settings will be written.", "Ez a lépés csak kiolvassa a beállításokat, és privát másolatokat ment a Macre. A kamera beállításai nem változnak."))
                primary(t("Run read-only check", "Csak olvasás indítása")) { f.start() }
            }
        }
        if f.mode != .verify { Button(t("Cancel", "Mégse")) { f.reset() } }
    }
    @ViewBuilder var review: some View {
        if let m = f.report?.memory, let n = f.report?.count {
            head(t("Camera report", "A kamera adatai"), t("Both copies passed the checks. No settings were written.", "Mindkét másolat átment az ellenőrzésen. A kamera beállításai nem változtak."))
            card {
                row(t("Camera", "Kamera"), m.model)
                row(t("Region", "Régió"), m.region)
                row(t("Settings version", "Beállításverzió"), m.version)
                Divider()
                row(t("Memory & storage", "Memória és tárhely"), m.limit)
                row(t("Proposed limit", "Tervezett időkorlát"), f.next.target)
                row(t("Changed bytes incl. checksum", "Eltérő bájtok ellenőrzőösszeggel"), "\(n)")
            }
            note(t("Checksums, layout and repeated reads passed. An offline change and Undo reproduced the original byte for byte.", "Az ellenőrzőösszegek, a szerkezet és az ismételt olvasás rendben. A szimulált módosítás és visszaállítás bájtra pontosan az eredetit adta."))
            if f.unusual { note(t("Untested region. Extend has only been tried on CX62201_AP2 and CX62201_CEC (Europe) cameras. Compatibility is uncertain.", "Nem tesztelt régió. A hosszabbítást eddig csak CX62201_AP2 és CX62201_CEC (európai) kamerán próbálták ki. A kompatibilitás bizonytalan."), warn: true) }
            if f.blocked && !f.practice { note(danger, warn: true) }
            else {
                Text(t("To stop here: ", "Ha itt megállsz: ") + off).font(.callout)
                HStack {
                    Button(t("Finish here", "Befejezés")) { f.reset() }
                    Spacer()
                    primary(t("Continue to \(action)", "Tovább • \(action)")) { f.proceed() }
                }
            }
        }
    }
    @ViewBuilder var approval: some View {
        let word = f.mode.rawValue.uppercased()
        head(action, t("Leave the camera on and connected. The app will check the same camera again and save fresh copies before writing.", "Hagyd a kamerát bekapcsolva és csatlakoztatva. Az alkalmazás írás előtt újra ellenőrzi a kamera azonosságát, és friss mentéseket készít."))
        card {
            row(t("Limit change", "Időkorlát"), "\(f.report?.memory?.limit ?? "") → \(f.mode.target)")
            row(t("Region", "Régió"), f.report?.memory?.region ?? "")
            row(t("Bytes to change", "Módosuló bájtok"), String(f.report?.count ?? 0))
        }
        note(t("The full settings block will be written, with one extra save if needed. Interrupting it can disable the camera. Undo only resets the recording limit and has not been proven on real hardware.", "A teljes beállításblokk írásra kerül, szükség esetén még egy mentéssel. A megszakítás tönkreteheti a kamerát. A visszaállítás csak az időkorlátot érinti, valódi gépen még nem igazolt."), warn: true)
        if f.unusual {
            Toggle(t("I accept the additional risk of this untested region.", "Vállalom a nem tesztelt régió további kockázatát."), isOn: $f.regionOK)
        }
        note(t("When you start the write, the \"Recording Limit Unlock\" prompt asks for your Mac administrator password again.", "Az írás indításakor a „Recording Limit Unlock” ablak ismét kéri a Mac rendszergazdai jelszavát."))
        Text(t("Type \(word) to confirm. Keep the Mac awake and connected.", "A jóváhagyáshoz írd be, hogy \(word). A Mac maradjon ébren és csatlakoztatva."))
        TextField(word, text: $f.phrase).textFieldStyle(.roundedBorder).font(.title3).frame(width: 190)
        HStack {
            Button(t("Cancel", "Mégse")) { f.reset() }
            Spacer()
            primary(f.practice ? t("Simulate", "Szimuláció") : t("Write • \(action)", "Írás • \(action)"), f.canApply, caution: true) { f.start() }
        }
    }
    @ViewBuilder var page: some View {
        switch f.stage {
        case .prepare: prep
        case .connect: connection
        case .review: review
        case .approve: approval
        case .busy:
            ProgressView().controlSize(.large)
            head(f.mode.writing ? t("Checking and writing", "Ellenőrzés és írás") : t("Reading settings", "Beállítások kiolvasása"), t("Wait for the result. Apart from entering your password in the Recording Limit Unlock prompt, do not move or touch the camera, cable or Mac.", "Várd meg az eredményt. A jelszó beírásán kívül ne mozgasd és ne érintsd meg a kamerát, a kábelt vagy a Macet."))
        case .saved:
            head(t("Saved and read back", "Mentés és visszaolvasás kész"), t("Both copies show \(f.previous.target). Check once more after a restart to confirm the setting was retained.", "Mindkét másolat értéke \(f.previous.target). Újraindítás után ellenőrizd, hogy megmaradt-e a beállítás."))
            primary(t("Verify after restart", "Ellenőrzés újraindítás után")) { f.connect(.verify) }
        case .done:
            let extended = f.previous == .extend
            Image(systemName: extended ? "checkmark.seal.fill" : "arrow.uturn.backward.circle.fill")
                .font(.system(size: 46)).foregroundStyle(accent)
            if extended {
                head(t("Congratulations! Your recording limit is unlocked", "Gratulálunk! A felvételi korlát feloldva"),
                     t("Your Sony A7 III can now record a single clip for up to 13 hours 1 minute, instead of 29 minutes 50 seconds. The setting was still there after the restart.", "A Sony A7 III mostantól egyhuzamban akár 13 óra 1 percig is rögzít a korábbi 29 perc 50 másodperc helyett. A beállítás az újraindítás után is megmaradt."))
            } else {
                head(t("Recording limit restored", "Felvételi korlát visszaállítva"),
                     t("Your Sony A7 III is back to the original 29 minutes 50 seconds. The setting was still there after the restart.", "A Sony A7 III ismét az eredeti 29 perc 50 másodpercig rögzít. A beállítás az újraindítás után is megmaradt."))
            }
            card {
                row(t("Before", "Előtte"), extended ? Mode.undo.target : Mode.extend.target)
                row(t("Now, verified after restart", "Most, újraindítás után ellenőrizve"), f.previous.target)
            }
            if extended {
                note(t("Before you rely on it for real work, record a test clip of at least 35 minutes in the format you will use, and play it back. Heat, battery and card space can still stop a recording.", "Mielőtt éles munkában használnád, készíts egy legalább 35 perces próbafelvételt abban a formátumban, amelyet használni fogsz, és játszd vissza. A melegedés, az akkumulátor és a kártya kapacitása továbbra is megszakíthatja a felvételt."), warn: true)
            }
            note(off)
            HStack {
                if !f.practice && !f.folder.isEmpty {
                    Button(t("Open backups", "Mentések megnyitása")) { NSWorkspace.shared.open(URL(fileURLWithPath: f.folder)) }
                }
                Spacer()
                primary(f.practice ? t("Back to start", "Vissza az elejére") : t("Done", "Kész")) {
                    if f.practice { f.reset() } else { NSApp.terminate(nil) }
                }
            }
        case .failed:
            let risk = f.issue?.attempted == true
            head(risk ? t("Write unconfirmed", "Az írás bizonytalan") : t("Check stopped", "Az ellenőrzés leállt"),
                 risk ? danger : (f.mode == .verify ? t("Restart verification failed. Do not repeat the write. Keep the logs.", "Az újraindítás utáni ellenőrzés sikertelen. Ne ismételd meg az írást. Őrizd meg a naplókat.") : t("No settings were written. Review the details below.", "Nem történt beállításmódosítás. Alább láthatók a részletek.")))
            note(f.issue?.error ?? "Unknown error", warn: true)
            if let m = f.issue?.memory {
                card { row(t("Camera", "Kamera"), m.model); row(t("Region", "Régió"), m.region); row(t("Version", "Verzió"), m.version); row(t("Limit", "Korlát"), m.limit) }
            }
            if f.issue?.otherSession == true {
                note(t("Leave the camera connected until the other session finishes.", "Hagyd a kamerát csatlakoztatva, amíg a másik művelet befejeződik."), warn: true)
            } else if !risk {
                note(off)
                Button(t("Back to start", "Vissza az elejére")) { f.reset() }
            }
        }
    }
    var body: some View {
        HStack(spacing: 0) {
            sidebar
            ScrollView {
                VStack(alignment: .leading, spacing: 19) {
                    HStack {
                        Text(f.practice ? t("DEMO  /  NO USB", "DEMÓ  /  NINCS USB") : t("STEP 0\(step+1)  /  05", "0\(step+1)  /  05 LÉPÉS"))
                            .font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(1.1).foregroundStyle(f.practice ? orange : accent)
                        Spacer()
                        if f.practice { Button(t("Exit demo", "Kilépés a demóból")) { f.reset() }.disabled(f.stage == .busy) }
                        else { Image(systemName: "lock.shield").foregroundStyle(quiet) }
                    }
                    if f.practice { note(t("Simulation only. Leave your camera disconnected. All actions and results are examples.", "Gyakorlás. Ne csatlakoztass kamerát. Minden művelet és eredmény szimulált."), warn: true) }
                    if f.blocked && !f.practice && f.stage == .prepare {
                        head(t("A previous write is unresolved", "Egy korábbi írás eredménye bizonytalan"), danger)
                        note(t("Further writes are locked on this Mac account. Contact a camera technician before continuing.", "Ezen a Mac-fiókon a további írás letiltva. A folytatás előtt fordulj szakszervizhez."), warn: true)
                    } else { page }
                }.frame(maxWidth: 650, alignment: .leading).padding(.horizontal, 36).padding(.vertical, 36)
                    .frame(maxWidth: .infinity).id(f.stage)
            }
        }.frame(minWidth: 810, idealWidth: 884, minHeight: 610, idealHeight: 728)
            .background(Color(red: 0.966, green: 0.972, blue: 0.974)).foregroundStyle(ink)
            .tint(accent).preferredColorScheme(.light).ignoresSafeArea()
            .overlay(alignment: .top) {
                if f.stage == .done && f.previous == .extend { Celebration().offset(x: 114, y: 230) }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeMainNotification)) { n in
                (n.object as? NSWindow)?.standardWindowButton(.closeButton)?.isEnabled = !Delegate.locked
            }
    }
}
// A one-off confetti burst on the success screen, using the bundled ConfettiSwiftUI
// (Mac/ThirdParty). Purely decorative: it ignores clicks and the page works without it.
struct Celebration: View {
    @State private var burst = 0
    var body: some View {
        Color.clear.frame(width: 1, height: 1)
            .confettiCannon(trigger: $burst, num: 40, confettiSize: 11, rainHeight: 700, radius: 420,
                            repetitions: 2, repetitionInterval: 0.7, hapticFeedback: false)
            .allowsHitTesting(false)
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { burst += 1 } }
    }
}

#if !QA
@main struct LimitApp: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    @StateObject private var flow = Flow()
    var body: some Scene {
        Window("Recording Limit Unlock for Sony A7 III", id: "main") { Guide(f: flow) }
            .windowStyle(.hiddenTitleBar).defaultSize(width: 884, height: 728)
            .commands { CommandGroup(replacing: .newItem) {} }
    }
}
#endif
