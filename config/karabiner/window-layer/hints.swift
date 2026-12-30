// Cheat-sheet overlay for the Karabiner window layer (Hyper+Z).
//
// Karabiner starts this when the layer opens. It exits when the layer closes, which
// Karabiner signals by touching `closedFile`, so nothing stays running in between.
// Build and install it with bin/build-window-layer-hints.
//
//   window-layer-hints              show the overlay until the layer closes
//   window-layer-hints --png FILE   draw the panel to an image instead
import AppKit

let closedFile = NSHomeDirectory() + "/.cache/window-layer-closed"

// Palette and type
func white(_ a: CGFloat) -> NSColor { NSColor(white: 1, alpha: a) }
let panelColor = NSColor(srgbRed: 0.09, green: 0.10, blue: 0.13, alpha: 0.94)
let accent = NSColor(srgbRed: 0.902, green: 0.706, blue: 0.314, alpha: 1)
let (muted, line, fill) = (white(0.42), white(0.34), white(0.80))

func family(_ name: String, _ size: CGFloat) -> NSFont? {
  NSFontManager.shared.font(withFamily: name, traits: [], weight: 5, size: size)
}
func textFont(_ size: CGFloat) -> NSFont { family("Helvetica Neue", size) ?? .systemFont(ofSize: size) }
let keyFont =
  ["Iosevka Nano", "Iosevka NFM", "Iosevka Term", "Iosevka", "JetBrains Mono", "Fira Code", "SF Mono", "Menlo"]
  .lazy.compactMap { family($0, 14) }.first ?? .monospacedSystemFont(ofSize: 14, weight: .regular)

// Metrics
let padding: CGFloat = 26, colGap: CGFloat = 30, keyW: CGFloat = 92, gap: CGFloat = 10
let iconW: CGFloat = 26, iconH: CGFloat = 17, descW: CGFloat = 104
let rowH: CGFloat = 26, headerH: CGFloat = 24, sectionGap: CGFloat = 14, titleH: CGFloat = 44
let colW = keyW + gap + iconW + gap + descW

// Content. Keep in step with the "Window Layer" rule in karabiner.json.
enum Icon {
  case frame(CGFloat, CGFloat, CGFloat, CGFloat)  // x, y, w, h as fractions of the screen
  case move, larger, smaller, nextDisplay, undo
}
typealias Section = (title: String, rows: [(key: String, icon: Icon, desc: String)])
let columns: [[Section]] = [
  [
    ("Edges", [
      ("H", .frame(0, 0, 0.5, 1), "Left"), ("L", .frame(0.5, 0, 0.5, 1), "Right"),
      ("K", .frame(0, 0, 1, 0.5), "Top"), ("J", .frame(0, 0.5, 1, 0.5), "Bottom"),
    ]),
    ("Left / right size", [
      ("⇧  H L", .frame(0, 0, 1 / 3, 1), "Third"), ("⌥  H L", .frame(0, 0, 2 / 3, 1), "Two-thirds"),
      ("⌘  H L", .frame(0, 0, 0.75, 1), "Three-quarter"),
    ]),
  ],
  [
    ("Corners", [
      ("I", .frame(0, 0, 0.5, 0.5), "Top left"), ("O", .frame(0.5, 0, 0.5, 0.5), "Top right"),
      (",", .frame(0, 0.5, 0.5, 0.5), "Bottom left"), (".", .frame(0.5, 0.5, 0.5, 0.5), "Bottom right"),
    ]),
    ("Focus", [("␣", .frame(0.25, 0, 0.5, 1), "Center"), ("⏎", .frame(0, 0, 1, 1), "Maximize")]),
  ],
  [
    ("Screen", [("N", .nextDisplay, "Next monitor"), ("U", .undo, "Undo layout")]),
    ("Nudge", [("←  ↓ ↑ →", .move, "Move"), ("⇧ ↑", .larger, "Grow"), ("⇧ ↓", .smaller, "Shrink")]),
  ],
]
func height(_ sections: [Section]) -> CGFloat {
  sections.reduce(0) { $0 + headerH + CGFloat($1.rows.count) * rowH } + CGFloat(sections.count - 1) * sectionGap
}
let panelSize = NSSize(
  width: padding * 2 + CGFloat(columns.count) * colW + CGFloat(columns.count - 1) * colGap,
  height: padding * 2 + titleH + columns.map(height).max()!)

