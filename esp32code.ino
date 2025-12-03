#include <LiquidCrystal.h>

#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

// ===== WiFi Access Point settings =====
const char* ssid = "LightTimerESP";      // WiFi name
const char* password = "12345678";       // WiFi password (8+ chars)

// ===== Relay pin (D5 = GPIO14) =====
const int relayPin = D5;

// ===== I2C LCD (address 0x27, 16x2) =====
LiquidCrystal_I2C lcd(0x27, 16, 2);

// ===== Web server on port 80 =====
ESP8266WebServer server(80);

// ===== Timer state =====
bool relayOn = false;
unsigned long timerEndMillis = 0;  // 0 = no timer active

// ===== LCD refresh timing =====
unsigned long lastLcdUpdate = 0;
const unsigned long LCD_UPDATE_INTERVAL = 500; // ms

// ---------- Helper: get remaining seconds ----------
long getRemainingSeconds() {
  long remaining = 0;
  if (relayOn && timerEndMillis > 0) {
    long diff = (long)timerEndMillis - (long)millis();
    if (diff > 0) {
      remaining = diff / 1000;
    } else {
      remaining = 0;
    }
  }
  return remaining;
}

// ---------- HTML PAGE WITH JS COUNTDOWN ----------
void handleRoot() {
  String html = R"=====(
<!DOCTYPE html>
<html>
<head>
  <meta name='viewport' content='width=device-width, initial-scale=1'>
  <title>ESP Light Timer</title>
  <style>
    body { font-family: Arial, sans-serif; text-align: center; padding: 20px; }
    button { padding: 10px 20px; margin: 5px; font-size: 16px; }
    input { padding: 5px; font-size: 16px; width: 80px; text-align: center; }
    .status { font-size: 18px; margin: 10px 0; }
  </style>
</head>
<body>
  <h2>ESP8266 Light Timer</h2>

  <div class="status">
    Light status: <b><span id="lightStatus">...</span></b>
  </div>

  <div class="status">
    Remaining time: <b><span id="remaining">0</span> sec</b>
  </div>

  <p>
    <a href="/on"><button>Turn ON</button></a>
    <a href="/off"><button>Turn OFF</button></a>
  </p>

  <h3>Turn ON with Timer</h3>
  <form action="/timer" method="GET">
    Time (seconds): 
    <input type="number" name="sec" min="1" max="3600" value="30">
    <input type="submit" value="Start Timer">
  </form>

  <script>
    function updateStatus() {
      fetch('/status')
        .then(response => response.json())
        .then(data => {
          document.getElementById('lightStatus').textContent = data.relayOn ? 'ON' : 'OFF';
          document.getElementById('remaining').textContent = data.remaining;
        })
        .catch(err => {
          console.log('Error fetching status:', err);
        });
    }

    // Update every 1 second
    setInterval(updateStatus, 1000);
    // Also update immediately on page load
    updateStatus();
  </script>
</body>
</html>
)=====";

  server.send(200, "text/html", html);
}

// ---------- RELAY CONTROL HANDLERS ----------
void handleOn() {
  relayOn = true;
  timerEndMillis = 0; // cancel timer
  digitalWrite(relayPin, HIGH);  // if your relay is active LOW, swap HIGH/LOW here

  server.sendHeader("Location", "/");
  server.send(303); // redirect
}

void handleOff() {
  relayOn = false;
  timerEndMillis = 0;
  digitalWrite(relayPin, LOW);

  server.sendHeader("Location", "/");
  server.send(303);
}

void handleTimer() {
  if (server.hasArg("sec")) {
    int sec = server.arg("sec").toInt();
    if (sec > 0) {
      relayOn = true;
      digitalWrite(relayPin, HIGH);  // turn ON
      timerEndMillis = millis() + (unsigned long)sec * 1000UL;
    }
  }

  server.sendHeader("Location", "/");
  server.send(303);
}

// ---------- STATUS ENDPOINT FOR JS ----------
void handleStatus() {
  long remaining = getRemainingSeconds();

  String json = "{";
  json += "\"relayOn\":";
  json += (relayOn ? "true" : "false");
  json += ",\"remaining\":";
  json += remaining;
  json += "}";

  server.send(200, "application/json", json);
}

// ---------- LCD UPDATE ----------
void updateLCD() {
  long remaining = getRemainingSeconds();

  lcd.setCursor(0, 0);
  lcd.print("Light:");
  lcd.print(relayOn ? "ON " : "OFF");
  lcd.print("   ");  // clear extra chars

  lcd.setCursor(0, 1);
  lcd.print("Rem:");
  lcd.print(remaining);
  lcd.print("s   "); // clear extra chars
}

// ---------- SETUP & LOOP ----------
void setup() {
  pinMode(relayPin, OUTPUT);
  digitalWrite(relayPin, LOW); // relay OFF at start

  Serial.begin(115200);
  delay(1000);
  Serial.println();
  Serial.println("Starting ESP8266 Light Timer with I2C LCD...");

  // Init I2C LCD
  Wire.begin(D2, D1);  // SDA=D2, SCL=D1
  lcd.init();
  lcd.backlight();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("ESP Light Timer");
  lcd.setCursor(0, 1);
  lcd.print("Starting...");
  delay(1500);

  // Start WiFi Access Point
  WiFi.mode(WIFI_AP);
  WiFi.softAP(ssid, password);

  IPAddress myIP = WiFi.softAPIP();
  Serial.print("AP IP address: ");
  Serial.println(myIP);

  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("AP:LightTimer");
  lcd.setCursor(0, 1);
  lcd.print("IP:");
  lcd.print(myIP.toString());

  // Routes
  server.on("/", handleRoot);
  server.on("/on", handleOn);
  server.on("/off", handleOff);
  server.on("/timer", handleTimer);
  server.on("/status", handleStatus);

  server.begin();
  Serial.println("HTTP server started");
}

void loop() {
  server.handleClient();

  // Handle timer auto-OFF
  if (relayOn && timerEndMillis > 0) {
    if (millis() >= timerEndMillis) {
      relayOn = false;
      timerEndMillis = 0;
      digitalWrite(relayPin, LOW);
      Serial.println("Timer finished, relay OFF");
    }
  }

  // Update LCD every LCD_UPDATE_INTERVAL ms
  if (millis() - lastLcdUpdate >= LCD_UPDATE_INTERVAL) {
    lastLcdUpdate = millis();
    updateLCD();
  }
}
