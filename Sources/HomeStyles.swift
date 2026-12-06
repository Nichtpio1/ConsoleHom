// ConsoleHome - the four home screen styles (original drawings, no console logos).
import SwiftUI

// ------------------------------------------------------------------ Modern: a row of apps and a big title
struct ModernHome: View {
    @EnvironmentObject var s: AppState

    var body: some View {
        let items = s.homeItems
        let cur: HomeItem? = s.sel < items.count ? items[s.sel] : nil
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: cur.map { s.color($0) } ?? "#20243A").opacity(0.6), Color(hex: "#0B0D1A")],
                           startPoint: .topTrailing, endPoint: .bottomLeading)
                .animation(.easeInOut(duration: 0.4), value: s.sel)
            Color(hex: "#0B0D1A").opacity(0.35)
            Particles().opacity(0.7)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("ConsoleHome").font(.system(size: 22, weight: .semibold)).foregroundColor(Color.white.opacity(0.85))
                    Spacer()
                    ClockBattery()
                }
                .padding(.horizontal, 48)
                .padding(.top, 28)
                ModernRow(items: items)
                    .frame(height: 190)
                    .padding(.top, 16)
                if let c = cur {
                    ModernInfo(item: c)
                }
                Spacer()
                HintBar().padding(.horizontal, 48).padding(.bottom, 20)
            }
        }
    }
}

struct ModernRow: View {
    @EnvironmentObject var s: AppState
    let items: [HomeItem]

    var body: some View {
        ScrollViewReader { p in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(items.indices, id: \.self) { i in
                        TileView(symbol: s.symbol(items[i]), color: s.color(items[i]), size: i == s.sel ? 130 : 98, corner: 24, focused: i == s.sel)
                            .id(i)
                            .onTapGesture { s.tapHome(i) }
                    }
                }
                .padding(.horizontal, 48)
                .padding(.vertical, 24)
            }
            .onChange(of: s.sel) { v in
                withAnimation(.easeOut(duration: 0.2)) { p.scrollTo(v, anchor: UnitPoint(x: 0.3, y: 0.5)) }
            }
        }
    }
}

struct ModernInfo: View {
    @EnvironmentObject var s: AppState
    let item: HomeItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(s.title(item))
                .font(.system(size: 46, weight: .bold))
                .foregroundColor(Color.white)
            Text(s.subtitle(item))
                .font(.system(size: 19))
                .foregroundColor(Color.white.opacity(0.7))
                .padding(.top, 4)
            Text(s.actionWord(item))
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(Color.black)
                .padding(.horizontal, 44)
                .padding(.vertical, 12)
                .background(Capsule().fill(Color.white))
                .padding(.top, 24)
                .onTapGesture { s.activate(item) }
        }
        .padding(.horizontal, 52)
        .padding(.top, 8)
    }
}

// ------------------------------------------------------------------ Cross Bar: categories across, items down
struct CrossbarHome: View {
    @EnvironmentObject var s: AppState

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Color(hex: "#1B3D8F"), Color(hex: "#0A1A45")], startPoint: .top, endPoint: .bottom)
                Waves()
                HStack { Spacer(); ClockBattery() }
                    .padding(.horizontal, 48)
                    .padding(.top, 28)
                CrossCats(colX: geo.size.width * 0.22, catY: geo.size.height * 0.27)
                CrossItems(colX: geo.size.width * 0.22, catY: geo.size.height * 0.27)
                VStack { Spacer(); HintBar().padding(.bottom, 20) }
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

struct CrossCats: View {
    @EnvironmentObject var s: AppState
    let colX: CGFloat
    let catY: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(s.xCats.indices, id: \.self) { c in
                cat(c)
            }
        }
        .animation(.easeOut(duration: 0.2), value: s.cat)
    }

    func cat(_ c: Int) -> some View {
        let f = c == s.cat
        return VStack(spacing: 8) {
            Image(systemName: s.xCats[c].1)
                .font(.system(size: f ? 50 : 36))
                .foregroundColor(Color.white)
            Text(s.xCats[c].0)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(Color.white)
                .opacity(f ? 1 : 0)
        }
        .frame(width: 140, height: 100)
        .shadow(color: f ? Color.white.opacity(0.6) : Color.clear, radius: 12)
        .opacity(f ? 1 : 0.55)
        .position(x: colX + CGFloat(c - s.cat) * 170, y: catY)
        .onTapGesture { s.tapCat(c) }
    }
}

struct CrossItems: View {
    @EnvironmentObject var s: AppState
    let colX: CGFloat
    let catY: CGFloat

    var body: some View {
        let items = s.xItems(s.cat)
        let isel = min(s.catSel[s.cat], max(0, items.count - 1))
        return ZStack(alignment: .topLeading) {
            ForEach(items.indices, id: \.self) { i in
                item(items[i], i, isel)
            }
        }
        .animation(.easeOut(duration: 0.2), value: s.catSel)
        .animation(.easeOut(duration: 0.2), value: s.cat)
    }

