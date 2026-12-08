// Fast accessibility reader for the GUI walks (AppleScript's `entire contents` takes minutes on a full case screen).
// Built by scripts/gui-walk/lib.sh with swiftc on first use. Walks the app's windows (and their sheets) through the
// AX API directly.
//   axq dump              → role|title|description|value|identifier, one element per line
//   axq click <id>        → presses the element with that accessibility identifier ("clicked" / "not found")
//   axq focus <id>        → focuses it ("focused" / "not found")
import AppKit
import ApplicationServices

let bundleID = "ecosanskritiinnovation.Kalsmritikosh"
guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first else { print("no app"); exit(2) }
let root = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(root, 5)

func attr(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func str(_ e: AXUIElement, _ name: String) -> String {
    guard let v = attr(e, name) else { return "" }
    if let s = v as? String { return s.replacingOccurrences(of: "\n", with: " ") }
    if let n = v as? NSNumber { return n.stringValue }
    return ""
}
func children(_ e: AXUIElement) -> [AXUIElement] { (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }

func walk(_ e: AXUIElement, depth: Int = 0, _ visit: (AXUIElement) -> Bool) -> Bool {
    if visit(e) { return true }
    guard depth < 60 else { return false }
    for c in children(e) where walk(c, depth: depth + 1, visit) { return true }
    return false
}
let windows = (attr(root, kAXWindowsAttribute) as? [AXUIElement]) ?? []
let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "dump" {
case "dump":
    // axq dump sheet → only what the windows' sheets hold (an answer sheet, without the case behind it)
    var roots = windows
    if args.count > 2 && args[2] == "sheet" {
        roots = []
        for w in windows { _ = walk(w) { e in if str(e, kAXRoleAttribute) == "AXSheet" { roots.append(e) }; return false } }
    }
    for w in roots {
        _ = walk(w) { e in
            let line = [str(e, kAXRoleAttribute), str(e, kAXTitleAttribute), str(e, kAXDescriptionAttribute),
                        str(e, kAXValueAttribute), str(e, kAXIdentifierAttribute)]
            if !(line[1] + line[2] + line[3] + line[4]).isEmpty { print(line.joined(separator: "|")) }
            return false
        }
    }
case "click", "focus", "menu", "segment":
    guard args.count > 2 else { exit(2) }
    let id = args[2]
    var found: AXUIElement?
    for w in windows where found == nil {
        _ = walk(w) { e in
            if str(e, kAXIdentifierAttribute) == id { found = e; return true }
            return false
        }
    }
    guard let e = found else { print("not found"); exit(1) }
    switch args[1] {
    case "focus":
        AXUIElementSetAttributeValue(e, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        print("focused")
    case "menu":
        // axq menu <id> <item title>: open the pop-up / menu button, press the item with that title
        guard args.count > 3 else { exit(2) }
        AXUIElementPerformAction(e, kAXPressAction as CFString)
        var item: AXUIElement?
        for _ in 0..<20 where item == nil {
            usleep(150_000)
            _ = walk(e) { m in
                if str(m, kAXRoleAttribute) == "AXMenuItem" && str(m, kAXTitleAttribute) == args[3] { item = m; return true }
                return false
            }
        }
        guard let item else {
            var names: [String] = []
            _ = walk(e) { m in if str(m, kAXRoleAttribute) == "AXMenuItem" { names.append(str(m, kAXTitleAttribute)) }; return false }
            AXUIElementPerformAction(e, kAXCancelAction as CFString)
            print("no item: " + names.joined(separator: " / ")); exit(1)
        }
        AXUIElementPerformAction(item, kAXPressAction as CFString)
        print("chosen")
    case "segment":
        // axq segment <id> <text>: press the radio button (segment) whose title or description contains the text
        guard args.count > 3 else { exit(2) }
        var seg: AXUIElement?
        _ = walk(e) { r in
            if str(r, kAXRoleAttribute) == "AXRadioButton" && (str(r, kAXTitleAttribute) + " " + str(r, kAXDescriptionAttribute)).contains(args[3]) { seg = r; return true }
            return false
        }
        guard let seg else { print("no segment"); exit(1) }
        AXUIElementPerformAction(seg, kAXPressAction as CFString)
        print("clicked")
    default:
        AXUIElementPerformAction(e, kAXPressAction as CFString)
        print("clicked")
    }
default:
    exit(2)
}
