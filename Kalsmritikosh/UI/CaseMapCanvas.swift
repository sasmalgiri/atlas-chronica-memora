//
//  CaseMapCanvas.swift
//  Kalsmritikosh
//
//  Living case map, M3: the spatial map and its equivalent list.
//  • The map draws in WORLD coordinates through the view's viewport: pan (drag the background), zoom
//    (pinch or the buttons), fit everything shown, fit the selection; drag an item to move it (stored in the
//    ledger, undoable), pin/unpin, hide from this view, collapse/expand groups. Rendering is bounded: only
//    items in the visible area are drawn, at most `drawCap`, and the screen says how many were held back.
//  • Icons, text and line style carry the meaning (never colour alone); every item has the same size.
//  • The list shows exactly the same items under the same filters, with the same selection and inspector,
//    usable with the keyboard and VoiceOver.
//  Map story P1–P3 (docs/MAP_STORY_DESIGN_2026-12-09.md): each kind has its colour, shape and picture (CaseMapStyle,
//  CaseMapPalette); each line its colour, dash, arrowhead ON the target card's edge, ✕ / ✓ marker and words, bent apart
//  from the lines it shares two cards with (CaseMapEdgeGeometry). Hovering an item or a line shows its card
//  (CaseMapHoverCard) and dims what is not connected to it; Space shows the same card for the selection, the arrow keys
//  move the selection, and VoiceOver reads the same lines. Reduce Motion: the dimming changes at once.
//

import SwiftUI

struct CaseMapCanvas: View {
    let map: CaseMapWorkspaceModel
    let projection: CaseMapProjection
    let result: CaseMapViewResult
    let repository: CaseMapRepository?
    let actor: String
    /// Map story P2 — "Add to the case" for a name found in the documents (one click; nil: not offered here).
    var addFoundName: ((CaseMapNodeID) -> Void)? = nil

    static let drawCap = 400
    @State private var size: CGSize = .zero
    @State private var dragNode: CaseMapNodeID?
    @State private var dragOffset: CGSize = .zero
    @State private var panStart: CaseMapViewport?
    @State private var zoomStart: CaseMapViewport?
    /// Map story P3 — the dwell before a card shows (300 ms).
    @State private var dwell: Task<Void, Never>?
    @State private var pendingHover: CaseMapWorkspaceModel.Selection?
    /// The card's measured height, so it is flipped and kept inside the map at the bottom edge.
    @State private var cardHeight: CGFloat = 260
    @FocusState private var focused: Bool
    @AppStorage(CaseMapPictureStyle.key, store: AppDefaults.store) private var pictureStyle = CaseMapPictureStyle.symbols.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var viewport: CaseMapViewport { map.viewport(default: fitAll(size) ?? CaseMapViewport()) }
    private var persona: WorkPersona? { WorkProfile.persona(forCase: map.caseID, AppDefaults.store) }
    private var caseWord: String { persona?.caseWord ?? "case" }

    /// One drawn line, in screen points.
    struct DrawnLink {
        let link: CaseMapLink
        let curve: CaseMapCurve
    }