final class HintsView: NSView {
  override var isFlipped: Bool { true }

  /// Draw `s` on the baseline that body text of the same size would use at `y`, so mixed fonts line up.
  func text(_ s: String, _ font: NSFont, _ color: NSColor, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, right: Bool = false) {
    let str = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color])
    // Some key glyphs overhang their advance width, so right-align the ink itself.
    let ink = CTLineGetBoundsWithOptions(CTLineCreateWithAttributedString(str), .useGlyphPathBounds)
    let baseline = y + textFont(font.pointSize).ascender
    str.draw(with: NSRect(x: right ? x + w - ink.width - ink.minX : x, y: baseline, width: 0, height: 0), options: [])
  }
  func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: NSColor, stroke: Bool = false) {
    let path = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
    color.set()
    stroke ? path.stroke() : path.fill()
  }
  func triangle(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ c: (CGFloat, CGFloat)) {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: a.0, y: a.1))
    for p in [b, c] { path.line(to: NSPoint(x: p.0, y: p.1)) }
    path.close()
    fill.set()
    path.fill()
  }

  func draw(_ icon: Icon, _ x: CGFloat, _ y: CGFloat) {
    let (W, H) = (iconW, iconH)
    func screen() { box(x, y, W, H, 2.5, line, stroke: true) }
    switch icon {
    case let .frame(fx, fy, fw, fh):
      screen()
      let (sw, sh) = (W - 4, H - 4)
      box(x + 2 + fx * sw, y + 2 + fy * sh, fw * sw, fh * sh, 1.5, fill)
    case .move:
      let (cx, cy, a, l) = (x + W / 2, y + H / 2, CGFloat(3.2), CGFloat(5))
      box(cx - 2.5, cy - 2.5, 5, 5, 1, fill)
      triangle((cx, y + 0.5), (cx - a, y + 0.5 + l), (cx + a, y + 0.5 + l))
      triangle((cx, y + H - 0.5), (cx - a, y + H - 0.5 - l), (cx + a, y + H - 0.5 - l))
      triangle((x + 0.5, cy), (x + 0.5 + l, cy - a), (x + 0.5 + l, cy + a))
      triangle((x + W - 0.5, cy), (x + W - 0.5 - l, cy - a), (x + W - 0.5 - l, cy + a))
    case .larger, .smaller:
      screen()
      let (m, s) = (CGFloat(2.5), CGFloat(7))
      for (ox, oy, dx, dy) in [(m, m, s, s), (W - m, m, -s, s), (m, H - m, s, -s), (W - m, H - m, -s, -s)] {
        let (px, py) = (x + ox, y + oy)
        if case .larger = icon {
          triangle((px, py), (px + dx, py), (px, py + dy))
        } else {
          triangle((px + dx, py), (px, py + dy), (px + dx, py + dy))
        }
      }
    case .nextDisplay:
      let w = (W - 3) / 2
      box(x, y + 2, w, H - 4, 2, line, stroke: true)
      box(x + w + 3, y + 2, w, H - 4, 2, line, stroke: true)
      box(x + w + 5, y + 4, w - 4, H - 8, 1, fill)
    case .undo:
      screen()
      let path = NSBezierPath()
      path.lineWidth = 2
      path.move(to: NSPoint(x: x + W - 6, y: y + 5))
      for p in [(x + 8, y + 5), (x + 8, y + H - 5), (x + W - 7, y + H - 5)] { path.line(to: NSPoint(x: p.0, y: p.1)) }
      fill.set()
      path.stroke()
      triangle((x + 5, y + 5), (x + 10, y + 2), (x + 10, y + 8))
    }
  }

  override func draw(_ dirtyRect: NSRect) {
    let inner = bounds.width - padding * 2
    box(0, 0, bounds.width, bounds.height, 16, panelColor)
    box(0.5, 0.5, bounds.width - 1, bounds.height - 1, 15.5, white(0.09), stroke: true)
    text("Window Layout", textFont(20), white(0.96), padding, padding - 2, inner)
    text("⎋ exit", textFont(13), muted, padding, padding + 3, inner, right: true)
    box(padding, padding + titleH - 12, inner, 1, 0, white(0.10))

    for (i, sections) in columns.enumerated() {
      let x = padding + CGFloat(i) * (colW + colGap)
      var y = padding + titleH
      for section in sections {
        text(section.title.uppercased(), textFont(11), muted, x, y, colW)
        y += headerH
        for row in section.rows {
          text(row.key, keyFont, accent, x, y + 4, keyW, right: true)
          draw(row.icon, x + keyW + gap, y + 4)
          text(row.desc, textFont(14), white(0.82), x + keyW + gap + iconW + gap, y + 4, descW)
          y += rowH
        }
        y += sectionGap
      }
    }
  }
}

