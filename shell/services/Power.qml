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
}
