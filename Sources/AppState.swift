// ConsoleHome - everything the screens show and what every button does.
import SwiftUI
import UIKit
import AVFoundation

final class AppState: ObservableObject {
    @Published var tiles: [Tile] = [] { didSet { saveTiles(); clampSel() } }
    @Published var style: HomeStyle = .modern { didSet { UserDefaults.standard.set(style.rawValue, forKey: "style") } }
    @Published var sounds: Bool = true { didSet { UserDefaults.standard.set(sounds, forKey: "sounds") } }
    @Published var sel = 0                  // focused app (Modern, Bright top row, Channels)
    @Published var row = 0                  // Bright: 0 = apps, 1 = round buttons
    @Published var btn = 0
    @Published var cat = 0                  // Cross Bar: category
    @Published var catSel: [Int] = [0, 0, 0]
    @Published var menu: MenuState?
    @Published var showMusic = false
    @Published var editing: TileDraft?
    @Published var toast: String?
    @Published var pickMusic = false
    let music = MusicPlayer()
    private var toastWork: DispatchWorkItem?

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: "tiles"), let t = try? JSONDecoder().decode([Tile].self, from: data) { tiles = t } else { tiles = Tile.defaults }
        style = HomeStyle(rawValue: d.string(forKey: "style") ?? "") ?? .modern
        sounds = d.object(forKey: "sounds") as? Bool ?? true
        try? AVAudioSession.sharedInstance().setCategory(.ambient)   // menu sounds never stop other music
        UIDevice.current.isBatteryMonitoringEnabled = true
        music.scan()
    }

    private func saveTiles() {
        if let data = try? JSONEncoder().encode(tiles) { UserDefaults.standard.set(data, forKey: "tiles") }
    }

    private func clampSel() {
        let n = homeItems.count
        if sel >= n { sel = max(0, n - 1) }
        if catSel[0] >= tiles.count + 1 { catSel[0] = tiles.count }
    }

    // ------------------------------------------------------------------ what is on the home screen
    var homeItems: [HomeItem] { tiles.indices.map { HomeItem.tile($0) } + [.music, .add] }

    var focused: HomeItem? {
        let it = homeItems
        return sel < it.count ? it[sel] : nil
    }

    func title(_ it: HomeItem) -> String {
        switch it {
        case .tile(let i): return i < tiles.count ? tiles[i].name : ""
        case .music: return "Music"
        case .add: return "Add an app"
        }
    }

    func symbol(_ it: HomeItem) -> String {
        switch it {
        case .tile(let i): return i < tiles.count ? tiles[i].symbol : "app.fill"
        case .music: return "music.note.list"
        case .add: return "plus"
        }
    }

    func color(_ it: HomeItem) -> String {
        switch it {
        case .tile(let i): return i < tiles.count ? tiles[i].color : "#3A3F4B"
        case .music: return "#E0457B"
        case .add: return "#3A3F4B"
        }
    }

    func subtitle(_ it: HomeItem) -> String {
        switch it {
        case .tile: return "Opens the app"
        case .music: return music.songs.isEmpty ? "Add songs from the Files app" : "\(music.songs.count) songs" + (music.current != nil ? "  -  playing " + music.name(music.current!) : "")
        case .add: return "Pick an app from the list or type a link"
        }
    }

    func actionWord(_ it: HomeItem) -> String {
        switch it {
        case .tile: return "Open"
        case .music: return "Play"
        case .add: return "Add"
        }
    }

    var focusedTile: Int? {
        switch style {
        case .crossbar:
            return cat == 0 && catSel[0] < tiles.count ? catSel[0] : nil
        case .bright:
            if row != 0 { return nil }
            if case .tile(let i)? = focused { return i }
            return nil
        default:
            if case .tile(let i)? = focused { return i }
            return nil
        }
    }

    static let brightButtons: [(String, String)] = [("Music", "music.note.list"), ("Add an app", "plus"), ("Home style", "paintpalette.fill"), ("Home button menu", "circle.grid.2x2.fill")]

    var xCats: [(String, String)] { [("Apps", "square.grid.2x2.fill"), ("Media", "music.note"), ("Settings", "gearshape.fill")] }

    func xItems(_ c: Int) -> [XItem] {
        switch c {
        case 0:
            var l: [XItem] = []
            for i in tiles.indices {
                let t = tiles[i]
                l.append(XItem(title: t.name, symbol: t.symbol, color: t.color, value: nil, act: { [weak self] _ in self?.launch(t) }))
            }
            l.append(XItem(title: "Add an app", symbol: "plus", color: "#3A3F4B", value: nil, act: { [weak self] _ in self?.addMenu() }))
            return l
        case 1:
            var l: [XItem] = [
                XItem(title: "Music player", symbol: "music.note.list", color: "#E0457B", value: "\(music.songs.count) songs", act: { [weak self] _ in self?.openMusic() }),
                XItem(title: "Add music from Files", symbol: "folder.fill", color: "#F2A33A", value: nil, act: { [weak self] _ in self?.pickMusic = true }),
            ]
            if let c = music.current {
                l.append(XItem(title: music.playing ? "Pause" : "Play", symbol: music.playing ? "pause.fill" : "play.fill", color: "#6A3DE8", value: music.name(c), act: { [weak self] _ in self?.music.toggle() }))
            }
            return l
        default:
            return [
                XItem(title: "Home style", symbol: "paintpalette.fill", color: "#1E88E5", value: style.title, act: { [weak self] d in self?.cycleStyle(d == 0 ? 1 : d) }),
                XItem(title: "Sounds", symbol: "speaker.wave.2.fill", color: "#00A3A3", value: sounds ? "On" : "Off", act: { [weak self] _ in self?.sounds.toggle() }),
                XItem(title: "Add an app", symbol: "plus.app.fill", color: "#3A3F4B", value: nil, act: { [weak self] _ in self?.addMenu() }),
                XItem(title: "About ConsoleHome", symbol: "info.circle.fill", color: "#4A4F57", value: nil, act: { [weak self] _ in self?.about() }),
            ]
        }
    }

    // ------------------------------------------------------------------ actions
    func activate(_ it: HomeItem) {
        switch it {
        case .tile(let i): if i < tiles.count { launch(tiles[i]) }
        case .music: openMusic()
        case .add: addMenu()
        }
    }

    func launch(_ t: Tile) {
        guard let u = URL(string: t.url.trimmingCharacters(in: .whitespaces)) else { flash("This link does not work"); return }
        Sound.shared.play("ok")
        let name = t.name
        UIApplication.shared.open(u, options: [:]) { [weak self] ok in
            if ok { return }
            let q = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? name
            if let store = URL(string: "itms-apps://search.itunes.apple.com/WebObjects/MZSearch.woa/wa/search?media=software&term=" + q) {
                UIApplication.shared.open(store, options: [:], completionHandler: nil)
            }
            self?.flash(name + " is not installed - opening the App Store")
        }
    }

    func openMusic() {
        menu = nil
        music.scan()
        Sound.shared.play("open")
        showMusic = true
    }

    func flash(_ s: String) {
        toast = s
        toastWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.toast = nil }
        toastWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6, execute: w)
    }

    func cycleStyle(_ d: Int) {
        let all = HomeStyle.allCases
        let i = all.firstIndex(of: style) ?? 0
        style = all[(i + d + all.count) % all.count]
        row = 0
        flash("Home style: " + style.title)
    }

    func saveDraft(_ d: TileDraft) {
        var url = d.url.trimmingCharacters(in: .whitespaces)
        if !url.contains("://") { url = "https://" + url }
        let t = Tile(name: d.name.trimmingCharacters(in: .whitespaces), url: url, color: d.color, symbol: d.symbol)
        if let i = d.index, i < tiles.count {
            var keep = t
            keep.id = tiles[i].id
            tiles[i] = keep
        } else {
            tiles.append(t)
            sel = tiles.count - 1
            catSel[0] = tiles.count - 1
        }
        editing = nil
        Sound.shared.play("ok")
        flash("Saved " + t.name)
    }

    // ------------------------------------------------------------------ menus
    func quickMenu() {
        Sound.shared.play("open")
        var e: [MenuEntry] = []
        e.append(MenuEntry(label: "Music", symbol: "music.note.list", act: { [weak self] _ in self?.openMusic() }))
        e.append(MenuEntry(label: "Add an app", symbol: "plus.app", act: { [weak self] _ in self?.addMenu() }))
        if let i = focusedTile {
            e.append(MenuEntry(label: "Options for " + tiles[i].name, symbol: "slider.horizontal.3", act: { [weak self] _ in self?.tileOptions(i) }))
        }
        e.append(MenuEntry(label: "Home style", symbol: "paintpalette.fill", value: { [weak self] in self?.style.title ?? "" }, act: { [weak self] d in self?.cycleStyle(d == 0 ? 1 : d) }))
        e.append(MenuEntry(label: "Sounds", symbol: "speaker.wave.2.fill", value: { [weak self] in (self?.sounds ?? true) ? "On" : "Off" }, act: { [weak self] _ in self?.sounds.toggle() }))
        e.append(MenuEntry(label: "About ConsoleHome", symbol: "info.circle", act: { [weak self] _ in self?.about() }))
        e.append(MenuEntry(label: "Close", symbol: "xmark", act: { [weak self] _ in self?.menu = nil }))
        menu = MenuState(title: "Home button menu", entries: e)
    }

    func addMenu() {
        var e: [MenuEntry] = []
        for p in Tile.presets where !tiles.contains(where: { $0.url == p.url }) {
            e.append(MenuEntry(label: p.name, symbol: p.symbol, act: { [weak self] _ in
                guard let s = self else { return }
                s.tiles.append(Tile(name: p.name, url: p.url, color: p.color, symbol: p.symbol))
                s.sel = s.tiles.count - 1
                s.catSel[0] = s.tiles.count - 1
                s.menu = nil
                s.flash("Added " + p.name)
            }))
        }
        e.append(MenuEntry(label: "Another app or website (type its link)", symbol: "link", act: { [weak self] _ in
            self?.menu = nil
            self?.editing = TileDraft()
        }))
        e.append(MenuEntry(label: "Back", symbol: "chevron.left", act: { [weak self] _ in self?.menu = nil }))
        menu = MenuState(title: "Add an app", entries: e)
    }

    func tileOptions(_ i: Int) {
        guard i < tiles.count else { return }
        let t = tiles[i]
        var e: [MenuEntry] = []
        e.append(MenuEntry(label: "Open", symbol: "play.fill", act: { [weak self] _ in self?.menu = nil; self?.launch(t) }))
        if i > 0 { e.append(MenuEntry(label: "Move left", symbol: "arrow.left", act: { [weak self] _ in self?.moveTile(i, -1) })) }
        if i < tiles.count - 1 { e.append(MenuEntry(label: "Move right", symbol: "arrow.right", act: { [weak self] _ in self?.moveTile(i, 1) })) }
        e.append(MenuEntry(label: "Edit name, link and look", symbol: "pencil", act: { [weak self] _ in
            self?.menu = nil
            self?.editing = TileDraft(index: i, name: t.name, url: t.url, color: t.color, symbol: t.symbol)
        }))
        e.append(MenuEntry(label: "Remove from the home screen", symbol: "trash", act: { [weak self] _ in self?.confirmRemove(i) }))
        e.append(MenuEntry(label: "Back", symbol: "chevron.left", act: { [weak self] _ in self?.menu = nil }))
        menu = MenuState(title: t.name, entries: e)
    }

    private func moveTile(_ i: Int, _ d: Int) {
        let j = i + d
        guard j >= 0, j < tiles.count else { return }
        tiles.swapAt(i, j)
        sel = j
        catSel[0] = j
        tileOptions(j)
    }

    private func confirmRemove(_ i: Int) {
        guard i < tiles.count else { return }
        let name = tiles[i].name
        menu = MenuState(title: "Remove " + name + "?", entries: [
            MenuEntry(label: "Remove it (the app itself stays on your phone)", symbol: "trash", act: { [weak self] _ in
                guard let s = self, i < s.tiles.count else { return }
                s.tiles.remove(at: i)
                s.menu = nil
                s.flash("Removed " + name)
            }),
            MenuEntry(label: "Keep it", symbol: "xmark", act: { [weak self] _ in self?.tileOptions(i) }),
        ], sel: 1)
    }

    func about() {
        menu = MenuState(title: "About ConsoleHome", entries: [
            MenuEntry(label: "ConsoleHome for iPhone and iPad, version 1.0", symbol: "house.fill", act: { _ in }),
            MenuEntry(label: "A open   B back   X app options   Y music", symbol: "gamecontroller.fill", act: { _ in }),
            MenuEntry(label: "Menu button: this Home button menu", symbol: "circle.grid.2x2.fill", act: { _ in }),
            MenuEntry(label: "LB / RB: first / last app", symbol: "arrow.left.and.right", act: { _ in }),
            MenuEntry(label: "Back", symbol: "chevron.left", act: { [weak self] _ in self?.menu = nil }),
        ], sel: 4)
    }

    func tapMenu(_ i: Int) {
        guard var m = menu, i < m.entries.count else { return }
        m.sel = i
        menu = m
        Sound.shared.play("ok")
        m.entries[i].act(0)
    }

    // ------------------------------------------------------------------ controller
    func input(_ a: PadAction) {
        if editing != nil || pickMusic { return }
        if showMusic { musicInput(a); return }
        if menu != nil { menuInput(a); return }
        homeInput(a)
    }

    private func move() { Sound.shared.play("move") }

    private func menuInput(_ a: PadAction) {
        guard var m = menu else { return }
        switch a {
        case .up:
            if m.sel > 0 { m.sel -= 1; move() }
        case .down:
            if m.sel < m.entries.count - 1 { m.sel += 1; move() }
        case .ok:
            menu = m
            Sound.shared.play("ok")
            m.entries[m.sel].act(0)
            return
        case .left, .right:
            if m.entries[m.sel].value != nil {
                menu = m
                move()
                m.entries[m.sel].act(a == .left ? -1 : 1)
                return
            }
        case .back:
            Sound.shared.play("back")
            if let b = m.back { b() } else { menu = nil }
            return
        case .menu:
            Sound.shared.play("back")
            menu = nil
            return
        default:
            break
        }
        menu = m
    }

    private func musicInput(_ a: PadAction) {
        let m = music
        switch a {
        case .up: if m.sel > 0 { m.sel -= 1; move() }
        case .down: if m.sel < m.songs.count - 1 { m.sel += 1; move() }
        case .ok:
            if m.songs.isEmpty { pickMusic = true }
            else if m.current == m.sel { m.toggle() }
            else { m.play(m.sel) }
        case .left, .prev: m.prev()
        case .right, .next: m.next()
        case .y, .options: m.toggle()
        case .x: pickMusic = true
        case .back, .menu:
            Sound.shared.play("back")
            showMusic = false
        default: break
        }
    }

    private func homeInput(_ a: PadAction) {
        switch a {
        case .menu, .options: quickMenu(); return
        case .y: openMusic(); return
        case .x:
            if let i = focusedTile { Sound.shared.play("open"); tileOptions(i) }
            return
        default: break
        }
        switch style {
        case .modern: lineNav(a)
        case .bright: brightNav(a)
        case .channels: gridNav(a, cols: 4)
        case .crossbar: crossNav(a)
        }
    }

    private func lineNav(_ a: PadAction) {
        let n = homeItems.count
        switch a {
        case .left: if sel > 0 { sel -= 1; move() }
        case .right: if sel < n - 1 { sel += 1; move() }
        case .prev: sel = 0; move()
        case .next: sel = n - 1; move()
        case .ok: if let f = focused { activate(f) }
        default: break
        }
    }

    private func brightNav(_ a: PadAction) {
        if row == 0 {
            switch a {
            case .down: row = 1; move()
            default: lineNav(a)
            }
            return
        }
        switch a {
        case .up: row = 0; move()
        case .left: if btn > 0 { btn -= 1; move() }
        case .right: if btn < AppState.brightButtons.count - 1 { btn += 1; move() }
        case .ok:
            switch btn {
            case 0: openMusic()
            case 1: Sound.shared.play("open"); addMenu()
            case 2: Sound.shared.play("ok"); cycleStyle(1)
            default: quickMenu()
            }
        default: break
        }
    }

    private func gridNav(_ a: PadAction, cols: Int) {
        let n = homeItems.count
        var s = sel
        switch a {
        case .left: s -= 1
        case .right: s += 1
        case .up: s -= cols
        case .down: s += cols
        case .prev: s = 0
        case .next: s = n - 1
        case .ok: if let f = focused { activate(f) }; return
        default: return
        }
        s = max(0, min(n - 1, s))
        if s != sel { sel = s; move() }
    }

    private func crossNav(_ a: PadAction) {
        let items = xItems(cat)
        switch a {
        case .left: if cat > 0 { cat -= 1; move() }
        case .right: if cat < xCats.count - 1 { cat += 1; move() }
        case .up: if catSel[cat] > 0 { catSel[cat] -= 1; move() }
        case .down: if catSel[cat] < items.count - 1 { catSel[cat] += 1; move() }
        case .prev: catSel[cat] = 0; move()
        case .next: catSel[cat] = max(0, items.count - 1); move()
        case .ok:
            let i = min(catSel[cat], items.count - 1)
            if i >= 0 { Sound.shared.play("ok"); items[i].act(0) }
        default: break
        }
    }

    // ------------------------------------------------------------------ touch
    func tapHome(_ i: Int) {
        if style == .bright { row = 0 }
        if i == sel { if let f = focused { activate(f) } } else { sel = i; move() }
    }

    func tapBright(_ b: Int) {
        row = 1
        btn = b
        brightNav(.ok)
    }

    func tapCat(_ c: Int) {
        if c != cat { cat = c; move() }
    }

    func tapX(_ i: Int) {
        if i == catSel[cat] { crossNav(.ok) } else { catSel[cat] = i; move() }
    }
}
