# ESP8266 Light Timer

A simple ESP8266-based light timer project with a web interface and I2C LCD display.

## What it does

- Creates a Wi-Fi Access Point named `LightTimerESP`
- Serves a web page for:
  - turning a relay ON/OFF
  - starting a countdown timer in seconds
- Displays the current relay status and remaining time on a 16x2 I2C LCD
- Automatically turns the relay off when the timer expires

## Files

- `electric_timer.ino` — main Arduino sketch for the ESP8266
- `esp8266mod.txt` — hardware notes and wiring guidance for I2C LCD + relay

## Hardware

Required:

- NodeMCU/ESP8266 board
- 16x2 I2C LCD display
- 1-channel relay module
- Wires and power

## Wiring

### I2C LCD

- LCD GND → ESP8266 GND
- LCD VCC → ESP8266 VIN (5V from USB)
- LCD SDA → ESP8266 D2 (GPIO4)
- LCD SCL → ESP8266 D1 (GPIO5)

### Relay

- Relay VCC → ESP8266 3.3V or 5V (depending on module)
- Relay GND → ESP8266 GND
- Relay IN → ESP8266 D5 (GPIO14)

> If your relay module is active LOW, you may need to swap `HIGH`/`LOW` in the code for `digitalWrite(relayPin, ...)`.

## Software setup

1. Open `electric_timer.ino` in the Arduino IDE
2. Install required libraries:
   - `ESP8266WiFi`
   - `ESP8266WebServer`
   - `Wire`
   - `LiquidCrystal_I2C`
3. Select the correct board and port for your ESP8266
4. Upload the sketch

## Usage

1. Power the ESP8266
2. Connect to Wi-Fi network: `LightTimerESP`
3. Open a browser and go to the IP shown in the serial monitor (typically `192.168.4.1`)
4. Use the web page to:
   - turn the relay on/off
   - start a timed ON period in seconds

## Notes

- The sketch uses `D5` for the relay output and `D2`/`D1` for I2C LCD communication.
- The web interface refreshes its status every second using `/status`
- The LCD updates every 500ms with current status and remaining time

## Customize

- Change `ssid` and `password` in `electric_timer.ino` to secure your access point
- Adjust `relayPin` if you want to use a different GPIO
- Modify the HTML page in `handleRoot()` to change interface styling or controls