    func y(_ i: Int, _ isel: Int) -> CGFloat {
        if i < isel { return catY - 86 - CGFloat(isel - 1 - i) * 64 }
        if i == isel { return catY + 118 }
        return catY + 118 + 40 + CGFloat(i - isel) * 74
    }

    func item(_ it: XItem, _ i: Int, _ isel: Int) -> some View {
        let f = i == isel
        return HStack(spacing: 22) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(Color(hex: it.color))
                Image(systemName: it.symbol)
                    .font(.system(size: f ? 30 : 22, weight: .semibold))
                    .foregroundColor(Color.white)
            }
            .frame(width: f ? 78 : 56, height: f ? 78 : 56)
            VStack(alignment: .leading, spacing: 3) {
                Text(it.title)
                    .font(.system(size: f ? 26 : 20, weight: f ? .semibold : .regular))
                    .foregroundColor(Color.white)
                if f, let v = it.value {
                    Text(v)
                        .font(.system(size: 16))
                        .foregroundColor(Color.white.opacity(0.75))
                }
            }
            Spacer()
        }
        .frame(width: 620, height: 80, alignment: .leading)
        .shadow(color: f ? Color.white.opacity(0.55) : Color.clear, radius: 12)
        .opacity(i < isel ? 0.45 : 1)
        .position(x: colX - 34 + 310, y: y(i, isel))
        .onTapGesture { s.tapX(i) }
    }
}

// ------------------------------------------------------------------ Bright: big tiles on a light screen and round buttons
struct BrightHome: View {
    @EnvironmentObject var s: AppState
    static let accent = Color(hex: "#19A3E0")

    var body: some View {
        let items = s.homeItems
        ZStack(alignment: .topLeading) {
            Color(hex: "#EBEBEB")
            VStack(spacing: 0) {
                HStack {
                    Circle()
                        .fill(BrightHome.accent)
                        .frame(width: 54, height: 54)
                        .overlay(Image(systemName: "person.fill").font(.system(size: 26)).foregroundColor(Color.white))
                    Spacer()
                    ClockBattery(color: Color(hex: "#3C3C3C"))
                }
                .padding(.horizontal, 48)
                .padding(.top, 26)
                Text(s.sel < items.count && s.row == 0 ? s.title(items[s.sel]) : " ")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(BrightHome.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 60)
                    .padding(.top, 18)
                BrightRow(items: items)
                    .frame(height: 280)
                BrightButtons()
                    .padding(.top, 8)
                Spacer()
                Rectangle().fill(Color(hex: "#CFCFCF")).frame(height: 2).padding(.horizontal, 40)
                HintBar(dark: false).padding(.vertical, 16)
            }
        }
    }
}

struct BrightRow: View {
    @EnvironmentObject var s: AppState
    let items: [HomeItem]

    var body: some View {
        ScrollViewReader { p in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    ForEach(items.indices, id: \.self) { i in
                        TileView(symbol: s.symbol(items[i]), color: s.color(items[i]), size: 220, corner: 10,
                                 focused: s.row == 0 && i == s.sel, ring: BrightHome.accent, pulse: true)
                            .id(i)
                            .onTapGesture { s.tapHome(i) }
                    }
                }
                .padding(.horizontal, 60)
                .padding(.vertical, 26)
            }
            .onChange(of: s.sel) { v in
                withAnimation(.easeOut(duration: 0.2)) { p.scrollTo(v, anchor: UnitPoint(x: 0.35, y: 0.5)) }
            }
        }
    }
}

struct BrightButtons: View {
    @EnvironmentObject var s: AppState

    var body: some View {
        HStack(spacing: 34) {
            ForEach(AppState.brightButtons.indices, id: \.self) { b in
                button(b)
            }
        }
    }

    func button(_ b: Int) -> some View {
        let f = s.row == 1 && s.btn == b
        return VStack(spacing: 8) {
            Circle()
                .fill(Color.white)
                .frame(width: 78, height: 78)
                .overlay(Image(systemName: AppState.brightButtons[b].1).font(.system(size: 30)).foregroundColor(Color(hex: "#505050")))
                .overlay(Circle().stroke(f ? BrightHome.accent : Color.clear, lineWidth: 4).padding(-6))
                .shadow(color: Color.black.opacity(0.12), radius: 5, x: 0, y: 2)
            Text(AppState.brightButtons[b].0)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color(hex: "#505050"))
                .opacity(f ? 1 : 0)
        }
        .onTapGesture { s.tapBright(b) }
    }
}

// ------------------------------------------------------------------ Channels: a grid of rounded screens and a clock bar
struct ChannelsHome: View {
    @EnvironmentObject var s: AppState
    static let blue = Color(hex: "#33B5E5")

