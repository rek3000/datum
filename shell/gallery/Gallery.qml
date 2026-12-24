import QtQuick
import "../theme"
import "../primitives"
import "../bar"
import "../services"

// Primitives gallery: every primitive in every state, in the current mode.
// Values shown are live where a service exists (time, battery, workspaces).
Rectangle {
  id: root
  implicitWidth: 1280
  implicitHeight: col.implicitHeight + 2 * Theme.gapXl
  color: Theme.paper

  component Section: Column {
    property string title
    default property alias body: holder.data
    spacing: Theme.gapS
    width: col.width
    Row {
      width: parent.width
      Label { text: title; strong: true; width: parent.width - mode.width }
      Label { id: mode; text: Theme.themeName; tone: "muted" }
    }
    Rule { width: parent.width; weight: Theme.sectionRule }
    Item { width: 1; height: Theme.gapXs }
    Row { id: holder; spacing: Theme.gapXl }
  }

  Column {
    id: col
    x: Theme.gapXl; y: Theme.gapXl
    width: root.width - 2 * Theme.gapXl
    spacing: Theme.gapL + 8

    Row {
      width: parent.width
      Text {
        text: "Primitives"; color: Theme.ink
        font.family: Theme.sans; font.pixelSize: 40; font.weight: Font.Medium; font.letterSpacing: -1
        width: parent.width - meta.width
      }
      MetaBlock { id: meta; caption: "Mode"; value: Theme.themeName + " · " + Time.time }
    }

    Section {
      title: "Bar"
      BarContent { width: col.width }
    }

    Section {
      title: "Cell"
      Repeater {
        model: ["empty", "occupied", "active", "inverse", "outline"]
        Column {
          required property string modelData
          spacing: 6
          Cell { text: "03"; kind: modelData }
          Label { text: modelData; tone: "muted"; size: Theme.sizeCaption }
        }
      }
      Column { spacing: 6; Mark {} Label { text: "mark"; tone: "muted"; size: Theme.sizeCaption } }
    }

    Section {
      title: "Label and rule"
      Column {
        spacing: 8
        Repeater {
          model: ["ink", "muted", "faint", "signal"]
          Label { required property string modelData; text: "Label · " + modelData; tone: modelData }
        }
      }
      Column {
        spacing: 12; width: 260
        Rule { width: parent.width }
        Rule { width: parent.width; faint: true }
        Rule { width: parent.width; weight: Theme.sectionRule }
      }
      Row {
        spacing: Theme.gapL
        MetaBlock { caption: "Day"; value: Time.day }
        MetaBlock { caption: "Date"; value: Time.date }
        MetaBlock { caption: "Battery"; value: Power.present ? Power.percent + (Power.charging ? " · charging" : "") : "none" }
        MetaBlock { caption: "Session"; value: Compositor.isHyprland ? "Hyprland" : "preview" }
      }
    }

    Section {
      title: "Tick scale"
      Column { spacing: 6; TickScale { width: 240; value: 64 } Label { text: "fill · 64"; tone: "muted"; size: Theme.sizeCaption } }
      Column { spacing: 6; TickScale { width: 240; value: 54; mode: "marker" } Label { text: "marker · 54"; tone: "muted"; size: Theme.sizeCaption } }
      Column { spacing: 6; TickScale { width: 240; value: 0 } Label { text: "fill · 0"; tone: "muted"; size: Theme.sizeCaption } }
    }

    Section {
      title: "Menu list and key legend"
      Rectangle {
        width: 300; height: menu.height + legend.height + 36
        color: Theme.paperRaised; border.color: Theme.ink; border.width: Theme.hairline
        MenuList {
          id: menu
          x: 10; y: 10; width: parent.width - 20
          currentIndex: 0
          model: [{ label: "Lock" }, { label: "Suspend" }, { label: "Log out" }, { label: "Switch to Plasma" }, "-",
                  { label: "Reboot", right: "↵↵" }, { label: "Shut down", right: "↵↵" }]
        }
        Rule { id: r; faint: true; x: 10; width: parent.width - 20; anchors.top: menu.bottom; anchors.topMargin: 6 }
        KeyLegend { id: legend; x: 10; anchors.top: r.bottom; anchors.topMargin: 8; pairs: [["Select", "▲ ▼"], ["Confirm", "↵"]] }
      }
      MenuList {
        width: 300
        currentIndex: 2
        cursor: false
        model: [{ label: "Firefox", right: "app" }, { label: "Firefox Developer Edition", right: "app" }, { label: "firecrawl", right: "dir" }]
      }
    }
  }
}
