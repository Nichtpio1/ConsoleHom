// ConsoleHome - the app, the screen that holds everything, the music player and the app editor.
import SwiftUI
import UniformTypeIdentifiers

@main
struct ConsoleHomeApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .onAppear {
                    let st = state
                    Pad.shared.onAction = { a in st.input(a) }
                    Pad.shared.start()
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var s: AppState

    var body: some View {
        ZStack {
            home
            if s.showMusic {
                MusicView(m: s.music).transition(.opacity)
            }
            if let m = s.menu {
                MenuOverlay(menu: m)
            }
            if let t = s.toast {
                ToastView(text: t)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .animation(.easeOut(duration: 0.18), value: s.showMusic)
        .animation(.easeOut(duration: 0.2), value: s.toast)
        .sheet(item: $s.editing) { d in
            TileEditor(draft: d).environmentObject(s)
        }
        .fileImporter(isPresented: $s.pickMusic, allowedContentTypes: [.audio], allowsMultipleSelection: true) { r in
            if case .success(let urls) = r { s.music.importFiles(urls) }
        }
    }

    @ViewBuilder var home: some View {
        switch s.style {
        case .modern: ModernHome()
        case .crossbar: CrossbarHome()
        case .bright: BrightHome()
        case .channels: ChannelsHome()
        }
    }
}

struct MusicView: View {
    @EnvironmentObject var s: AppState
    @ObservedObject var m: MusicPlayer

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "#2A1238"), Color(hex: "#0C0A14")], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            Particles(color: Color(hex: "#F7A1C4"), count: 24).opacity(0.6)
            HStack(alignment: .top, spacing: 44) {
                nowPlaying.frame(width: 340)
                songList
            }
            .padding(48)
        }
    }

    var nowPlaying: some View {
        VStack(alignment: .leading, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(LinearGradient(colors: [Color(hex: "#E0457B"), Color(hex: "#6A3DE8")], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "music.note")
                    .font(.system(size: 90, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.9))
            }
            .frame(width: 280, height: 280)
            Text(m.current.map { m.name($0) } ?? "Nothing playing")
                .font(.system(size: 26, weight: .semibold))
                .foregroundColor(Color.white)
                .lineLimit(2)
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: m.progress).tint(Color(hex: "#E0457B"))
                    Text(m.timeText).font(.system(size: 14)).foregroundColor(Color.white.opacity(0.6))
                }
            }
            HStack(spacing: 26) {
                circle("backward.fill") { m.prev() }
                circle(m.playing ? "pause.fill" : "play.fill") { m.toggle() }
                circle("forward.fill") { m.next() }
            }
            Text("A play    Left / Right skip    Y pause    X add music    B close")
                .font(.system(size: 14))
                .foregroundColor(Color.white.opacity(0.55))
        }
    }

    func circle(_ sym: String, _ act: @escaping () -> Void) -> some View {
        Image(systemName: sym)
            .font(.system(size: 28))
            .foregroundColor(Color.white)
            .frame(width: 64, height: 64)
            .background(Circle().fill(Color.white.opacity(0.12)))
            .onTapGesture(perform: act)
    }

    var songList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Text("Music").font(.system(size: 34, weight: .bold)).foregroundColor(Color.white)
                Spacer()
                Button { s.pickMusic = true } label: { Label("Add music", systemImage: "plus") }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(hex: "#E0457B"))
                Button { s.showMusic = false } label: { Image(systemName: "xmark") }
                    .buttonStyle(.bordered)
                    .tint(Color.white)
            }
            if m.songs.isEmpty {
                Text("No songs yet. Press X (or Add music) to pick songs from the Files app. You can also copy songs into the ConsoleHome folder in the Files app.")
                    .font(.system(size: 19))
                    .foregroundColor(Color.white.opacity(0.7))
            }
            ScrollViewReader { p in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 4) {
                        ForEach(m.songs.indices, id: \.self) { i in
                            songRow(i).id(i)
                        }
                    }
                }
                .onChange(of: m.sel) { v in
                    withAnimation(.easeOut(duration: 0.15)) { p.scrollTo(v, anchor: .center) }
                }
            }
        }
    }

    func songRow(_ i: Int) -> some View {
        let f = i == m.sel
        let now = i == m.current
        return HStack(spacing: 14) {
            Image(systemName: now ? (m.playing ? "speaker.wave.2.fill" : "pause.fill") : "music.note")
                .frame(width: 26)
                .foregroundColor(now ? Color(hex: "#F7A1C4") : Color.white.opacity(0.7))
            Text(m.name(i)).lineLimit(1)
            Spacer()
        }
        .font(.system(size: 20, weight: f ? .semibold : .regular))
        .foregroundColor(Color.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 12).fill(f ? Color.white.opacity(0.16) : Color.clear))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(f ? Color.white.opacity(0.85) : Color.clear, lineWidth: 2))
        .contentShape(Rectangle())
        .onTapGesture {
            m.sel = i
            if m.current == i { m.toggle() } else { m.play(i) }
        }
    }
}

struct TileEditor: View {
    @EnvironmentObject var s: AppState
    @State private var draft: TileDraft

    init(draft: TileDraft) {
        _draft = State(initialValue: draft)
    }

    var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespaces).isEmpty && !draft.url.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Name")) {
                    TextField("Name", text: $draft.name)
                }
                Section(header: Text("Link"), footer: Text("An app link like minecraft:// or a website like https://example.com")) {
                    TextField("minecraft://", text: $draft.url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section(header: Text("Color")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Tile.palette, id: \.self) { c in
                                Circle()
                                    .fill(Color(hex: c))
                                    .frame(width: 38, height: 38)
                                    .overlay(Circle().stroke(Color.primary, lineWidth: draft.color == c ? 3 : 0).padding(-4))
                                    .onTapGesture { draft.color = c }
                            }
                        }
                        .padding(6)
                    }
                }
                Section(header: Text("Picture")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                        ForEach(Tile.symbols, id: \.self) { sym in
                            Image(systemName: sym)
                                .font(.title2)
                                .foregroundColor(draft.symbol == sym ? Color.white : Color.primary)
                                .frame(width: 46, height: 46)
                                .background(RoundedRectangle(cornerRadius: 10).fill(draft.symbol == sym ? Color(hex: draft.color) : Color.clear))
                                .onTapGesture { draft.symbol = sym }
                        }
                    }
                }
            }
            .navigationTitle(draft.index == nil ? "Add an app" : "Edit app")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { s.editing = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { s.saveDraft(draft) }.disabled(!canSave)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
