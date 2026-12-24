pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Battery readout. Hidden on machines without a laptop battery.
Singleton {
  readonly property var dev: UPower.displayDevice
  readonly property bool present: dev?.isLaptopBattery ?? false
  readonly property int percent: {
    const p = dev?.percentage ?? 0;
    return Math.round(p <= 1 ? p * 100 : p);
  }
  readonly property bool charging: dev?.state === UPowerDeviceState.Charging
  readonly property bool discharging: dev?.state === UPowerDeviceState.Discharging
  // Low battery, as in Plasma: a warning at 15 %, a critical one at 5 %.
  // Each fires once per discharge; plugging in resets them.
  readonly property bool low: present && discharging && percent <= 15
  readonly property bool critical: present && discharging && percent <= 5
  property int warned: 100           // lowest threshold already announced
  onDischargingChanged: if (!discharging) warned = 100
  onPercentChanged: {
    if (!present || !discharging) return;
    if (percent <= 5 && warned > 5) {
      warned = 5;
      Quickshell.execDetached(["notify-send", "-a", "Power", "-u", "critical", "Battery critical: " + percent + "%", "Plug in now. The laptop will shut down soon."]);
    } else if (percent <= 15 && warned > 15) {
      warned = 15;
      Quickshell.execDetached(["notify-send", "-a", "Power", "Battery low: " + percent + "%", "Plug in soon."]);
    }
  }
}
