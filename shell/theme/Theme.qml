pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "bar-style.js" as BarStyle

// Design tokens. Components read colors, type, spacing and motion only from here.
// Colors come from theme/palettes/<name>.json so app theme generators share one source.
Singleton {
  id: root

  // "light" or "dark". Set with `datum mode light|dark`, which writes the
  // state file below; the shell follows the file.
  // forceMode overrides the file (snapshot mode renders both).
  property string forceMode: ""
  // The software renderer clips the top row of glyphs at fractional scales.
  readonly property int textStyle: Quickshell.env("QT_QUICK_BACKEND") === "software" ? Text.Sunken : Text.Normal
  readonly property string themeName: forceMode || (modeFile.text().trim() === "dark" ? "dark" : "light")

  FileView {
    id: modeFile
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/datum/mode"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }

  // blockLoading fills the file before bindings run; parse it here so the
  // first color evaluation already has the palette.
  property var t: { try { const s = themeFile.text(); return s ? JSON.parse(s) : ({}); } catch (e) { return ({}); } }

  FileView {
    id: themeFile
    path: Quickshell.shellPath("theme/palettes/" + root.themeName + ".json")
    blockLoading: true   // tokens must exist before the first frame
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      let o;
      try { o = JSON.parse(text()); } catch (e) { console.error("datum: palette " + root.themeName + ": " + e); root.t = ({}); return; }
      const need = ["paper", "surface", "paperRaised", "well", "track", "ink", "inkMutedAlpha", "inkFaintAlpha",
        "seam", "scrim", "signal", "signalText", "signalInk", "compute", "store", "link"];
      const miss = need.filter((k) => !(k in o));
      if (miss.length) console.error("datum: palette " + root.themeName + " missing: " + miss.join(", "));
      root.t = o;
    }
  }

  // Four layers, darkest first in dark mode: paper, surface, paperRaised, well.
  // No fallbacks: a missing key is logged above and the validator catches it.
  readonly property color paper: t.paper
  readonly property color surface: t.surface
  readonly property color paperRaised: t.paperRaised
  readonly property color well: t.well
  readonly property color track: t.track          // the unlit part of a meter
  readonly property color ink: t.ink
  readonly property color inkMuted: Qt.alpha(ink, t.inkMutedAlpha)
  // Qt reads an 8-digit hex color as #AARRGGBB; palette files use CSS order
  // (#RRGGBBAA), so alpha tokens go through here.
  function css(s) {
    if (!s || s.length !== 9) return s
    return Qt.rgba(parseInt(s.slice(1, 3), 16) / 255, parseInt(s.slice(3, 5), 16) / 255, parseInt(s.slice(5, 7), 16) / 255, parseInt(s.slice(7, 9), 16) / 255)
  }
  readonly property color inkFaint: Qt.alpha(ink, t.inkFaintAlpha)   // hover
  readonly property color seam: css(t.seam)  // between rows of a list
  readonly property color edge: Qt.tint(paperRaised, Qt.alpha(ink, 0.09))    // around a floating thing
  readonly property color focus: ink                           // keyboard focus
  readonly property color signal: t.signal     // fills and lines
  readonly property color signalText: t.signalText   // red words: 4.5:1 on paper
  readonly property color signalInk: t.signalInk   // on a red fill. Not "onSignal": QML reads on... as a handler
  // Data channels, for live data only: compute (CPU, power), store (memory,
  // disk, charge), link (network, audio, display).
  readonly property color compute: t.compute
  readonly property color store: t.store
  readonly property color link: t.link

  // Type. look.face is "geist", "sometype" or an installed font; look.mono "" follows it.
  readonly property string sans: Look.face === "geist" ? "Geist" : Look.face === "sometype" ? "Sometype Mono" : Look.face
  readonly property string mono: Look.mono || (Look.face === "sometype" ? "Sometype Mono" : "Geist Mono")
  readonly property string dots: "Doto"
  readonly property int sizeCaption: 12
  readonly property int sizeLabel: 13
  readonly property int sizeHint: 14      // sans: hints, secondary lines
  readonly property int sizeBody: 15      // sans: body, values, inputs, menu items
  readonly property int sizeRow: 16       // sans: Settings row labels, page summaries
  readonly property int sizePage: 32      // sans 500: Settings page titles
  readonly property int sizeTitle: 22
  // The one number a surface is about, in dots. Dots need size: never below 40.
  readonly property int sizeFigure: 56

  // Grid
  readonly property int unit: 8
  readonly property int gapXs: 4
  readonly property int gapS: 8
  readonly property int gapSm: 12
  readonly property int gapM: 16
  readonly property int gapL: 24
  readonly property int gapXl: 48
  // Bar layout from bar.side and bar.shape: side, left, floating, height, spacing, title.
  readonly property var barStyle: BarStyle.barStyle(Look.barSide, Look.barShape)
  readonly property bool barLeft: barStyle.left
  readonly property int barHeight: barStyle.height
  readonly property int barWidth: barStyle.width
  // Space the bar takes from the top and the left edge of a screen.
  readonly property int barTop: barLeft ? 0 : barHeight
  readonly property int barInset: barLeft ? barWidth : 0
  // Heights of things to click: S in dense parts (with a larger click area),
  // M for buttons, choices, lists and fields, L for launcher rows and footers.
  readonly property int controlS: 24
  readonly property int controlM: 32
  readonly property int controlL: 40
  readonly property int hairline: 1
  readonly property int focusRing: 2      // keyboard focus, open dropdown, focused field
  // Wallpaper mode: the widgets float on rounded tiles, the floating bar rounds
  // its two pills, and a scrim (a black gradient) darkens the top and bottom.
  readonly property int roundTile: 14
  // The fill of a floating thing on a wallpaper (tiles, floating-bar pills).
  readonly property color glass: Qt.alpha(paperRaised, 0.86)
  readonly property color scrim: t.scrim

  // Motion (see docs/design-language.md)
  // Reduce motion (look.reduceMotion): every change shows at once, nothing
  // slides or spins. The slow idle dim stays: it is a warning, and only fades.
  readonly property bool still: Look.reduceMotion
  readonly property real speed: still ? 0 : 1
  readonly property int durDefault: Math.round(220 * speed)
  readonly property int durClose: Math.round(140 * speed)
  readonly property int durFast: Math.round(90 * speed)      // OSD and hover in
  readonly property int durTypeOnPerChar: 12
  readonly property int durBlink: 530                        // text cursor half period
  readonly property int durDim: 4000                         // idle dim fade
  readonly property int slideOpen: still ? 0 : 8                         // px a panel travels when opening
  readonly property var curveEmphasized: [0.2, 0, 0, 1, 1, 1]
}