    var body: some View {
        GeometryReader { geo in
            let items = s.homeItems
            let cols = 4, perPage = 12
            let page = s.sel / perPage
            let gap: CGFloat = 24
            let w = (geo.size.width - 120 - gap * CGFloat(cols - 1)) / CGFloat(cols)
            let h = min(w * 0.6, (geo.size.height - 230) / 3 - gap)
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color.white, Color(hex: "#D8D8D8")], startPoint: .top, endPoint: .bottom)
                ChannelLines()
                VStack(spacing: gap) {
                    ForEach(0..<3, id: \.self) { r in
                        HStack(spacing: gap) {
                            ForEach(0..<cols, id: \.self) { c in
                                cell(page * perPage + r * cols + c, items, w, h)
                            }
                        }
                    }
                }
                .padding(.top, 44)
                if items.count > perPage {
                    Text("Page \(page + 1) of \((items.count + perPage - 1) / perPage)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color(hex: "#808080"))
                        .padding(.top, 14)
                }
                VStack {
                    Spacer()
                    ChannelBarView()
                        .frame(height: 170)
                }
            }
        }
    }

    @ViewBuilder
    func cell(_ i: Int, _ items: [HomeItem], _ w: CGFloat, _ h: CGFloat) -> some View {
        if i < items.count {
            ChannelCell(title: s.title(items[i]), symbol: s.symbol(items[i]), color: s.color(items[i]), focused: i == s.sel)
                .frame(width: w, height: h)
                .onTapGesture { s.tapHome(i) }
        } else {
            RoundedRectangle(cornerRadius: 26)
                .fill(Color(hex: "#E6E6E6"))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color(hex: "#CDCDCD"), lineWidth: 2))
                .frame(width: w, height: h)
        }
    }
}

struct ChannelCell: View {
    let title: String
    let symbol: String
    let color: String
    let focused: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26).fill(Color.white)
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: [Color(hex: color), Color(hex: color).opacity(0.75)], startPoint: .top, endPoint: .bottom))
                .padding(8)
            VStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 34, weight: .semibold))
                Text(title).font(.system(size: 15, weight: .semibold)).lineLimit(1)
            }
            .foregroundColor(Color.white)
        }
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(focused ? ChannelsHome.blue : Color(hex: "#C8C8C8"), lineWidth: focused ? 5 : 2).padding(-3))
        .shadow(color: focused ? ChannelsHome.blue.opacity(0.6) : Color.black.opacity(0.08), radius: focused ? 14 : 4)
        .scaleEffect(focused ? 1.05 : 1)
        .animation(.easeOut(duration: 0.15), value: focused)
    }
}

struct ChannelLines: View {
    var body: some View {
        Canvas { g, size in
            var y: CGFloat = 0
            while y < size.height {
                g.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(Color.black.opacity(0.035)))
                y += 6
            }
        }
        .allowsHitTesting(false)
    }
}

struct ChannelBarShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let top = r.minY, dip = r.minY + 46
        p.move(to: CGPoint(x: 0, y: dip))
        p.addLine(to: CGPoint(x: r.width * 0.2, y: dip))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.3, y: top), control: CGPoint(x: r.width * 0.26, y: dip))
        p.addLine(to: CGPoint(x: r.width * 0.7, y: top))
        p.addQuadCurve(to: CGPoint(x: r.width * 0.8, y: dip), control: CGPoint(x: r.width * 0.74, y: dip))
        p.addLine(to: CGPoint(x: r.width, y: dip))
        p.addLine(to: CGPoint(x: r.width, y: r.maxY))
        p.addLine(to: CGPoint(x: 0, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct ChannelBarView: View {
    @EnvironmentObject var s: AppState

    var body: some View {
        ZStack {
            ChannelBarShape().fill(Color(hex: "#E4E4E4"))
            ChannelBarShape().stroke(ChannelsHome.blue, lineWidth: 3)
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                VStack(spacing: 2) {
                    Text(ctx.date, style: .time)
                        .font(.system(size: 46, weight: .light))
                        .foregroundColor(Color(hex: "#7A7A7A"))
                    Text(ctx.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.system(size: 17))
                        .foregroundColor(Color(hex: "#9A9A9A"))
                }
            }
            .padding(.top, 20)
            HStack {
                round("gearshape.fill") { s.quickMenu() }
                Spacer()
                round("music.note") { s.openMusic() }
            }
            .padding(.horizontal, 50)
            .padding(.top, 50)
        }
    }

    func round(_ sym: String, _ act: @escaping () -> Void) -> some View {
        Circle()
            .fill(Color.white)
            .frame(width: 74, height: 74)
            .overlay(Circle().stroke(ChannelsHome.blue, lineWidth: 3))
            .overlay(Image(systemName: sym).font(.system(size: 28)).foregroundColor(Color(hex: "#7A7A7A")))
            .shadow(color: Color.black.opacity(0.12), radius: 5)
            .onTapGesture(perform: act)
    }
}
