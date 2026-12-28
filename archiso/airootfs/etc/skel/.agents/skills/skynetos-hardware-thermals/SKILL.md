---
name: skynetos-hardware-thermals
description: Monitor AMD CPU/GPU temperatures, manage fans safely across LACT and CoolerControl boundaries, and inspect controllers/sensors.
---

# SkynetOS Hardware & Thermal Management

- **Strict Control Boundaries (Never Violate)**:
  - **AMD Radeon GPU** (clocks, power cap, voltage, GPU fan curve): Exclusively managed by **LACT (`lactd`)** and `skynet-gpu-profile`.
  - **CPU, AIO Pump, Case Fans & RGB**: Exclusively managed by **CoolerControl (`coolercontrold`)**, `liquidctl`, and `lm_sensors` (`sensors`).
- **Thermal Watchdog (`skynet-thermal-guard`)**: Monitors AMD CPU (alert at 96°C) and AMD GPU junction/hotspot (alert at 105°C) with a 5-minute cooldown, dispatching alerts to the active Noctalia desktop session.
- **Peripherals (`skynet-controller-watch`)**: Tracks Bluetooth/USB gamepads and triggers profile/notification hooks.
- **Quick Read-Only Checks**:
  - `sensors` for CPU/motherboard/NVMe temps.
  - `lact cli info` (or `/sys/class/drm/card*/device/hwmon/hwmon*/temp*_input`) for AMD GPU edge/junction temps.
  - `systemctl --failed` and `journalctl -p err -b --no-pager -n 30` for hardware/driver faults.
