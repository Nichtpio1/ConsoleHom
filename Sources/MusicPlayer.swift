// ConsoleHome - the music player: songs you add from the Files app (kept in ConsoleHome's own folder),
// playing in the background with the lock screen controls.
import AVFoundation
import MediaPlayer

final class MusicPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var songs: [URL] = []
    @Published var current: Int?
    @Published var playing = false
    @Published var sel = 0
    private var player: AVAudioPlayer?
    private var remoteSet = false
    static let exts: Set<String> = ["mp3", "m4a", "aac", "wav", "aiff", "aif", "caf", "flac", "alac"]

    var folder: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Music", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    func scan() {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var list: [URL] = []
        for dir in [folder, docs] {
            let files = (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
            list += files.filter { MusicPlayer.exts.contains($0.pathExtension.lowercased()) }
        }
        var cur: URL?
        if let c = current, c < songs.count { cur = songs[c] }
        songs = list.sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
        if let c = cur { current = songs.firstIndex(of: c) } else { current = nil }
        if sel >= songs.count { sel = max(0, songs.count - 1) }
    }

    func importFiles(_ urls: [URL]) {
        let fm = FileManager.default
        for u in urls {
            let ok = u.startAccessingSecurityScopedResource()
            defer { if ok { u.stopAccessingSecurityScopedResource() } }
            var dst = folder.appendingPathComponent(u.lastPathComponent)
            var n = 2
            while fm.fileExists(atPath: dst.path) {
                dst = folder.appendingPathComponent(u.deletingPathExtension().lastPathComponent + " (\(n))." + u.pathExtension)
                n += 1
            }
            try? fm.copyItem(at: u, to: dst)
        }
        scan()
    }

    func name(_ i: Int) -> String { i < songs.count ? songs[i].deletingPathExtension().lastPathComponent : "" }

    func play(_ i: Int) {
        guard i >= 0, i < songs.count else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            let p = try AVAudioPlayer(contentsOf: songs[i])
            p.delegate = self
            p.play()
            player = p
            current = i
            sel = i
            playing = true
            setupRemote()
            updateInfo()
        } catch {
            playing = false
        }
    }

    func toggle() {
        guard let p = player else { if !songs.isEmpty { play(sel) }; return }
        if p.isPlaying { p.pause(); playing = false } else { p.play(); playing = true }
        updateInfo()
    }

    func next() {
        guard !songs.isEmpty else { return }
        play(((current ?? -1) + 1) % songs.count)
    }

    func prev() {
        guard !songs.isEmpty else { return }
        if let p = player, p.currentTime > 3 { p.currentTime = 0; updateInfo(); return }
        play(((current ?? 0) - 1 + songs.count) % songs.count)
    }

    var progress: Double {
        guard let p = player, p.duration > 0 else { return 0 }
        return p.currentTime / p.duration
    }

    var timeText: String {
        guard let p = player else { return "" }
        func f(_ t: TimeInterval) -> String { String(format: "%d:%02d", Int(t) / 60, Int(t) % 60) }
        return f(p.currentTime) + " / " + f(p.duration)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.next() }
    }

    private func updateInfo() {
        guard let i = current else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: name(i),
            MPMediaItemPropertyArtist: "ConsoleHome",
            MPMediaItemPropertyPlaybackDuration: player?.duration ?? 0,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player?.currentTime ?? 0,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
        ]
    }

    private func setupRemote() {
        if remoteSet { return }
        remoteSet = true
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in
            guard let s = self else { return .commandFailed }
            if !s.playing { s.toggle() }
            return .success
        }
        c.pauseCommand.addTarget { [weak self] _ in
            guard let s = self else { return .commandFailed }
            if s.playing { s.toggle() }
            return .success
        }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in self?.toggle(); return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in self?.next(); return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in self?.prev(); return .success }
    }
}