let view = HintsView(frame: NSRect(origin: .zero, size: panelSize))

if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--png" {
  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
  view.cacheDisplay(in: view.bounds, to: rep)
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
  exit(0)
}

/// True when the layer closed after this process started, even if that was before the panel appeared.
func layerClosed() -> Bool {
  var info = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride, st = stat()
  var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
  guard sysctl(&mib, 4, &info, &size, nil, 0) == 0, stat(closedFile, &st) == 0 else { return false }
  let start = info.kp_proc.p_starttime
  return (st.st_mtimespec.tv_sec, st.st_mtimespec.tv_nsec) > (start.tv_sec, Int(start.tv_usec) * 1000)
}

/// The screen holding the frontmost app's front window.
func targetScreen() -> NSScreen? {
  let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
  let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
  let front = windows?.first {
    $0[kCGWindowOwnerPID as String] as? pid_t == pid && $0[kCGWindowLayer as String] as? Int == 0
  }
  guard let dict = front?[kCGWindowBounds as String] as? NSDictionary,
    let r = CGRect(dictionaryRepresentation: dict), let primary = NSScreen.screens.first
  else { return NSScreen.main }
  let center = NSPoint(x: r.midX, y: primary.frame.maxY - r.midY)
  return NSScreen.screens.first { $0.frame.contains(center) } ?? NSScreen.main
}

if !FileManager.default.fileExists(atPath: closedFile) {
  try? FileManager.default.createDirectory(atPath: NSHomeDirectory() + "/.cache", withIntermediateDirectories: true)
  FileManager.default.createFile(atPath: closedFile, contents: nil)
  try? FileManager.default.setAttributes([.modificationDate: Date.distantPast], ofItemAtPath: closedFile)
}
let watch = DispatchSource.makeFileSystemObjectSource(
  fileDescriptor: open(closedFile, O_EVTONLY), eventMask: [.attrib, .delete, .rename], queue: .main)
watch.setEventHandler { exit(0) }
watch.resume()
if layerClosed() { exit(0) }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let panel = NSPanel(
  contentRect: view.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
panel.contentView = view
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = false
panel.ignoresMouseEvents = true
panel.level = .screenSaver
panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
if let area = targetScreen()?.visibleFrame {
  panel.setFrameOrigin(NSPoint(x: area.midX - panelSize.width / 2, y: area.midY - panelSize.height / 2))
}
panel.alphaValue = 0
panel.orderFrontRegardless()
NSAnimationContext.runAnimationGroup {
  $0.duration = 0.12
  panel.animator().alphaValue = 1
}
app.run()
