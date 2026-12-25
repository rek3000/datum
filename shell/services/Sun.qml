pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
        const p = text.trim().split(" ");
        const m = (p[0] ?? "").match(/^([+-]\d{2})(\d{2})(\d{2})?([+-]\d{3})(\d{2})(\d{2})?$/);
        if (!m) return;
        const dms = (d, mi, s) => { const sign = d.startsWith("-") ? -1 : 1; return sign * (Math.abs(parseInt(d)) + parseInt(mi) / 60 + parseInt(s || 0) / 3600); };
        root.zoneLat = dms(m[1], m[2], m[3]);
        root.zoneLon = dms(m[4], m[5], m[6]);
        root.zone = p[1] ?? "";
        root.zonePlace = root.zone.split("/").pop().replace(/_/g, " ");
      }
    }
  }

  // Minutes after local midnight, or -1 (polar day or night).
  function event(date, rising) {
    if (!ready) return -1;
    const rad = Math.PI / 180;
    const start = new Date(date.getFullYear(), 0, 0);
    const n = Math.floor((date - start) / 86400000);
    const g = 2 * Math.PI / 365 * (n - 1 + 0.5);
    const eqt = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
    const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
    const cosH = Math.cos(90.833 * rad) / (Math.cos(lat * rad) * Math.cos(decl)) - Math.tan(lat * rad) * Math.tan(decl);
    if (cosH < -1 || cosH > 1) return -1;
    const ha = Math.acos(cosH) / rad;
    const utc = 720 - 4 * (lon + (rising ? ha : -ha)) - eqt;     // minutes, UTC
    return ((utc - date.getTimezoneOffset()) % 1440 + 1440) % 1440;
  }
  // Recomputed when the date (not every second) or the place changes.
  readonly property int rise: { Time.date; lat; lon; return Math.round(event(new Date(), true)); }
  readonly property int set: { Time.date; lat; lon; return Math.round(event(new Date(), false)); }
  function hm(m) { return m < 0 ? "--" : String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0"); }
}
