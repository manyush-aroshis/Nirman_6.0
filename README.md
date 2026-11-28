# AgriSense Flutter App

Created by [@Srikantakumar2004](https://github.com/Srikantakumar2004).

Mobile/web dashboard for the AgriSense IoT smart agriculture & irrigation system.

## Features

- Live dashboard: soil moisture (2 sensors), temperature, humidity, tank level, pump status
- Irrigation control: manual pump ON/OFF with safety (pump blocked if tank low)
- Auto / Manual mode toggle
- History & trends with charts and summary stats
- Alerts for dry soil, low tank, device offline
- Settings: backend URL, demo mode, poll interval, theme
- Works in **Demo Mode** (simulated data) out of the box — no backend required

## Run

```bash
flutter pub get
flutter run -d chrome   # or android / ios / windows
```

## Backend integration

The app talks to the AgriSense Flask backend over REST:

- `GET  /api/latest`   -> latest reading
- `GET  /api/history?limit=50` -> history
- `POST /api/pump`     body `{"action":"on"|"off"}`
- `POST /api/mode`     body `{"mode":"auto"|"manual"}`
- `GET  /api/status`
- `GET  /api/alerts`

Reading payload:
```json
{
  "soil1": 35,
  "soil2": 42,
  "temperature": 29,
  "humidity": 65,
  "water_level": "OK",
  "pump": "OFF",
  "mode": "auto",
  "timestamp": "2026-01-01T12:00:00"
}
```

Configure the base URL in Settings (default `http://192.168.1.100:5000`).

## ESP32 firmware

The Arduino sketch is in [hardware/agrisense_esp32/agrisense_esp32.ino](hardware/agrisense_esp32/agrisense_esp32.ino). It reads two soil sensors and a DHT22, displays readings on an I2C LCD, and includes optional automatic pump control.

Pump control is disabled by default with `ENABLE_PUMP_CONTROL` set to `0`. Calibrate the soil thresholds and verify sensor wiring and relay operation before enabling it.

## Architecture

```
lib/
  core/        constants, theme
  models/      SensorReading, AlertItem
  services/    StorageService (hive), ApiService (http), DemoService
  providers/   AppState, ThemeProvider
  screens/     splash, main_shell, dashboard, history, control, alerts, settings
  widgets/     sensor_card, simple_chart
```
