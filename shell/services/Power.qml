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
  // One word or two for the panel header.
  readonly property string stateText: !present ? ""
    : charging ? "Charging"
    : discharging ? "On battery"
    : dev?.state === UPowerDeviceState.FullyCharged ? "Full"
    : dev?.state === UPowerDeviceState.PendingCharge ? "Not charging"
    : "Plugged in"
  // Low battery, as in Plasma: a warning at 15 %, a critical one at 5 %
  // (Settings > Power changes both). Each fires once per discharge;
  // plugging in resets them.
  readonly property int lowAt: Settings.value("power.low")
  readonly property int criticalAt: Settings.value("power.critical")
  readonly property bool low: present && discharging && percent <= lowAt
  readonly property bool critical: present && discharging && percent <= criticalAt
  property int warned: 100           // lowest threshold already announced
  onDischargingChanged: if (!discharging) warned = 100
  onPercentChanged: {
    if (!present || !discharging) return;
    if (percent <= criticalAt && warned > criticalAt) {
      warned = criticalAt;
      Quickshell.execDetached(["notify-send", "-a", "Power", "-u", "critical", "Battery critical: " + percent + "%", "Plug in now. The laptop will shut down soon."]);
    } else if (percent <= lowAt && warned > lowAt) {
      warned = lowAt;
      Quickshell.execDetached(["notify-send", "-a", "Power", "Battery low: " + percent + "%", "Plug in soon."]);
    }
  }
}
