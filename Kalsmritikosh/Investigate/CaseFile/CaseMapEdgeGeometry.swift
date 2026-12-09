//
//  CaseMapEdgeGeometry.swift
//  Kalsmritikosh
//
//  Map story P1 (docs/MAP_STORY_DESIGN_2026-12-09.md §3.1 "Geometry"), PURE: where a line between two cards runs.
//  • A line is a quadratic curve from the edge of one card to the edge of the other (never from centre to centre), so its
//    arrowhead sits ON the target card's border — before, it was drawn 30 units from the centre, under the card.
//  • Several lines between the same two cards bend apart (±12·k), so none hides another.
//  • A label sits on the curve, moved along it when two labels would collide; hit-testing follows the curve.
//  Coordinates are whatever the caller uses (the canvas works in screen points); nothing here knows about SwiftUI.
//

import Foundation

public nonisolated struct CaseMapCurve: Sendable, Equatable {
    /// Where the line leaves the source card (on its border).
    public let start: CaseMapPoint
    /// The quadratic control point (the middle of the straight line when the offset is 0).
    public let control: CaseMapPoint
    /// Where the line meets the target card (on its border): the arrowhead's tip.
    public let end: CaseMapPoint

    /// The point at `t` (0…1) along the curve.
    public func point(_ t: Double) -> CaseMapPoint {
        let u = 1 - t
        return CaseMapPoint(x: u * u * start.x + 2 * u * t * control.x + t * t * end.x,
                            y: u * u * start.y + 2 * u * t * control.y + t * t * end.y)
    }
    /// The direction the curve arrives at its end (unit vector), for the arrowhead.
    public var endDirection: (x: Double, y: Double) {
        var dx = end.x - control.x, dy = end.y - control.y
        if dx == 0 && dy == 0 { dx = end.x - start.x; dy = end.y - start.y }
        let len = (dx * dx + dy * dy).squareRoot()
        return len > 0 ? (dx / len, dy / len) : (1, 0)
    }
    /// Points along the curve (for drawing tests and hit-testing).
    public func samples(_ n: Int = 24) -> [CaseMapPoint] { (0...n).map { point(Double($0) / Double(n)) } }
}

public nonisolated enum CaseMapEdgeGeometry {
    /// The bend between parallel lines (each further line bends 12 more).
    public static let parallelSpacing = 24.0

    /// Where the ray from `inside` towards `toward` leaves the rectangle centred on `centre` with half-size (hw, hh).
    /// `toward` outside the rectangle is the usual case; inside it, the centre is returned.
    public static func exit(centre: CaseMapPoint, halfWidth hw: Double, halfHeight hh: Double, toward p: CaseMapPoint) -> CaseMapPoint {
        let dx = p.x - centre.x, dy = p.y - centre.y
        guard dx != 0 || dy != 0 else { return centre }
        let tx = dx != 0 ? hw / abs(dx) : .infinity
        let ty = dy != 0 ? hh / abs(dy) : .infinity
        let t = min(tx, ty)
        guard t < 1 else { return centre }   // the point is inside the card
        return CaseMapPoint(x: centre.x + dx * t, y: centre.y + dy * t)
    }

    /// The line from card A (centre `a`) to card B (centre `b`), bent by `offset` (positive: to the left of A→B), cut at
    /// both cards' borders.
    public static func curve(from a: CaseMapPoint, to b: CaseMapPoint, halfWidth hw: Double, halfHeight hh: Double, offset: Double = 0) -> CaseMapCurve {
        let mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2
        let dx = b.x - a.x, dy = b.y - a.y
        let len = (dx * dx + dy * dy).squareRoot()
        // The control point is twice the wanted bend from the middle (a quadratic's apex is half-way to its control point).
        let nx = len > 0 ? -dy / len : 0, ny = len > 0 ? dx / len : 0
        let control = CaseMapPoint(x: mx + nx * offset * 2, y: my + ny * offset * 2)
        let start = exit(centre: a, halfWidth: hw, halfHeight: hh, toward: control)
        let end = exit(centre: b, halfWidth: hw, halfHeight: hh, toward: control)
        return CaseMapCurve(start: start, control: control, end: end)
    }

    /// For each line, its bend: lines between the same two cards (either direction) spread evenly around the straight
    /// line, in the order of their ids (deterministic). A single line is straight.
    public static func parallelOffsets(_ links: [CaseMapLink]) -> [String: Double] {
        var groups: [String: [CaseMapLink]] = [:]
        for l in links {
            let (lo, hi) = l.from < l.to ? (l.from, l.to) : (l.to, l.from)
            groups["\(lo.key)|\(hi.key)", default: []].append(l)
        }
        var out: [String: Double] = [:]
        for (_, ls) in groups {
            let sorted = ls.sorted { $0.id < $1.id }
            let n = sorted.count
            for (k, l) in sorted.enumerated() {
                var off = (Double(k) - Double(n - 1) / 2) * parallelSpacing
                // The bend is measured to the left of the line's OWN direction: a reversed line flips it, so both sides
                // of the pair stay apart.
                if l.to < l.from { off = -off }
                out[l.id] = off
            }
        }
        return out
    }

    /// Where a label sits on the curve: the middle, or along it (t = 0.35, then 0.65) when the middle is too close to a
    /// label already placed. Returns the point and the `t` used.
    public static func labelAnchor(_ c: CaseMapCurve, avoiding placed: [CaseMapPoint], minDistance: Double = 18) -> (point: CaseMapPoint, t: Double) {
        for t in [0.5, 0.35, 0.65, 0.25, 0.75] {
            let p = c.point(t)
            if !placed.contains(where: { $0.distance(to: p) < minDistance }) { return (p, t) }
        }
        return (c.point(0.5), 0.5)
    }

    /// The closest distance from `p` to the curve.
    public static func distance(_ p: CaseMapPoint, to c: CaseMapCurve) -> Double {
        let s = c.samples()
        var best = Double.infinity
        for i in 0..<(s.count - 1) { best = min(best, segmentDistance(p, s[i], s[i + 1])) }
        return best
    }

    /// Whether `p` is within `tolerance` of the curve.
    public static func hitTest(_ p: CaseMapPoint, _ c: CaseMapCurve, tolerance: Double) -> Bool { distance(p, to: c) <= tolerance }

    static func segmentDistance(_ p: CaseMapPoint, _ a: CaseMapPoint, _ b: CaseMapPoint) -> Double {
        let dx = b.x - a.x, dy = b.y - a.y
        let len2 = dx * dx + dy * dy
        guard len2 > 0 else { return p.distance(to: a) }
        let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2))
        return p.distance(to: CaseMapPoint(x: a.x + t * dx, y: a.y + t * dy))
    }

    /// The arrowhead's three corners: the tip on the card's border and two corners back along the line (outside the card).
    public static func arrowhead(_ c: CaseMapCurve, length: Double = 10, halfWidth: Double = 5) -> [CaseMapPoint] {
        let d = c.endDirection
        let tip = c.end
        let base = CaseMapPoint(x: tip.x - d.x * length, y: tip.y - d.y * length)
        return [tip, CaseMapPoint(x: base.x - d.y * halfWidth, y: base.y + d.x * halfWidth),
                CaseMapPoint(x: base.x + d.y * halfWidth, y: base.y - d.x * halfWidth)]
    }
}
