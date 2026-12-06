// ConsoleHome - controller input (any controller iOS knows: Xbox, PlayStation, Switch Pro, MFi).
// The sticks and the D-pad repeat while held, like on a console.
import GameController

enum PadAction: Equatable {
    case left, right, up, down, ok, back, menu, options, x, y, prev, next
}

final class Pad {
    static let shared = Pad()
    var onAction: ((PadAction) -> Void)?
    private var held: [PadAction: Date] = [:]
    private var timer: Timer?
    private var started = false

    func start() {
        if started { return }
        started = true
        NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] n in
            if let c = n.object as? GCController { self?.setup(c) }
        }
        for c in GCController.controllers() { setup(c) }
        GCController.startWirelessControllerDiscovery(completionHandler: nil)
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
    }

    private func setup(_ c: GCController) {
        guard let g = c.extendedGamepad else { return }
        bind(g.buttonA, .ok)
        bind(g.buttonB, .back)
        bind(g.buttonX, .x)
        bind(g.buttonY, .y)
        bind(g.leftShoulder, .prev)
        bind(g.rightShoulder, .next)
        bind(g.buttonMenu, .menu)
        bind(g.buttonOptions, .options)
        bind(g.buttonHome, .menu)
    }

    private func bind(_ b: GCControllerButtonInput?, _ a: PadAction) {
        b?.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { DispatchQueue.main.async { self?.onAction?(a) } }
        }
    }

    private func tick() {
        var dirs = Set<Int>()
        for c in GCController.controllers() {
            guard let g = c.extendedGamepad else { continue }
            let x = g.leftThumbstick.xAxis.value, y = g.leftThumbstick.yAxis.value
            if g.dpad.left.isPressed || x < -0.55 { dirs.insert(0) }
            if g.dpad.right.isPressed || x > 0.55 { dirs.insert(1) }
            if g.dpad.up.isPressed || y > 0.55 { dirs.insert(2) }
            if g.dpad.down.isPressed || y < -0.55 { dirs.insert(3) }
        }
        let now = Date()
        let names: [PadAction] = [.left, .right, .up, .down]
        for k in 0..<4 {
            let a = names[k]
            if dirs.contains(k) {
                if let t = held[a] {
                    if now >= t { onAction?(a); held[a] = now.addingTimeInterval(0.09) }
                } else {
                    onAction?(a); held[a] = now.addingTimeInterval(0.38)
                }
            } else {
                held[a] = nil
            }
        }
    }
}
