pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "sun-core.js" as SunCore

// Sunrise and sunset. The place is the reference city of the system time
// zone (its coordinates in /usr/share/zoneinfo/zone1970.tab), so no
// location service is needed, unless Settings > Time and place sets one by
// hand (place.mode "manual"). NOAA's simple solar formula, good to a
// minute or two.
Singleton {
  id: root
  property real zoneLat: NaN
  property real zoneLon: NaN
  property string zonePlace: ""        // "Ho Chi Minh"
  property string zone: ""             // "Asia/Ho_Chi_Minh"
  readonly property bool manual: Settings.value("place.mode") === "manual"
  readonly property real lat: manual ? Number(Settings.value("place.lat")) : zoneLat
  readonly property real lon: manual ? Number(Settings.value("place.lon")) : zoneLon
  readonly property string place: manual ? (Settings.value("place.name") || lat.toFixed(2) + ", " + lon.toFixed(2)) : zonePlace
  readonly property bool ready: !isNaN(lat) && !isNaN(lon)

  Process {
    running: true
    command: ["sh", "-c", "z=$(readlink /etc/localtime | sed 's#.*zoneinfo/##'); awk -v z=\"$z\" '$3 == z { print $2, $3; exit }' /usr/share/zoneinfo/zone1970.tab"]
    stdout: StdioCollector {
      onStreamFinished: {
        const z = SunCore.parseZone(text);
        if (!z) return;
        root.zoneLat = z.lat; root.zoneLon = z.lon;
        root.zone = z.zone; root.zonePlace = z.place;
      }
    }
  }

  // Recomputed when the date (not every second) or the place changes.
  function event(date, rising) { return ready ? SunCore.event(date, rising, lat, lon) : -1; }
  readonly property int rise: { Time.date; lat; lon; return Math.round(event(new Date(), true)); }
  readonly property int set: { Time.date; lat; lon; return Math.round(event(new Date(), false)); }
  function hm(m) { return SunCore.hm(m); }
  // Where the sun is now: elevation and azimuth in degrees, and the compass
  // name of that azimuth. Reckoned once a minute (Time.now).
  readonly property var at: { Time.now; return ready ? SunCore.position(new Date(), lat, lon) : null; }
  readonly property real elev: at ? at.elev : NaN
  readonly property real azim: at ? at.azim : NaN
  readonly property string dir: at ? SunCore.heading(at.azim) : "--"
  readonly property string coord: ready ? SunCore.coords(lat, lon) : ""
}
