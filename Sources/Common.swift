// ConsoleHome - pieces every home style uses: app tiles, the clock, moving backgrounds, menus and messages.
import SwiftUI
import UIKit

struct TileView: View {
    let symbol: String
    let color: String
    let size: CGFloat
    let corner: CGFloat
    let focused: Bool
    var ring: Color = .white
    var pulse = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: corner)
                .fill(LinearGradient(colors: [Color(hex: color), Color(hex: color).opacity(0.72)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: symbol)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundColor(Color.white)
        }
        .frame(width: size, height: size)
        .overlay(ringOverlay)
        .shadow(color: Color.black.opacity(focused ? 0.45 : 0.2), radius: focused ? 16 : 6, x: 0, y: 4)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: focused)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: size)
    }

    @ViewBuilder var ringOverlay: some View {
        if focused {
            RingView(corner: corner + 5, color: ring, pulse: pulse).padding(-7)
        }
    }
}

struct RingView: View {
    let corner: CGFloat
    let color: Color
    let pulse: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !pulse)) { ctx in
            RoundedRectangle(cornerRadius: corner)
                .stroke(color.opacity(alpha(ctx.date)), lineWidth: 4)
        }
    }

    func alpha(_ d: Date) -> Double {
        pulse ? 0.55 + 0.45 * sin(d.timeIntervalSinceReferenceDate * 4) : 1
    }
}

struct ClockBattery: View {
    var color: Color = .white

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            HStack(spacing: 14) {
                Text(ctx.date, style: .time)
                Image(systemName: ClockBattery.batterySymbol())
            }
            .font(.system(size: 22, weight: .medium))
            .foregroundColor(color)
        }
    }

    static func batterySymbol() -> String {
        let d = UIDevice.current
        if d.batteryState == .charging || d.batteryState == .full { return "battery.100.bolt" }
        let l = d.batteryLevel
        if l < 0 { return "battery.100" }
        if l > 0.75 { return "battery.100" }
        if l > 0.5 { return "battery.75" }
        if l > 0.25 { return "battery.50" }
        if l > 0.1 { return "battery.25" }
        return "battery.0"
    }
}

struct HintBar: View {
    var dark = true

    var body: some View {
        Text("A open      X app options      Y music      Menu  Home button menu")
            .font(.system(size: 15, weight: .medium))
            .foregroundColor(dark ? Color.white.opacity(0.6) : Color(hex: "#5A5A5A"))
    }
}

// slowly rising light dots
struct Particles: View {
    var color: Color = .white
    var count = 40

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            Canvas { g, size in
                let t = ctx.date.timeIntervalSinceReferenceDate
                for i in 0..<count {
                    let fi = Double(i)
                    let r1 = Particles.rnd(fi * 1.3 + 0.7), r2 = Particles.rnd(fi * 7.1 + 0.3), r3 = Particles.rnd(fi * 3.7 + 0.1)
                    let h = Double(size.height)
                    var y = (r2 * h - t * (6 + r3 * 14)).truncatingRemainder(dividingBy: h)
                    if y < 0 { y += h }
                    let x = r1 * Double(size.width) + sin(t * 0.3 + fi) * 12
                    let rad = 1.5 + r3 * 3
                    g.opacity = 0.12 + 0.35 * r1
                    g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: rad * 2, height: rad * 2)), with: .color(color))
                }
            }
        }
        .allowsHitTesting(false)
    }

    static func rnd(_ v: Double) -> Double {
        let s = sin(v) * 43758.5453
        return s - floor(s)
    }
}

// soft moving lines for the Cross Bar style
struct Waves: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            Canvas { g, size in
                let t = ctx.date.timeIntervalSinceReferenceDate
                for k in 0..<4 {
                    let fk = Double(k)
                    var p = Path()
                    let mid = Double(size.height) * (0.58 + 0.035 * fk)
                    p.move(to: CGPoint(x: 0, y: mid))
                    var x = 0.0
                    while x <= Double(size.width) + 8 {
                        let xd = x / Double(size.width)
                        let y = mid + sin(xd * 6.0 + t * (0.25 + 0.08 * fk) + fk) * 30.0 + sin(xd * 2.3 - t * 0.15 + fk * 0.5) * 18.0
                        p.addLine(to: CGPoint(x: x, y: y))
                        x += 8
                    }
                    g.stroke(p, with: .color(Color.white.opacity(0.2 - 0.035 * fk)), lineWidth: 2 + CGFloat(fk))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct MenuOverlay: View {
    @EnvironmentObject var s: AppState
    let menu: MenuState

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { s.menu = nil }
            VStack(alignment: .leading, spacing: 6) {
                Text(menu.title)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(Color.white)
                    .lineLimit(1)
                    .padding(.bottom, 10)
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 4) {
                            ForEach(menu.entries.indices, id: \.self) { i in
                                row(i).id(i)
                            }
                        }
                    }
                    .onChange(of: menu.sel) { v in
                        withAnimation(.easeOut(duration: 0.15)) { proxy.scrollTo(v, anchor: .center) }
                    }
                }
                Text("A pick      B back      Left / Right change")
                    .font(.system(size: 14))
                    .foregroundColor(Color.white.opacity(0.55))
                    .padding(.top, 8)
            }
            .padding(28)
            .frame(maxWidth: 640, maxHeight: 540)
            .background(RoundedRectangle(cornerRadius: 22).fill(Color(hex: "#F01A1D26")))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.12), lineWidth: 1))
        }
    }

    func row(_ i: Int) -> some View {
        let e = menu.entries[i]
        let f = i == menu.sel
        return HStack(spacing: 14) {
            Image(systemName: e.symbol).frame(width: 28)
            Text(e.label).lineLimit(1)
            Spacer()
            if let v = e.value {
                Text("‹  " + v() + "  ›").foregroundColor(Color.white.opacity(0.7))
            }
        }
        .font(.system(size: 20, weight: f ? .semibold : .regular))
        .foregroundColor(Color.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).fill(f ? Color.white.opacity(0.16) : Color.clear))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(f ? Color.white.opacity(0.85) : Color.clear, lineWidth: 2))
        .contentShape(Rectangle())
        .onTapGesture { s.tapMenu(i) }
    }
}

struct ToastView: View {
    let text: String

    var body: some View {
        VStack {
            Text(text)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(Color.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Capsule().fill(Color(hex: "#E6202433")))
                .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
                .padding(.top, 24)
            Spacer()
        }
        .allowsHitTesting(false)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