    var body: some View {
        GeometryReader { geo in
            let vp = viewport
            let rect = vp.worldRect(width: geo.size.width, height: geo.size.height)
            let cull = CaseMapLayout.cull(result.shown, positions: map.displayPlacements, in: rect, cap: Self.drawCap)
            let groups = groupCards
            let lines = drawnLinks(vp: vp, drawn: cull.drawn)
            let focus = focusSet(map.hovered)
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in draw(&ctx, vp: vp, drawn: cull.drawn, lines: lines, groups: groups, focus: focus) }
                    .contentShape(Rectangle())
                    .gesture(dragGesture(vp: vp, drawn: cull.drawn))
                    .simultaneousGesture(SpatialTapGesture().onEnded { tap($0.location, vp: vp, drawn: cull.drawn, lines: lines, groups: groups) })
                    .simultaneousGesture(MagnifyGesture().onChanged { v in
                        map.hideCard()
                        let start = zoomStart ?? vp
                        if zoomStart == nil { zoomStart = vp }
                        zoom(to: start.scale * v.magnification, around: v.startLocation, from: start)
                    }.onEnded { _ in zoomStart = nil })
                    .onContinuousHover(coordinateSpace: .local) { phase in hover(phase, vp: vp, drawn: cull.drawn, lines: lines) }
                    .focusable()
                    .focused($focused)
                    .focusEffectDisabled()
                    .onKeyPress(.space) { quickLook() }
                    .onKeyPress(.escape) {
                        guard map.cardTarget != nil else { return .ignored }
                        map.hideCard(); return .handled
                    }
                    .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in arrow(press.key, drawn: cull.drawn) }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Case map: \(cull.drawn.count) items drawn. The list shows the same items for the keyboard and VoiceOver.")
                    .accessibilityChildren { accessibilityItems(drawn: cull.drawn, groups: groups) }
                if let target = map.cardTarget, let card = card(for: target) {
                    CaseMapHoverCardView(card: card, opaque: reduceTransparency)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(width: 320, alignment: .topLeading)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeight = $0 }
                        .offset(cardOffset(target, vp: vp, size: geo.size))
                        .allowsHitTesting(false)
                        .task(id: target) { await map.loadPlaces(for: sources(of: target), database: repository?.database) }
                }
                controls(vp: vp, geo: geo.size, cull: cull)
            }
            .animation(CaseMapMotion.animation(reduceMotion: reduceMotion), value: map.hovered)
            .onAppear { size = geo.size; map.canvasSize = (geo.size.width, geo.size.height) }
            .onChange(of: geo.size) { _, new in size = new; map.canvasSize = (new.width, new.height) }
            .clipped()
        }
    }

    // MARK: Geometry

    private func position(_ id: CaseMapNodeID) -> CaseMapPoint? {
        guard var p = map.displayPlacements[id]?.point else { return nil }
        if id == dragNode { p.x += dragOffset.width / viewport.scale; p.y += dragOffset.height / viewport.scale }
        return p
    }

    private func screen(_ p: CaseMapPoint, _ vp: CaseMapViewport) -> CaseMapPoint {
        let s = vp.toScreen(p)
        return CaseMapPoint(x: s.x, y: s.y)
    }

    /// The lines between drawn items, each a curve from card edge to card edge in screen points, bent apart from the lines
    /// it shares two cards with.
    private func drawnLinks(vp: CaseMapViewport, drawn: [CaseMapNodeID]) -> [DrawnLink] {
        let drawnSet = Set(drawn)
        let links = result.links.compactMap { projection.link($0) }.filter { drawnSet.contains($0.from) && drawnSet.contains($0.to) }
        let offsets = CaseMapEdgeGeometry.parallelOffsets(links)
        let hw = CaseMapLayout.nodeWidth / 2 * vp.scale, hh = CaseMapLayout.nodeHeight / 2 * vp.scale
        let bend = max(0.5, min(1.5, vp.scale))
        return links.compactMap { l in
            guard let a = position(l.from), let b = position(l.to) else { return nil }
            let c = CaseMapEdgeGeometry.curve(from: screen(a, vp), to: screen(b, vp), halfWidth: hw, halfHeight: hh, offset: (offsets[l.id] ?? 0) * bend)
            return DrawnLink(link: l, curve: c)
        }
    }

    /// What stays bright while something is hovered: the item and what it is linked to, or the line and its two ends.
    private func focusSet(_ target: CaseMapWorkspaceModel.Selection?) -> (nodes: Set<CaseMapNodeID>, links: Set<String>)? {
        switch target {
        case .node(let id)?:
            let ls = projection.links(of: id)
            return (Set([id] + ls.flatMap { [$0.from, $0.to] }), Set(ls.map(\.id)))
        case .link(let lid)?:
            guard let l = projection.link(lid) else { return nil }
            return ([l.from, l.to], [lid])
        case nil: return nil
        }
    }

    // MARK: Drawing

    private func draw(_ ctx: inout GraphicsContext, vp: CaseMapViewport, drawn: [CaseMapNodeID], lines: [DrawnLink],
                      groups: [(CaseMapGroup, CaseMapPoint)], focus: (nodes: Set<CaseMapNodeID>, links: Set<String>)?) {
        let selected = map.selection
        let detail = CaseMapZoomDetail.level(vp.scale)
        let largest = CaseMapStyle.largestAmounts(projection)
        let arrowScale = max(0.7, min(1.3, vp.scale))
        var labels: [(text: String, at: CaseMapPoint, money: Bool, color: Color, dim: Bool, room: Double, force: Bool)] = []
        var placedLabels: [CaseMapPoint] = []
        // Lines first (under the cards); each ends ON its target card's edge, where its arrowhead is.
        for d in lines {
            let l = d.link, c = d.curve
            let st = CaseMapStyle.link(l)
            let isSel = selected == .link(l.id)
            let touched = isSel || selected == .node(l.from) || selected == .node(l.to) || focus?.links.contains(l.id) == true
            let dim = focus.map { !$0.links.contains(l.id) } ?? false
            let base = CaseMapPalette.color(st.color)
            let opacity = dim ? 0.35 : (st.quiet && !touched ? 0.55 : 1)
            let colour: Color = isSel ? .accentColor : base.opacity(opacity)
            var path = Path()
            path.move(to: CGPoint(x: c.start.x, y: c.start.y))
            path.addQuadCurve(to: CGPoint(x: c.end.x, y: c.end.y), control: CGPoint(x: c.control.x, y: c.control.y))
            let width = CaseMapStyle.width(l, in: projection, largest: largest, selected: isSel) + (focus?.links.contains(l.id) == true ? 0.75 : 0)
            ctx.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, dash: CaseMapVisual.dash(l.type).map { CGFloat($0) }))
            if st.arrowhead != .none, detail > .outline {
                let size = (st.arrowhead == .filled ? 11.0 : 8.0) * arrowScale + (CaseMapStyle.isMoney(l.type) ? width / 2 : 0)
                let pts = CaseMapEdgeGeometry.arrowhead(c, length: size, halfWidth: size * 0.5)
                var head = Path()
                head.move(to: CGPoint(x: pts[0].x, y: pts[0].y))
                head.addLine(to: CGPoint(x: pts[1].x, y: pts[1].y)); head.addLine(to: CGPoint(x: pts[2].x, y: pts[2].y)); head.closeSubpath()
                ctx.fill(head, with: .color(colour))
            }
            if st.marker != .none, detail > .outline {
                let m = c.point(0.5)
                let r = 7 * arrowScale
                let disc = Path(ellipseIn: CGRect(x: m.x - r, y: m.y - r, width: 2 * r, height: 2 * r))
                ctx.fill(disc, with: .color(Color(nsColor: .controlBackgroundColor)))
                ctx.stroke(disc, with: .color(colour), lineWidth: 1.5)
                var mark = Path()
                if st.marker == .cross {
                    mark.move(to: CGPoint(x: m.x - r * 0.45, y: m.y - r * 0.45)); mark.addLine(to: CGPoint(x: m.x + r * 0.45, y: m.y + r * 0.45))
                    mark.move(to: CGPoint(x: m.x + r * 0.45, y: m.y - r * 0.45)); mark.addLine(to: CGPoint(x: m.x - r * 0.45, y: m.y + r * 0.45))
                } else {
                    mark.move(to: CGPoint(x: m.x - r * 0.5, y: m.y)); mark.addLine(to: CGPoint(x: m.x - r * 0.1, y: m.y + r * 0.4))
                    mark.addLine(to: CGPoint(x: m.x + r * 0.5, y: m.y - r * 0.4))
                }
                ctx.stroke(mark, with: .color(colour), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            }
            // Words on the line: always the amount on money; the verb at standard zoom; structure lines only when touched.
            let money = CaseMapStyle.isMoney(l.type)
            if (detail.showsLinkLabels && (!st.quiet || touched)) || (money && detail > .outline) || isSel {
                let anchor = CaseMapEdgeGeometry.labelAnchor(c, avoiding: placedLabels, minDistance: 16)
                placedLabels.append(anchor.point)
                labels.append((CaseMapHoverCard.worded(CaseMapStyle.label(l, in: projection), caseWord: caseWord), anchor.point, money, base, dim,
                               c.start.distance(to: c.end), isSel || focus?.links.contains(l.id) == true))
            }
        }
        // Cards: the kind's colour, shape and picture; the state symbol; the title.
        let w = CaseMapLayout.nodeWidth * vp.scale, h = CaseMapLayout.nodeHeight * vp.scale
        let lawyer = persona == .lawyer
        let emoji = pictureStyle == CaseMapPictureStyle.emoji.rawValue
        let cardBoxes: [CGRect] = drawn.compactMap { id in
            position(id).map { p in let c = vp.toScreen(p); return CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h) }
        }
        for id in drawn {
            guard let n = projection.node(id), let p = position(id) else { continue }
            let c = vp.toScreen(p)
            let box = CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
            let st = CaseMapStyle.node(n, lawyer: lawyer)
            let kindColour = CaseMapPalette.color(st.color)
            let isSel = selected == .node(id)
            let isHover = map.hovered == .node(id)
            let dim = focus.map { !$0.nodes.contains(id) } ?? false
            var ctx = ctx
            ctx.opacity = (dim ? 0.35 : 1) * (st.faded ? 0.6 : 1)
            let shape = Self.outline(st.shape, box, scale: vp.scale)
            ctx.fill(shape, with: .color(CaseMapPalette.cardFill(st.color)))
            if st.shape == .statusBar {
                let bar = Path(roundedRect: CGRect(x: box.minX, y: box.minY, width: 5 * vp.scale, height: box.height), cornerRadius: 2)
                ctx.fill(bar, with: .color(n.workBlocked ? CaseMapPalette.color(.red) : (n.workOpen == false ? CaseMapPalette.color(.green) : kindColour)))
            }
            if st.shape == .dateTab {
                ctx.fill(Path(roundedRect: CGRect(x: box.minX + 10 * vp.scale, y: box.minY - 5 * vp.scale, width: 34 * vp.scale, height: 7 * vp.scale), cornerRadius: 2),
                           with: .color(kindColour))
            }
            if st.shape == .foldedCorner {
                var fold = Path()
                let f = 12 * vp.scale
                fold.move(to: CGPoint(x: box.maxX - f, y: box.minY)); fold.addLine(to: CGPoint(x: box.maxX - f, y: box.minY + f))
                fold.addLine(to: CGPoint(x: box.maxX, y: box.minY + f))
                ctx.stroke(fold, with: .color(kindColour.opacity(0.6)), lineWidth: 1)
            }
            let border = isSel ? 3.0 : (isHover ? 2.0 : (st.shape == .titleCard ? 2.5 : 1.0))
            ctx.stroke(shape, with: .color(isSel ? .accentColor : kindColour.opacity(isHover || st.shape == .titleCard ? 1 : 0.6)),
                         style: StrokeStyle(lineWidth: border, dash: st.dashed ? [4, 3] : []))
            // MAP-07 — a record in the chosen date/amount range; MAP-09 — a record chosen with others.
            if map.isInSubset(id) {
                ctx.stroke(Path(roundedRect: box.insetBy(dx: -4, dy: -4), cornerRadius: 10 * vp.scale), with: .color(.accentColor), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
            }
            if map.multiSelection.contains(id) {
                ctx.draw(Image(systemName: "checkmark.circle.fill"), in: CGRect(x: box.minX - 6, y: box.minY - 6, width: 14, height: 14))
            }
            guard detail > .outline else { continue }
            let fs = max(8, 11 * vp.scale)
            let icon = CGRect(x: box.minX + 8 * vp.scale, y: box.minY + 6 * vp.scale, width: 14 * vp.scale, height: 14 * vp.scale)
            if emoji {
                ctx.draw(Text(st.emoji).font(.system(size: 12 * vp.scale)), at: CGPoint(x: icon.midX, y: icon.midY))
            } else {
                var img = ctx.resolve(Image(systemName: st.symbol))
                img.shading = .color(kindColour)
                ctx.draw(img, in: icon)
            }
            if st.shape == .notched {
                ctx.draw(Text("✕").font(.system(size: fs * 0.9, weight: .bold)).foregroundStyle(kindColour), at: CGPoint(x: box.maxX - 34 * vp.scale, y: box.minY + 12 * vp.scale))
            }
            ctx.draw(Image(systemName: n.status.kind.symbol), in: CGRect(x: box.maxX - 20 * vp.scale, y: box.minY + 6 * vp.scale, width: 13 * vp.scale, height: 13 * vp.scale))
            if map.displayPlacements[id]?.pinned == true {
                ctx.draw(Image(systemName: "pin.fill"), in: CGRect(x: box.maxX - 36 * vp.scale, y: box.minY + 6 * vp.scale, width: 11 * vp.scale, height: 11 * vp.scale))
            }
            let kindWord = st.faded ? "Found in documents" : CaseMapPersonaLabels.label(n.kind, persona: persona?.applicationID)
            ctx.draw(Text(kindWord).font(.system(size: fs * 0.8)).foregroundStyle(kindColour),
                     in: CGRect(x: box.minX + 26 * vp.scale, y: box.minY + 5 * vp.scale, width: w - 64 * vp.scale, height: fs * 1.15))
            // MAP-02 — at close zoom the card shows more of the same record (state, date, amount, sources, first line).
            let extra = CaseMapZoomDetail.cardLines(n, at: detail)
            let fold = result.folds[id]
            let reserved = (extra.isEmpty ? 0 : 0.45) + (fold == nil ? 0 : 0.18)
            ctx.draw(Text(n.title).font(.system(size: fs, weight: st.shape == .titleCard ? .semibold : .medium)),
                       in: CGRect(x: box.minX + 8 * vp.scale, y: box.minY + 22 * vp.scale, width: w - 16 * vp.scale, height: (h - 24 * vp.scale) * (1 - reserved)))
            if !extra.isEmpty {
                ctx.draw(Text(extra.joined(separator: "\n")).font(.system(size: max(7, 7 * vp.scale))).foregroundStyle(.secondary),
                           in: CGRect(x: box.minX + 8 * vp.scale, y: box.minY + h * 0.5, width: w - 16 * vp.scale, height: h * 0.32))
            }
            // MAP-04 — a folded branch says what it holds, including what is new, blocked or waiting for review.
            if let fold {
                ctx.draw(Text("▸ " + fold.label).font(.system(size: max(7, 8 * vp.scale), weight: .semibold)),
                           in: CGRect(x: box.minX + 8 * vp.scale, y: box.maxY - 14 * vp.scale, width: w - 16 * vp.scale, height: 12 * vp.scale))
            }
        }
        // Words on the lines, over everything, on a pill so they read over lines and cards.
        for label in labels {
            var t = ctx
            t.opacity = label.dim ? 0.35 : 1
            let text = Text(label.text).font(label.money ? .caption.weight(.semibold) : .caption2).foregroundStyle(label.money ? label.color : .primary)
            let resolved = t.resolve(text)
            let sz = resolved.measure(in: CGSize(width: 260, height: 40))
            let pill = CGRect(x: label.at.x - sz.width / 2 - 4, y: label.at.y - sz.height / 2 - 1, width: sz.width + 8, height: sz.height + 2)
            // A label wider than the visible line would cover the cards: it waits for hover or selection (the card and the
            // list say the same words).
            if !label.force, pill.width > label.room - 6 || cardBoxes.contains(where: { $0.intersects(pill) }) { continue }
            t.fill(Path(roundedRect: pill, cornerRadius: 4), with: .color(Color(nsColor: .windowBackgroundColor).opacity(0.9)))
            t.stroke(Path(roundedRect: pill, cornerRadius: 4), with: .color(label.color.opacity(0.4)), lineWidth: 0.5)
            t.draw(resolved, at: CGPoint(x: label.at.x, y: label.at.y))
        }
        // Collapsed groups: one card each, at the centre of what they hold, with the count.
        for (g, p) in groups {
            let c = vp.toScreen(p)
            let box = CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
            let shape = Path(roundedRect: box, cornerRadius: 12 * vp.scale)
            ctx.fill(shape, with: .color(.secondary.opacity(0.12)))
            ctx.stroke(shape, with: .color(.secondary), style: StrokeStyle(lineWidth: 1, dash: [6, 3]))
            if vp.scale > 0.3 {
                ctx.draw(Image(systemName: "square.stack.3d.up"), in: CGRect(x: box.minX + 6 * vp.scale, y: box.minY + 6 * vp.scale, width: 14 * vp.scale, height: 14 * vp.scale))
                ctx.draw(Text("\(g.title) — \(g.members.count) (collapsed)").font(.system(size: max(8, 11 * vp.scale), weight: .medium)),
                         in: CGRect(x: box.minX + 24 * vp.scale, y: box.minY + 6 * vp.scale, width: w - 30 * vp.scale, height: h - 10 * vp.scale))
            }
        }
    }

    /// The outline of a card of this shape.
    static func outline(_ shape: CaseMapNodeShape, _ box: CGRect, scale: Double) -> Path {
        switch shape {
        case .capsule: return Path(roundedRect: box, cornerRadius: box.height / 2)
        case .box: return Path(roundedRect: box, cornerRadius: 1)
        case .notched, .foldedCorner:
            let cut = 12 * scale
            var p = Path()
            if shape == .notched {
                p.move(to: CGPoint(x: box.minX + cut, y: box.minY)); p.addLine(to: CGPoint(x: box.maxX, y: box.minY))
                p.addLine(to: CGPoint(x: box.maxX, y: box.maxY)); p.addLine(to: CGPoint(x: box.minX, y: box.maxY))
                p.addLine(to: CGPoint(x: box.minX, y: box.minY + cut))
            } else {
                p.move(to: CGPoint(x: box.minX, y: box.minY)); p.addLine(to: CGPoint(x: box.maxX - cut, y: box.minY))
                p.addLine(to: CGPoint(x: box.maxX, y: box.minY + cut)); p.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
                p.addLine(to: CGPoint(x: box.minX, y: box.maxY))
            }
            p.closeSubpath()
            return p
        case .titleCard: return Path(roundedRect: box, cornerRadius: 10 * scale)
        case .card, .dateTab, .statusBar, .smallCard: return Path(roundedRect: box, cornerRadius: 8 * scale)
        }
    }

    /// Where each collapsed group's card sits: clear of every shown item and every earlier card
    /// (CaseMapLayout.groupCardPoint), so a card never covers an item; same result whatever is on screen.
    private var groupCards: [(CaseMapGroup, CaseMapPoint)] {
        var occupied = result.shown.compactMap { map.displayPlacements[$0]?.point }
        var out: [(CaseMapGroup, CaseMapPoint)] = []
        for g in result.collapsedGroups {
            guard let p = CaseMapLayout.groupCardPoint(g.members.compactMap { map.displayPlacements[$0]?.point }, avoiding: occupied) else { continue }
            out.append((g, p))
            occupied.append(p)
        }
        return out
    }

    // MARK: Hover, Quick look and the card

    private func target(at location: CGPoint, vp: CaseMapViewport, drawn: [CaseMapNodeID], lines: [DrawnLink]) -> CaseMapWorkspaceModel.Selection? {
        let w = vp.toWorld(x: location.x, y: location.y)
        if let hit = CaseMapLayout.hit(w, ids: drawn, positions: map.displayPlacements) { return .node(hit) }
        let p = CaseMapPoint(x: location.x, y: location.y)
        let near = lines.map { ($0, CaseMapEdgeGeometry.distance(p, to: $0.curve)) }.filter { $0.1 <= 6 }.min { $0.1 < $1.1 }
        return near.map { .link($0.0.link.id) }
    }

    private func hover(_ phase: HoverPhase, vp: CaseMapViewport, drawn: [CaseMapNodeID], lines: [DrawnLink]) {
        switch phase {
        case .active(let location):
            guard dragNode == nil, panStart == nil, zoomStart == nil else { map.hovered = nil; return }
            let t = target(at: location, vp: vp, drawn: drawn, lines: lines)
            if t == map.hovered, t != nil { map.hoverPoint = location; return }
            guard t != pendingHover else { return }
            pendingHover = t
            dwell?.cancel()
            if t == nil { map.hovered = nil; return }
            dwell = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled, pendingHover == t else { return }
                map.hoverPoint = location
                map.hovered = t
            }
        case .ended:
            dwell?.cancel(); pendingHover = nil; map.hovered = nil
        }
    }

    private func quickLook() -> KeyPress.Result {
        guard map.selection != nil else { return .ignored }
        map.quickLook.toggle()
        return .handled
    }

    private func arrow(_ key: KeyEquivalent, drawn: [CaseMapNodeID]) -> KeyPress.Result {
        guard case .node(let id)? = map.selection else {
            if let first = drawn.sorted().first { map.select(.node(first)); return .handled }
            return .ignored
        }
        let dir: CaseMapLayout.Direction = key == .upArrow ? .up : key == .downArrow ? .down : key == .leftArrow ? .left : .right
        guard let next = CaseMapLayout.neighbour(of: id, direction: dir, ids: drawn, positions: map.displayPlacements) else { return .ignored }
        map.select(.node(next))
        return .handled
    }

    private func card(for target: CaseMapWorkspaceModel.Selection) -> CaseMapHoverCard? {
        switch target {
        case .node(let id):
            guard let n = projection.node(id) else { return nil }
            return CaseMapHoverCard.node(n, in: projection, places: map.sourcePlaces, caseWord: caseWord,
                                         kindLabel: CaseMapPersonaLabels.label(n.kind, persona: persona?.applicationID))
        case .link(let lid):
            guard let l = projection.link(lid) else { return nil }
            return CaseMapHoverCard.link(l, in: projection, places: map.sourcePlaces, caseWord: caseWord)
        }
    }

    private func sources(of target: CaseMapWorkspaceModel.Selection) -> [CaseMapSourceRef] {
        switch target {
        case .node(let id): return projection.node(id)?.sources ?? []
        case .link(let lid): return projection.link(lid)?.sources ?? []
        }
    }

    /// 12 points from the pointer (or beside the selected item for Quick look), flipped at the right and bottom edges.
    private func cardOffset(_ target: CaseMapWorkspaceModel.Selection, vp: CaseMapViewport, size: CGSize) -> CGSize {
        var anchor = map.hoverPoint
        if map.quickLook || anchor == .zero {
            switch target {
            case .node(let id):
                if let p = map.displayPlacements[id]?.point {
                    let s = vp.toScreen(p)
                    anchor = CGPoint(x: s.x + CaseMapLayout.nodeWidth / 2 * vp.scale, y: s.y)
                }
            case .link(let lid):
                if let l = projection.link(lid), let a = map.displayPlacements[l.from]?.point, let b = map.displayPlacements[l.to]?.point {
                    let s = vp.toScreen(CaseMapPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2))
                    anchor = CGPoint(x: s.x, y: s.y)
                }
            }
        }
        var x = anchor.x + 12, y = anchor.y + 12
        let h = cardHeight
        if x + 320 > size.width { x = max(4, anchor.x - 332) }
        if y + h > size.height { y = max(4, min(anchor.y - 12 - h, size.height - h - 4)) }
        return CGSize(width: x, height: y)
    }

    // MARK: VoiceOver

    @ViewBuilder private func accessibilityItems(drawn: [CaseMapNodeID], groups: [(CaseMapGroup, CaseMapPoint)]) -> some View {
        // M9 — items and links drawn on the canvas, each with its label and value (state, review, pinned, selected);
        // activating one selects it for the inspector. Map story P3: each carries its card's lines as custom content.
        ForEach(drawn, id: \.self) { id in
            if let n = projection.node(id) {
                let nodeCard = card(for: .node(id))
                Rectangle().accessibilityLabel(CaseMapSpoken.nodeLabel(n))
                    .accessibilityValue(CaseMapSpoken.nodeValue(n, pinned: map.displayPlacements[id]?.pinned == true, selected: map.selection == .node(id)))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { map.select(.node(id)) }
                    .accessibilityAction(named: "Show links") { map.select(.node(id)); map.quickLook = true }
                    .modifier(CaseMapCardContent(card: nodeCard))
                    .modifier(CaseMapAddFoundAction(id: id, add: CaseMapStoryRules.isFoundName(id) ? addFoundName : nil))
            }
        }
        let drawnSet = Set(drawn)
        ForEach(result.links.filter { lid in projection.link(lid).map { drawnSet.contains($0.from) && drawnSet.contains($0.to) } ?? false }, id: \.self) { lid in
            if let l = projection.link(lid) {
                Rectangle().accessibilityLabel(CaseMapSpoken.linkLabel(l, in: projection))
                    .accessibilityValue(CaseMapSpoken.linkValue(l, selected: map.selection == .link(lid)))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { map.select(.link(lid)) }
                    .modifier(CaseMapCardContent(card: card(for: .link(lid))))
            }
        }
        ForEach(groups, id: \.0.id) { g, _ in
            Rectangle().accessibilityLabel("\(g.title): \(g.members.count) item(s), collapsed")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens the group.")
                .accessibilityAction { Task { await map.toggleCollapse(g.id, repository: repository, actor: actor) } }
        }
    }

    // MARK: Interaction

    private func dragGesture(vp: CaseMapViewport, drawn: [CaseMapNodeID]) -> some Gesture {
        DragGesture(minimumDistance: 3)
            .onChanged { v in
                if dragNode == nil && panStart == nil {
                    map.hideCard()
                    let w = vp.toWorld(x: v.startLocation.x, y: v.startLocation.y)
                    if let hit = CaseMapLayout.hit(w, ids: drawn, positions: map.displayPlacements) { dragNode = hit } else { panStart = vp }
                }
                if dragNode != nil { dragOffset = v.translation }
                else if let start = panStart {
                    var n = start
                    n.originX = start.originX - v.translation.width / start.scale
                    n.originY = start.originY - v.translation.height / start.scale
                    map.setViewport(n)
                }
            }
            .onEnded { v in
                if let id = dragNode, let p = map.displayPlacements[id]?.point {
                    let target = CaseMapPoint(x: (p.x + v.translation.width / vp.scale).rounded(), y: (p.y + v.translation.height / vp.scale).rounded())
                    Task { await map.move(id, to: target, repository: repository) }
                }
                dragNode = nil; dragOffset = .zero; panStart = nil
            }
    }

    private func tap(_ location: CGPoint, vp: CaseMapViewport, drawn: [CaseMapNodeID], lines: [DrawnLink], groups: [(CaseMapGroup, CaseMapPoint)]) {
        focused = true
        let w = vp.toWorld(x: location.x, y: location.y)
        if let hit = CaseMapLayout.hit(w, ids: drawn, positions: map.displayPlacements) {
            // MAP-09 — ⌘-click chooses items together (for Arrange, Pin and Unpin); a plain click selects one.
            if NSEvent.modifierFlags.contains(.command) { map.toggleMulti(hit) } else { map.select(.node(hit)) }
            return
        }
        if let g = groups.first(where: { abs($0.1.x - w.x) <= CaseMapLayout.nodeWidth / 2 && abs($0.1.y - w.y) <= CaseMapLayout.nodeHeight / 2 }) {
            Task { await map.toggleCollapse(g.0.id, repository: repository, actor: actor) }
            return
        }
        // A line: within a few points of its curve (map story P1 — the curve as drawn, not the straight centre line).
        if let t = target(at: location, vp: vp, drawn: drawn, lines: lines), case .link = t { map.select(t); return }
        map.select(nil)
    }

    static func distance(_ p: CaseMapPoint, _ a: CaseMapPoint, _ b: CaseMapPoint) -> Double {
        CaseMapEdgeGeometry.segmentDistance(p, a, b)
    }

    private func zoom(to scale: Double, around point: CGPoint, from start: CaseMapViewport) {
        let s = max(CaseMapViewport.minScale, min(CaseMapViewport.maxScale, scale))
        let anchor = start.toWorld(x: point.x, y: point.y)
        map.setViewport(CaseMapViewport(scale: s, originX: anchor.x - point.x / s, originY: anchor.y - point.y / s))
    }

    private func fitAll(_ size: CGSize) -> CaseMapViewport? {
        guard size.width > 0, let b = CaseMapLayout.bounds(of: result.shown.compactMap { map.displayPlacements[$0]?.point }) else { return nil }
        return CaseMapLayout.fit(b, width: size.width, height: size.height)
    }

    @ViewBuilder private func controls(vp: CaseMapViewport, geo: CGSize, cull: (drawn: [CaseMapNodeID], offScreen: Int, overCap: Int)) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Button { zoom(to: vp.scale * 1.25, around: CGPoint(x: geo.width / 2, y: geo.height / 2), from: vp) } label: { Label("Zoom in", systemImage: "plus.magnifyingglass") }
                    .keyboardShortcut("=", modifiers: [.command, .control])
                Button { zoom(to: vp.scale / 1.25, around: CGPoint(x: geo.width / 2, y: geo.height / 2), from: vp) } label: { Label("Zoom out", systemImage: "minus.magnifyingglass") }
                    .keyboardShortcut("-", modifiers: [.command, .control])
                Button { if let f = fitAll(geo) { map.setViewport(f) } } label: { Label("Fit all", systemImage: "arrow.up.left.and.arrow.down.right") }
                    .help("Fit everything shown in this view")
                Button {
                    guard case .node(let id)? = map.selection else { return }
                    let pts = ([id] + projection.links(of: id).map { $0.from == id ? $0.to : $0.from }).compactMap { map.displayPlacements[$0]?.point }
                    if let b = CaseMapLayout.bounds(of: pts) { map.setViewport(CaseMapLayout.fit(b, width: geo.width, height: geo.height)) }
                } label: { Label("Fit selection", systemImage: "scope") }
                    .help("Fit the selected item and what links to it")
                if case .node(let id)? = map.selection {
                    if !CaseMapFolds.descendants(of: id, in: projection).isEmpty, map.frame == nil {
                        Button { Task { await map.toggleFold(id, repository: repository, actor: actor) } } label: {
                            Label(map.isFolded(id) ? "Unfold branch" : "Fold branch", systemImage: map.isFolded(id) ? "chevron.down.square" : "chevron.right.square")
                        }
                        .help("Folds what hangs under this item (what was taken from it, its results and work, what was placed in it) into its card, which counts them and says how many are new, blocked or waiting for review.")
                    }
                    Button { Task { await map.togglePin(id, repository: repository) } } label: {
                        Label(map.displayPlacements[id]?.pinned == true ? "Unpin" : "Pin", systemImage: map.displayPlacements[id]?.pinned == true ? "pin.slash" : "pin")
                    }
                    Button { Task { await map.hide(id, repository: repository, actor: actor) } } label: { Label("Hide from this view", systemImage: "eye.slash") }
                    Button { map.quickLook.toggle() } label: { Label("Quick look", systemImage: "text.bubble") }
                        .help("Shows the selected item's card: its kind, sources with their pages, state, and who recorded it (Space does the same).")
                }
            }
            .labelStyle(.iconOnly).buttonStyle(.bordered).controlSize(.small)
            // Map story P2 — a name found in the documents joins the case with one click, never on its own.
            if case .node(let id)? = map.selection, CaseMapStoryRules.isFoundName(id), let addFoundName, let n = projection.node(id) {
                Button { addFoundName(id) } label: { Label("Add “\(n.title)” to \(CaseMapHoverCard.thisCase(caseWord))", systemImage: "person.crop.circle.badge.plus") }
                    .buttonStyle(.borderedProminent).controlSize(.small)
                    .help("Makes this name a person of this \(caseWord), linked to the name in the documents. Nothing else changes.")
                    .accessibilityIdentifier("case.map.addFoundName")
            }
            if cull.overCap > 0 {
                Text("Showing \(cull.drawn.count) of the items in this area (display limit \(Self.drawCap)); \(cull.overCap) more are here — zoom in, or use the list.")
                    .font(.caption2).padding(4).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 4))
            }
            if cull.offScreen > 0 {
                Text("\(cull.offScreen) shown item(s) are outside this area — Fit all brings them in.")
                    .font(.caption2).foregroundStyle(.secondary).padding(4).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 4))
            }
            if projection.foundNamesTotal > 0 {
                Text(Self.foundNamesLine(total: projection.foundNamesTotal, drawn: projection.foundNamesDrawn, caseWord: caseWord))
                    .font(.caption2).foregroundStyle(.secondary).padding(4).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 4))
                    .accessibilityIdentifier("case.map.foundNames")
            }
            ForEach(projection.ledgerNotes, id: \.self) { note in
                Text(note).font(.caption2).foregroundStyle(.secondary).padding(4).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 4))
            }
        }
        .padding(8)
    }

    /// "14 other names in the documents are not people of this case — 12 are drawn faded; select one to add it."
    static func foundNamesLine(total: Int, drawn: Int, caseWord: String) -> String {
        let of = CaseMapHoverCard.thisCase(caseWord)
        let lead = "\(total) name(s) in the documents are not people of \(of)"
        if drawn >= total { return lead + " — drawn faded; select one to add it." }
        return lead + " — the \(drawn) named most often are drawn faded (select one to add it); the other \(total - drawn) are counted, not drawn."
    }
}

