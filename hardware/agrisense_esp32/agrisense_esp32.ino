#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <DHT.h>

// -------- PIN CONFIGURATION --------
#define SOIL1_PIN 34
#define SOIL2_PIN 35
#define DHT_PIN 4
#define RELAY_PIN 26

#define DHT_TYPE DHT22

// -------- LCD CONFIGURATION --------
LiquidCrystal_I2C lcd(0x27, 16, 2);
DHT dht(DHT_PIN, DHT_TYPE);

// -------- SOIL THRESHOLDS --------
// These are starting values.
// Calibrate using your actual soil readings.
const int DRY_THRESHOLD = 2600;
const int WET_THRESHOLD = 2100;

// -------- PUMP SAFETY --------
const unsigned long MAX_PUMP_TIME = 15000;
const unsigned long COOLDOWN_TIME = 30000;

// Keep disabled until sensor readings and relay
// operation have been verified.
#define ENABLE_PUMP_CONTROL 0

bool pumpOn = false;
unsigned long pumpStartTime = 0;
unsigned long lastPumpStop = 0;

// -------- SOIL READING --------
int readSoil(int pin) {
  long total = 0;

  for (int i = 0; i < 10; i++) {
    total += analogRead(pin);
    delay(5);
  }

  return total / 10;
}

// -------- PUMP FUNCTIONS --------
void pumpON() {
  digitalWrite(RELAY_PIN, LOW);
  pumpOn = true;
  pumpStartTime = millis();
  Serial.println("PUMP ON");
}

void pumpOFF() {
  digitalWrite(RELAY_PIN, HIGH);
  pumpOn = false;
  lastPumpStop = millis();
  Serial.println("PUMP OFF");
}

// -------- SETUP --------
void setup() {
  Serial.begin(115200);

  pinMode(RELAY_PIN, OUTPUT);
  digitalWrite(RELAY_PIN, HIGH);

  analogReadResolution(12);

  Wire.begin(21, 22);

  lcd.init();
  lcd.backlight();

  dht.begin();

  lcd.setCursor(0, 0);
  lcd.print("   AGRISENSE");
  lcd.setCursor(0, 1);
  lcd.print("Starting System");
  delay(2000);
  lcd.clear();

  Serial.println("===== AGRISENSE =====");
  Serial.println("System initialized");
}

// -------- MAIN LOOP --------
void loop() {
  // Read soil sensors
  int soil1 = readSoil(SOIL1_PIN);
  int soil2 = readSoil(SOIL2_PIN);

  // Read temperature and humidity
  float temperature = dht.readTemperature();
  float humidity = dht.readHumidity();

  // Print sensor readings
  Serial.println("--------------------");

  Serial.print("Soil Sensor 1: ");
  Serial.println(soil1);

  Serial.print("Soil Sensor 2: ");
  Serial.println(soil2);

  if (isnan(temperature) || isnan(humidity)) {
    Serial.println("DHT22 ERROR - Check wiring");
  } else {
    Serial.print("Temperature: ");
    Serial.print(temperature);
    Serial.println(" C");

    Serial.print("Humidity: ");
    Serial.print(humidity);
    Serial.println(" %");
  }

  // Automatic irrigation
  #if ENABLE_PUMP_CONTROL

  if (!pumpOn &&
      (millis() - lastPumpStop >= COOLDOWN_TIME) &&
      (soil1 > DRY_THRESHOLD || soil2 > DRY_THRESHOLD)) {
    pumpON();
  }

  if (pumpOn &&
      soil1 < WET_THRESHOLD &&
      soil2 < WET_THRESHOLD) {
    pumpOFF();
  }

  if (pumpOn &&
      millis() - pumpStartTime >= MAX_PUMP_TIME) {
    pumpOFF();
    Serial.println("Pump safety timeout");
  }

  #endif

  // -------- LCD DISPLAY --------

  lcd.setCursor(0, 0);
  lcd.print("S1:");
  lcd.print(soil1);
  lcd.print(" S2:");
  lcd.print(soil2);
  lcd.print(" ");

  lcd.setCursor(0, 1);

  if (isnan(temperature) || isnan(humidity)) {
    lcd.print("DHT22 Sensor Err");
  } else {
    lcd.print("T:");
    lcd.print(temperature, 1);
    lcd.print("C H:");
    lcd.print(humidity, 0);
    lcd.print("% ");
  }

  Serial.print("Pump status: ");
  Serial.println(pumpOn ? "ON" : "OFF");

  delay(1000);
}
