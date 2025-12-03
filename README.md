# Power Remote

Power Remote is a Flutter application for controlling an ESP32‑based power controller
(for example, a light timer) over Wi‑Fi. It helps you:

- Connect your phone to the ESP32 access‑point network.
- Turn the relay ON/OFF remotely.
- Start timers (quick presets or custom) to automatically turn the relay off.
- View a history of all actions and errors in a local log.

The companion firmware for the ESP32 lives in `esp32code.ino`.

---

## Features

- **Connection flow**
  - From the home screen, **Connect Device** attempts to reach the ESP32 using `DeviceService.checkConnection`.
  - On **success**, the app opens the **Control** page.
  - On **failure**, the app opens a **Connection Guide** page with step‑by‑step instructions and a retry button.
  - Connection state is also reflected in a small status indicator and text label.

- **Control page (`ControlPage`)**
  - Toggle the relay **ON/OFF** via HTTP endpoints (`/on`, `/off`).
  - **Quick timers** (e.g. 30s, 1m, 5m, 10m, 30m, 1h) using the `/timer?sec=X` API.
  - **Custom timer** in seconds, minutes, hours, or a scheduled time (next occurrence of a chosen clock time).
  - Live status polling: regularly fetches `/status` from the ESP32 to show whether the relay is on and how many seconds remain.

- **Connection guide (`ConnectionGuidePage`)**
  - Simple checklist for enabling Wi‑Fi, connecting to the ESP32 SSID (`LightTimerESP`), returning to the app, and retrying.
  - Retry button calls `DeviceService.checkConnection` again and, on success, navigates directly to `ControlPage`.

- **Activity logs (`LogsPage`)**
  - Every successful or failed command (`/on`, `/off`, `/timer`) is stored locally via `sqflite`.
  - Logs include: action, optional duration, timestamp, and status text.
  - Logs are shown in reverse chronological order with clear success/error icons.

- **Settings (`SettingsPage`)**
  - Toggle between **test server** and **ESP32** base URLs (managed by `SettingsService`).
  - Enable/disable notification flags (hook point for timer‑complete alerts).
  - Button to **clear all logs** from the local database.

- **Neumorphic UI**
  - Custom `NeumorphicContainer`, `ElectricButton`, and `ConnectionIndicator` widgets give the app a soft, modern look.

---

## Architecture Overview

- **Entry point**: `lib/main.dart` bootstraps `PowerRemoteApp` and sets the theme, then loads `HomePage`.
- **Pages**
  - `HomePage` – status + primary actions (`Connect Device`, `Show QR Code`, `View Logs`).
  - `ControlPage` – main remote control UI.
  - `LogsPage` – local action history.
  - `SettingsPage` – configuration and maintenance.
  - `ConnectionGuidePage` – fallback guide when the device is unreachable.
- **Services**
  - `DeviceService` – HTTP client for `/status`, `/on`, `/off`, `/timer` and basic connectivity checks.
  - `NetworkScanner` – Android‑focused helpers for scanning Wi‑Fi, connecting to `LightTimerESP`, and checking current SSID.
  - `SettingsService` – reads/writes base URLs and flags using `shared_preferences`.
  - `DatabaseService` – `sqflite` wrapper for the `logs` table.
- **Model**
  - `LogEntry` (`log_model.dart`) – typed representation of each log row.

---

## Requirements

- **Flutter SDK**: `>=3.9.2`
- **Dart SDK**: compatible with the SDK constraint in `pubspec.yaml`
- Target platforms: Android (main focus for Wi‑Fi control), plus standard Flutter desktop/web targets if desired.

Key dependencies (see `pubspec.yaml` for full list):

- Networking: `http`, `connectivity_plus`
- Wi‑Fi / permissions: `wifi_scan`, `wifi_iot`, `permission_handler`
- Storage: `sqflite`, `path`, `shared_preferences`
- UI: `qr_flutter`, `lottie`, `app_settings`

---

## Running the App

1. **Install dependencies**

   ```bash
   flutter pub get
   ```

2. **Flash / configure the ESP32**

   - Flash the firmware from `esp32code.ino` (or your own compatible sketch).
   - Ensure the device exposes an access‑point with:
     - SSID: `LightTimerESP`
     - Password: `12345678`
   - The ESP32 should expose HTTP endpoints:
     - `GET /status` – returns JSON `{ relayOn, remaining }`
     - `GET /on`, `GET /off`
     - `GET /timer?sec=<seconds>`

3. **Run on a device**

   ```bash
   flutter run
   ```

   For best results, use a **physical Android device**, since Wi‑Fi APIs like `wifi_iot` and `wifi_scan` require real hardware.

---

## Typical User Flow

1. Open **Power Remote** → Home shows current connection status.
2. Tap **Connect Device**.
   - If the phone can reach the ESP32 (`DeviceService.checkConnection` succeeds), the app opens **Control**.
   - If not, it opens **Connection Guide**, which walks the user through Wi‑Fi setup and offers a **Retry Connection** button.
3. On **Control**, use ON/OFF, quick timers, or custom timers to control the relay.
4. Open **Logs** to see a history of all operations and any errors.
5. Use **Settings** to switch between test/ESP32 servers and clear logs.

---

## Development Notes

- Linting is configured via `analysis_options.yaml` using `flutter_lints`.
- Logs are stored locally only; there is no remote analytics.
- The app currently focuses on a single ESP32 device; extending to multiple devices would mostly involve extending `SettingsService` and the connection UI.