/// Map story P3 — the card beside the pointer (and the Quick look): the same lines VoiceOver reads.
struct CaseMapHoverCardView: View {
    let card: CaseMapHoverCard
    /// Reduce Transparency: an opaque background.
    var opaque = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(card.heading, systemImage: card.symbol).font(.callout.weight(.semibold)).lineLimit(3)
            ForEach(card.lines, id: \.self) { line in
                VStack(alignment: .leading, spacing: 0) {
                    Text(line.title).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Text(line.text).font(.caption).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text(card.hint).font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: 320, alignment: .leading)
        .background(opaque ? AnyShapeStyle(Color(nsColor: .windowBackgroundColor)) : AnyShapeStyle(.regularMaterial), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.secondary.opacity(0.3), lineWidth: 0.5))
        .shadow(radius: 4, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("case.map.hoverCard")
    }
}

/// VoiceOver: the card's lines as custom content (the same words as the hover card).
struct CaseMapCardContent: ViewModifier {
    let card: CaseMapHoverCard?
    func body(content: Content) -> some View {
        guard let card else { return AnyView(content) }
        return card.lines.reduce(AnyView(content)) { view, line in
            AnyView(view.accessibilityCustomContent(Text(line.title), Text(line.text)))
        }
    }
}

/// VoiceOver: "Add to the case" on a name found in the documents.
struct CaseMapAddFoundAction: ViewModifier {
    let id: CaseMapNodeID
    let add: ((CaseMapNodeID) -> Void)?
    func body(content: Content) -> some View {
        if let add { content.accessibilityAction(named: "Add to the case") { add(id) } } else { content }
    }
}

