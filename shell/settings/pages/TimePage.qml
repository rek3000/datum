import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../primitives"
import "../../services"
import ".."

// Clock and calendar format (settings.json time.*), the time zone
// (timedatectl, asks for the password through polkit), and the place used
// for the sun path, the calendar's daylight line and the night filter's
// sunset schedule (settings.json place.*).
Page {
  id: root
  stub: [
    ["ZONE", Time.tz],
    ["PLACE", (Sun.place || "—").toUpperCase()],
    ["SUN", Sun.ready ? Sun.hm(Sun.rise) + "–" + Sun.hm(Sun.set) : "—"],
  ]

  // Zones from zone1970.tab, sorted.
  property var zones: []
  Process {
    running: true
    command: ["sh", "-c", "awk '!/^#/ { print $3 }' /usr/share/zoneinfo/zone1970.tab | sort -u"]
    stdout: StdioCollector { onStreamFinished: root.zones = text.trim().split("\n").filter((z) => z) }
  }
  property string zone: Sun.zone
  // The shell reads the zone once, so it restarts after a change.
  Process {
    id: setZone
    property string to: ""
    command: ["sh", "-c", 'timedatectl set-timezone "$1" && pkill -f "^qs -c datum$"', "sh", to]
    onExited: (code) => {
      if (code === 0) { root.zone = to; Status.show("Time zone · " + to + " · shell restarted"); }
      else Status.show("Time zone not changed");
    }
  }
  function num(t) { const v = parseFloat(String(t).replace(",", ".")); return isNaN(v) ? NaN : v; }

  Section { name: "CLOCK" }
  SettingRow {
    label: "Clock"
    hint: "Bar, desktop clock and lock screen."
    Segmented { options: [{ label: "24 H", value: "24" }, { label: "12 H", value: "12" }]; current: Settings.value("time.clock"); onPicked: (v) => Settings.set("time.clock", v) }
  }
  SettingRow {
    label: "Date"
    hint: "Date in the bar."
    Segmented {
      options: ["dd.MM.yy", "yyyy-MM-dd", "MM/dd/yy"].map((f) => ({ label: Qt.formatDate(Time.now, f), value: f }))
      current: Settings.value("time.date"); onPicked: (v) => Settings.set("time.date", v)
    }
  }

  Section { name: "CALENDAR" }
  SettingRow {
    label: "Week starts on"
    Segmented { options: [{ label: "MONDAY", value: "monday" }, { label: "SUNDAY", value: "sunday" }]; current: Settings.value("time.weekStart"); onPicked: (v) => Settings.set("time.weekStart", v) }
  }
  SettingRow {
    label: "Week numbers"
    hint: "ISO weeks down the left of the month."
    Toggle { checked: Settings.value("time.weekNumbers"); onToggled: (c) => Settings.set("time.weekNumbers", c) }
  }

  Section { name: "TIME ZONE" }
  SettingRow {
    label: "Time zone"
    hint: "Asks for your password. The shell restarts to follow."
    say: root.zone
    Stepper {
      textWidth: 240
      text: root.zone.replace(/_/g, " ")
      options: root.zones.map((z) => z.replace(/_/g, " "))
      index: root.zones.indexOf(root.zone)
      onPicked: (i) => { setZone.to = root.zones[i]; setZone.running = true; }
    }
  }

  Section { name: "PLACE"; note: Sun.ready ? Sun.lat.toFixed(2) + ", " + Sun.lon.toFixed(2) : "" }
  SettingRow {
    label: "Place"
    hint: "For the sun path, the calendar's daylight and the night filter at sunset. No location service: the time zone's city, or a place you set."
    Segmented {
      options: [{ label: "TIME ZONE", value: "zone" }, { label: "BY HAND", value: "manual" }]
      current: Settings.value("place.mode")
      onPicked: (v) => {
        // Start from the zone's city, so the first switch changes nothing.
        if (v === "manual" && !Settings.value("place.lat") && !Settings.value("place.lon")) {
          Settings.set("place.lat", Math.round(Sun.zoneLat * 100) / 100);
          Settings.set("place.lon", Math.round(Sun.zoneLon * 100) / 100);
          Settings.set("place.name", Sun.zonePlace);
        }
        Settings.set("place.mode", v);
      }
    }
  }
  SettingRow {
    label: "Name"
    dim: Settings.value("place.mode") !== "manual"
    Field { fieldWidth: 200; text: Settings.value("place.name"); placeholder: "Home"; onAccepted: (t) => Settings.set("place.name", t.trim()) }
  }
  SettingRow {
    label: "Latitude"
    hint: "Degrees, north positive. Example: 10.78"
    dim: Settings.value("place.mode") !== "manual"
    Field {
      fieldWidth: 120; mono: true
      text: String(Settings.value("place.lat"))
      valid: { const v = root.num(shown); return !isNaN(v) && v >= -90 && v <= 90; }
      onAccepted: (t) => { const v = root.num(t); if (!isNaN(v) && v >= -90 && v <= 90) Settings.set("place.lat", v); }
    }
  }
  SettingRow {
    label: "Longitude"
    hint: "Degrees, east positive. Example: 106.70"
    dim: Settings.value("place.mode") !== "manual"
    Field {
      fieldWidth: 120; mono: true
      text: String(Settings.value("place.lon"))
      valid: { const v = root.num(shown); return !isNaN(v) && v >= -180 && v <= 180; }
      onAccepted: (t) => { const v = root.num(t); if (!isNaN(v) && v >= -180 && v <= 180) Settings.set("place.lon", v); }
    }
  }
}
