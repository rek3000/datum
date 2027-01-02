pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Design tokens. Components read colors, type, spacing and motion only from here.
// Colors come from theme/palettes/<name>.json so app theme generators share one source.
Singleton {
  id: root

  // "light" or "dark". Set with `datum mode light|dark`, which writes the
  // state file below; the shell follows the file.
  // forceMode overrides the file (snapshot mode renders both).
  property string forceMode: ""
  // The software renderer cuts the top row of glyphs at fractional scales. A
  // transparent Sunken style (styleColor "transparent") keeps it, at the same
  // weight. Outline keeps it too, but makes text bolder. The Overview draws on
  // the GPU and does not need this.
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

  property var t: ({})

  FileView {
    id: themeFile
    path: Quickshell.shellPath("theme/palettes/" + root.themeName + ".json")
    blockLoading: true   // tokens must exist before the first frame
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try { root.t = JSON.parse(text()); } catch (e) { console.warn("datum: bad palette", e); }
    }
  }

  // Color
  // Four layers, darkest first in dark mode: the screen (paper), what lies on
  // it (surface: desktop displays, settings groups, windows), what floats
  // (paperRaised: panels, menus, notifications), and controls (well). Layers
  // differ in fill. Nothing has an outline but floating things, which get one
  // quiet edge, because an app's own color can be under them.
  readonly property color paper: t.paper ?? "#CFD5D7"
  readonly property color surface: t.surface ?? "#E2E7E8"
  readonly property color paperRaised: t.paperRaised ?? "#EEF2F2"
  readonly property color well: t.well ?? "#D3DADC"
  readonly property color track: t.track ?? "#C6CED0"          // the unlit part of a meter
  readonly property color ink: t.ink ?? "#101619"
  readonly property color inkMuted: Qt.alpha(ink, t.inkMutedAlpha ?? 0.74)
  readonly property color inkFaint: Qt.alpha(ink, t.inkFaintAlpha ?? 0.10)   // hover
  readonly property color seam: Qt.alpha(ink, 0.07)            // between rows of a list
  readonly property color edge: Qt.tint(paperRaised, Qt.alpha(ink, 0.09))    // around a floating thing
  readonly property color focus: ink                           // keyboard focus
  readonly property color signal: t.signal ?? "#F2361D"     // fills and lines
  readonly property color signalText: t.signalText ?? signal   // red words: 4.5:1 on paper
  readonly property color signalInk: t.signalInk ?? "#FFFFFF"   // on a red fill. Not "onSignal": QML reads on... as a handler
  // Data channels: one fixed color per kind of quantity, for lines, meters
  // and drawings that carry live data. Never for chrome or attention.
  //   compute  processor and power: CPU, watts, power profile
  //   store    things that fill: memory, disk, battery charge, energy
  //   link     things that flow: network, audio, Bluetooth, display links
  readonly property color compute: t.compute ?? "#2B4FCC"
  readonly property color store: t.store ?? "#0F7A45"
  readonly property color link: t.link ?? "#7139C9"

  // Type
  // Fonts for the whole shell, chosen on the Appearance page and read from
  // settings.json here so Theme stays a leaf. look.face sets all text: "geist",
  // "sometype" or the name of an installed font. look.mono sets keys and
  // commands: "" follows look.face. Doto draws the clock and large values.
  readonly property string sans: lookFace === "geist" ? "Geist" : lookFace === "sometype" ? "Sometype Mono" : lookFace
  readonly property string mono: lookMono || (lookFace === "sometype" ? "Sometype Mono" : "Geist Mono")
  readonly property string dots: "Doto"
  property string lookFace: "geist"
  property string lookMono: ""
  FileView {
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/datum/settings.json"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        const d = JSON.parse(text());
        root.lookFace = d?.look?.face || "geist";
        root.lookMono = d?.look?.mono ?? "";
        root.still = d?.look?.reduceMotion === true;
        root.barSide = d?.bar?.side === "left" ? "left" : "top";
        root.barShape = ["ruler", "pills"].includes(d?.bar?.shape) ? d.bar.shape : "strip";
      } catch (e) {}
    }
  }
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
  // Bar: a 40 px strip along the top, or a 56 px column on the left with
  // big workspace blocks (bar.side in settings.json, Appearance page).
  property string barSide: "top"
  readonly property bool barLeft: barSide === "left"
  // Shape of the top bar (bar.shape): strip (40 px, the color of the screen),
  // ruler (24 px of ticks, the current one full height) or pills (40 px of
  // clear screen with two floating pills). All reserve the same height, so
  // panels hang from the same edge.
  property string barShape: "strip"
  readonly property bool barRuler: !barLeft && barShape === "ruler"
  readonly property bool barPills: !barLeft && barShape === "pills"
  readonly property int barHeight: barRuler ? 24 : 40
  readonly property int barWidth: 56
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
  // Wallpaper mode: the widgets float on rounded tiles, the pills bar rounds
  // its two pills, and a scrim (a black gradient) darkens the top and bottom.
  readonly property int roundTile: 14
  readonly property color scrim: "#000000"

  // Motion (see docs/design-language.md)
  // Reduce motion (look.reduceMotion): every change shows at once, nothing
  // slides or spins. The slow idle dim stays: it is a warning, and only fades.
  property bool still: false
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