/// The equivalent list: the same items, filters, selection and inspector; keyboard and VoiceOver.
struct CaseMapList: View {
    let map: CaseMapWorkspaceModel
    let projection: CaseMapProjection
    let result: CaseMapViewResult
    let repository: CaseMapRepository?
    let actor: String
    /// Smart-map M1 — open a row's record as a frame (the inspector's command, here for the keyboard path).
    var openFrame: (CaseMapNodeID) -> Void = { _ in }
    /// Map story P2 — "Add to the case" for a name found in the documents (nil: not offered).
    var addFoundName: ((CaseMapNodeID) -> Void)? = nil
    /// M9 — pages shown per section (and for the links); every row stays reachable through "Show more". Deep dive batch 5:
    /// kept in the model, so a reveal opens the page that holds its row.
    private var pages: [String: Int] { map.listPages }
    private var caseWord: String { WorkProfile.persona(forCase: map.caseID, AppDefaults.store)?.caseWord ?? "case" }

    var body: some View {
        List(selection: Binding<CaseMapWorkspaceModel.Selection?>(get: { map.selection }, set: { map.select($0) })) {
            ForEach(CaseMapListPaging.sections(projection, result: result), id: \.title) { section in
                let page = CaseMapListPaging.visible(section.ids, pages: pages[section.title] ?? 1)
                Section("\(section.title) (\(section.ids.count))") {
                    ForEach(Array(page.rows), id: \.self) { id in
                        if let n = projection.node(id) { row(n).tag(CaseMapWorkspaceModel.Selection.node(id)) }
                    }
                    if page.remaining > 0 { moreButton(section.title, remaining: page.remaining) }
                }
            }
            if !result.collapsedGroups.isEmpty {
                Section("Collapsed groups") {
                    ForEach(result.collapsedGroups) { g in
                        Button { Task { await map.toggleCollapse(g.id, repository: repository, actor: actor) } } label: {
                            Label("\(g.title) — \(g.members.count) item(s), collapsed. Expand", systemImage: "square.stack.3d.up")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            if !result.links.isEmpty {
                let linkPage = CaseMapListPaging.visible(result.links, pages: pages["links"] ?? 1)
                Section("Links (\(result.links.count))") {
                    ForEach(Array(linkPage.rows), id: \.self) { lid in
                        if let l = projection.link(lid) {
                            // Map story P1: the line's own words (the amount on money) and, for a line drawn from the records,
                            // its state ("Belongs to this matter — from the case file") in the profession's word.
                            let words = CaseMapHoverCard.worded(CaseMapStyle.label(l, in: projection), caseWord: caseWord)
                            VStack(alignment: .leading, spacing: 1) {
                                Label("\(projection.node(l.from)?.title ?? "?") — \(words) → \(projection.node(l.to)?.title ?? "?")",
                                      systemImage: l.type.stroke == .solid ? "line.diagonal" : "line.diagonal.arrow")
                                    .lineLimit(2)
                                Text(CaseMapHoverCard.worded(l.status.text, caseWord: caseWord)).foregroundStyle(.secondary).lineLimit(1)
                            }
                            .font(.caption)
                            .tag(CaseMapWorkspaceModel.Selection.link(lid))
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel(CaseMapSpoken.linkLabel(l, in: projection))
                            .accessibilityValue(CaseMapSpoken.linkValue(l, selected: map.selection == .link(lid)))
                            .modifier(CaseMapCardContent(card: CaseMapHoverCard.link(l, in: projection, places: map.sourcePlaces, caseWord: caseWord)))
                        }
                    }
                    if linkPage.remaining > 0 { moreButton("links", remaining: linkPage.remaining) }
                }
            }
        }
        .listStyle(.inset)
        .accessibilityIdentifier("case.map.list")
    }

    private func moreButton(_ key: String, remaining: Int) -> some View {
        Button("Show \(min(remaining, CaseMapListPaging.pageSize)) more (\(remaining) not shown yet)") { map.listPages[key] = (pages[key] ?? 1) + 1 }
            .buttonStyle(.borderless).font(.caption)
            .help("The list shows long sections a page at a time so it stays quick; every item is reachable.")
    }

    private func row(_ n: CaseMapNode) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: n.kind.symbol).frame(width: 18).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(n.title).lineLimit(2)
                Label(n.status.text, systemImage: n.status.kind.symbol).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if let f = result.folds[n.id] { Text("▸ " + f.label).font(.caption2.weight(.semibold)).lineLimit(1) }
            if map.isInSubset(n.id) { Image(systemName: "largecircle.fill.circle").font(.caption).accessibilityLabel("In the chosen range") }
            if map.multiSelection.contains(n.id) { Image(systemName: "checkmark.circle.fill").font(.caption).accessibilityLabel("Chosen") }
            if map.displayPlacements[n.id]?.pinned == true { Image(systemName: "pin.fill").font(.caption).accessibilityLabel("Pinned") }
            Text(n.review.label).font(.caption2).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(CaseMapSpoken.nodeLabel(n))
        .accessibilityValue(CaseMapSpoken.nodeValue(n, pinned: map.displayPlacements[n.id]?.pinned == true, selected: map.selection == .node(n.id)))
        .accessibilityAction(named: "Open as frame") { openFrame(n.id) }
        .contextMenu {
            Button("Open as frame") { openFrame(n.id) }
            if CaseMapStoryRules.isFoundName(n.id), let addFoundName { Button("Add to the case") { addFoundName(n.id) } }
            if !CaseMapFolds.descendants(of: n.id, in: projection).isEmpty, map.frame == nil {
                Button(map.isFolded(n.id) ? "Unfold branch" : "Fold branch") { Task { await map.toggleFold(n.id, repository: repository, actor: actor) } }
            }
            Button(map.multiSelection.contains(n.id) ? "Remove from the choice" : "Choose with others") { map.toggleMulti(n.id) }
            Button("Hide from this view") { Task { await map.hide(n.id, repository: repository, actor: actor) } }
            Button(map.displayPlacements[n.id]?.pinned == true ? "Unpin" : "Pin") { Task { await map.togglePin(n.id, repository: repository) } }
        }
    }
}
