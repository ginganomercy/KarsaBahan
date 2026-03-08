import 'package:shared_preferences/shared_preferences.dart';
import 'database.dart';
import 'package:drift/drift.dart' show Value;

const String _kSeededKey = 'catalog_seeded_v4'; // bump version → re-seeds

Future<void> seedIfNeeded() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_kSeededKey) == true) return;

  final db = AppDatabase.instance;

  for (final item in _allItems) {
    await db.into(db.masterItems).insertOnConflictUpdate(
          MasterItemsCompanion.insert(
            domain: item[0],
            canonicalName: item[1],
            unit: item[2],
            aliasesJson: Value(item.length > 3 ? item[3] : '[]'),
          ),
        );
  }

  await prefs.setBool(_kSeededKey, true);
}

/// [domain, canonicalName, unit, aliasesJson?]
const _allItems = [
  // ═══════════════════════════════════════════════
  // ELEKTRONIKA — ~130 item
  // ═══════════════════════════════════════════════

  // Microcontrollers & SBCs
  ['Elektronika', 'ESP32 DevKit V1', 'pcs', '["ESP32","ESP-32","ESP32 Dev"]'],
  ['Elektronika', 'ESP8266 NodeMCU V3', 'pcs', '["NodeMCU","ESP8266","NodeMCU v3"]'],
  ['Elektronika', 'ESP8266 Wemos D1 Mini', 'pcs', '["D1 Mini","Wemos D1","WeMos D1 mini"]'],
  ['Elektronika', 'ESP32-CAM', 'pcs', '["ESP32 CAM","ESP32CAM"]'],
  ['Elektronika', 'Arduino Uno R3', 'pcs', '["Arduino Uno","Uno R3","Arduino R3"]'],
  ['Elektronika', 'Arduino Nano', 'pcs', '["Nano","arduino nano"]'],
  ['Elektronika', 'Arduino Mega 2560', 'pcs', '["Mega2560","Arduino Mega","Mega 2560"]'],
  ['Elektronika', 'Arduino Pro Mini 5V', 'pcs', '["Pro Mini 5V","Arduino Pro Mini"]'],
  ['Elektronika', 'Arduino Pro Mini 3.3V', 'pcs', '["Pro Mini 3.3V"]'],
  ['Elektronika', 'Raspberry Pi 4 Model B', 'pcs', '["RPi4","Raspberry Pi 4","Rpi 4"]'],
  ['Elektronika', 'Raspberry Pi 3 Model B+', 'pcs', '["RPi3","Raspberry Pi 3"]'],
  ['Elektronika', 'Raspberry Pi Zero 2W', 'pcs', '["Pi Zero 2W","RPi Zero 2"]'],
  ['Elektronika', 'Raspberry Pi Zero W', 'pcs', '["Pi Zero W","RPi Zero W"]'],
  ['Elektronika', 'Orange Pi Zero 2', 'pcs', '["OrangePi Zero2","Orange Pi Zero2"]'],
  ['Elektronika', 'Orange Pi Zero', 'pcs', '["OrangePi Zero","Orange Pi Zero LTS"]'],
  ['Elektronika', 'Orange Pi One', 'pcs', '["OrangePi One"]'],
  ['Elektronika', 'Orange Pi PC', 'pcs', '["OrangePi PC","Orange Pi PC2"]'],
  ['Elektronika', 'Blue Pill STM32F103C8T6', 'pcs', '["Blue Pill","STM32 Blue Pill","BluePill"]'],
  ['Elektronika', 'Black Pill STM32F411', 'pcs', '["Black Pill","BlackPill","STM32F411"]'],
  ['Elektronika', 'STM32F4 Discovery', 'pcs', '["F4 Discovery","STM32F4"]'],
  ['Elektronika', 'Raspberry Pi Pico', 'pcs', '["Pi Pico","Pico","RP2040"]'],
  ['Elektronika', 'Raspberry Pi Pico W', 'pcs', '["Pico W","Pico Wireless"]'],
  ['Elektronika', 'Teensy 4.0', 'pcs', '["Teensy4","Teensy 4"]'],
  ['Elektronika', 'Teensy 4.1', 'pcs', '["Teensy4.1"]'],
  ['Elektronika', 'TTGO T-Display ESP32', 'pcs', '["TTGO TDisplay","T-Display"]'],
  ['Elektronika', 'TTGO T-Call SIM800', 'pcs', '["TTGO TCall","T-Call"]'],
  ['Elektronika', 'M5Stack Core', 'pcs', '["M5Stack","M5 Core"]'],
  ['Elektronika', 'ATmega328P DIP', 'pcs', '["ATmega328","ATmega 328P"]'],
  ['Elektronika', 'ATtiny85', 'pcs', '["ATtiny 85","Digispark ATtiny"]'],

  // Sensors — Environment
  ['Elektronika', 'DHT22 Sensor Suhu Kelembaban', 'pcs', '["DHT22","AM2302","DHT 22"]'],
  ['Elektronika', 'DHT11 Sensor Suhu Kelembaban', 'pcs', '["DHT11","DHT 11"]'],
  ['Elektronika', 'BMP280 Pressure Sensor', 'pcs', '["BMP280","BMP 280"]'],
  ['Elektronika', 'BME280 Temp Humidity Pressure', 'pcs', '["BME280","BME 280","BME 280 I2C"]'],
  ['Elektronika', 'DS18B20 Waterproof Temp Sensor', 'pcs', '["DS18B20","DS 18B20","waterproof temp sensor"]'],
  ['Elektronika', 'LM35 Temperature Sensor', 'pcs', '["LM35","LM 35"]'],
  ['Elektronika', 'MQ-2 Gas Sensor', 'pcs', '["MQ2","MQ 2","gas sensor LPG"]'],
  ['Elektronika', 'MQ-135 Air Quality Sensor', 'pcs', '["MQ135","MQ 135","air quality sensor"]'],
  ['Elektronika', 'MQ-7 Carbon Monoxide Sensor', 'pcs', '["MQ7","MQ 7","CO sensor"]'],
  ['Elektronika', 'Soil Moisture Sensor', 'pcs', '["soil moisture","sensor kelembaban tanah","soil sensor"]'],
  ['Elektronika', 'Raindrop Sensor', 'pcs', '["rain sensor","sensor hujan"]'],

  // Sensors — Motion & Distance
  ['Elektronika', 'HC-SR04 Ultrasonic Sensor', 'pcs', '["HC SR04","ultrasonic","sensor ultrasonik","HCSR04"]'],
  ['Elektronika', 'PIR Motion Sensor HC-SR501', 'pcs', '["PIR","HC-SR501","sensor gerak PIR"]'],
  ['Elektronika', 'MPU6050 Accelerometer Gyroscope', 'pcs', '["MPU6050","MPU 6050","IMU sensor","gyroscope sensor"]'],
  ['Elektronika', 'MPU9250 9-Axis IMU', 'pcs', '["MPU9250","MPU 9250","9DOF IMU"]'],
  ['Elektronika', 'ADXL345 Accelerometer', 'pcs', '["ADXL345","accelerometer I2C"]'],
  ['Elektronika', 'VL53L0X ToF Distance Sensor', 'pcs', '["VL53L0X","ToF sensor","laser distance sensor"]'],
  ['Elektronika', 'IR Infrared Sensor', 'pcs', '["IR sensor","infrared sensor","sensor inframerah"]'],
  ['Elektronika', 'Flame Sensor', 'pcs', '["flame sensor","fire sensor","sensor api"]'],
  ['Elektronika', 'Rotary Encoder', 'pcs', '["rotary encoder","encoder"]'],
  ['Elektronika', 'Hall Effect Sensor', 'pcs', '["hall effect","hall sensor"]'],

  // Sensors — Other
  ['Elektronika', 'Load Cell 5kg', 'pcs', '["load cell 5kg","sensor berat 5kg"]'],
  ['Elektronika', 'HX711 Load Cell Amplifier', 'pcs', '["HX711","load cell amplifier"]'],
  ['Elektronika', 'ACS712 Current Sensor 5A', 'pcs', '["ACS712 5A","current sensor"]'],
  ['Elektronika', 'ACS712 Current Sensor 30A', 'pcs', '["ACS712 30A","current sensor 30A"]'],
  ['Elektronika', 'ZMPT101B AC Voltage Sensor', 'pcs', '["ZMPT101B","AC voltage sensor"]'],
  ['Elektronika', 'TCS3200 Color Sensor', 'pcs', '["TCS3200","color sensor"]'],
  ['Elektronika', 'MAX30100 Pulse Oximeter', 'pcs', '["MAX30100","pulse oximeter","heart rate sensor"]'],

  // Communication
  ['Elektronika', 'HC-05 Bluetooth Module', 'pcs', '["HC05","HC-05","bluetooth module"]'],
  ['Elektronika', 'HC-06 Bluetooth Module', 'pcs', '["HC06","HC-06"]'],
  ['Elektronika', 'NRF24L01 RF Module', 'pcs', '["NRF24L01","nRF 24L01","RF 2.4GHz"]'],
  ['Elektronika', 'NRF24L01+ PA LNA', 'pcs', '["NRF24L01 PA","nRF24 PA LNA"]'],
  ['Elektronika', 'LoRa SX1276 Module', 'pcs', '["SX1276","LoRa module","lora 915MHz"]'],
  ['Elektronika', 'SIM800L GSM Module', 'pcs', '["SIM800L","SIM 800L","GSM module"]'],
  ['Elektronika', 'SIM800C GSM Module', 'pcs', '["SIM800C","SIM 800C"]'],
  ['Elektronika', 'SIM7600 4G LTE Module', 'pcs', '["SIM7600","4G LTE module"]'],
  ['Elektronika', 'GPS NEO-6M Module', 'pcs', '["NEO-6M","GPS module","u-blox GPS"]'],
  ['Elektronika', 'GPS NEO-M8N Module', 'pcs', '["NEO-M8N","GPS M8N"]'],
  ['Elektronika', 'RS485 Module MAX485', 'pcs', '["MAX485","RS485 module"]'],

  // Displays
  ['Elektronika', 'OLED Display 0.96 inch I2C', 'pcs', '["OLED 0.96","OLED I2C","SSD1306"]'],
  ['Elektronika', 'OLED Display 1.3 inch I2C', 'pcs', '["OLED 1.3","SH1106"]'],
  ['Elektronika', 'LCD 16x2 I2C', 'pcs', '["LCD 16x2","LCD I2C","LCD 1602"]'],
  ['Elektronika', 'LCD 20x4 I2C', 'pcs', '["LCD 20x4","LCD 2004"]'],
  ['Elektronika', 'TFT LCD 2.4 inch ILI9341', 'pcs', '["TFT 2.4","ILI9341","LCD TFT 240x320"]'],
  ['Elektronika', 'TFT LCD 1.8 inch ST7735', 'pcs', '["TFT 1.8","ST7735"]'],
  ['Elektronika', 'E-Paper Display 2.9 inch', 'pcs', '["e-ink 2.9","e-paper display","eink display"]'],
  ['Elektronika', '7-Segment Display Common Anode', 'pcs', '["7segment","7 segment display"]'],
  ['Elektronika', 'WS2812B RGB LED Strip/m', 'm', '["NeoPixel","WS2812B strip","RGB LED strip","addressable LED"]'],
  ['Elektronika', 'WS2812B LED Strip 1m', 'pcs', '["WS2812B 1m","NeoPixel 1m"]'],
  ['Elektronika', 'LED 5mm Merah', 'pcs', '["LED merah","red LED","LED 5mm red"]'],
  ['Elektronika', 'LED 5mm Hijau', 'pcs', '["LED hijau","green LED"]'],
  ['Elektronika', 'LED 5mm Biru', 'pcs', '["LED biru","blue LED"]'],

  // Power & Modules
  ['Elektronika', 'DC-DC Buck Converter LM2596', 'pcs', '["LM2596","buck converter","step down converter"]'],
  ['Elektronika', 'DC-DC Boost Converter MT3608', 'pcs', '["MT3608","boost converter","step up converter"]'],
  ['Elektronika', 'TP4056 LiPo Charger Module', 'pcs', '["TP4056","lipo charger","battery charger module"]'],
  ['Elektronika', 'LM7805 Voltage Regulator', 'pcs', '["7805","LM 7805","voltage regulator 5V"]'],
  ['Elektronika', 'LM317 Adjustable Regulator', 'pcs', '["LM317","adjustable voltage regulator"]'],
  ['Elektronika', 'AMS1117 3.3V Regulator', 'pcs', '["AMS1117","AMS 1117 3.3V","LDO 3.3V"]'],
  ['Elektronika', 'Power Supply 5V 3A Adapter', 'pcs', '["adaptor 5V 3A","power supply 5V","adaptor charger"]'],
  ['Elektronika', 'Baterai Li-Po 3.7V 1000mAh', 'pcs', '["lipo 1000mah","baterai lipo 3.7V","li-po 3.7V"]'],
  ['Elektronika', 'Baterai Li-Po 3.7V 2000mAh', 'pcs', '["lipo 2000mah","baterai lipo 2000"]'],
  ['Elektronika', 'Baterai 18650 3.7V', 'pcs', '["18650","baterai 18650","li-ion 18650"]'],
  ['Elektronika', 'Relay Module 1 Channel 5V', 'pcs', '["relay 5V","relay module 1ch","relay 1 channel"]'],
  ['Elektronika', 'Relay Module 4 Channel 5V', 'pcs', '["relay 4ch","relay 4 channel"]'],
  ['Elektronika', 'Optocoupler PC817', 'pcs', '["PC817","optocoupler","opto isolator"]'],
  ['Elektronika', 'Optocoupler 4N35', 'pcs', '["4N35","opto 4N35"]'],

  // Passive Components
  ['Elektronika', 'Resistor 10K Ohm', 'pcs', '["resistor 10k","10 kohm","10K"]'],
  ['Elektronika', 'Resistor 4.7K Ohm', 'pcs', '["resistor 4.7k","4700 ohm","4.7K"]'],
  ['Elektronika', 'Resistor 1K Ohm', 'pcs', '["resistor 1K","1000 ohm","1K resistor"]'],
  ['Elektronika', 'Resistor 220 Ohm', 'pcs', '["resistor 220","220 ohm","220R"]'],
  ['Elektronika', 'Resistor 100 Ohm', 'pcs', '["resistor 100","100 ohm"]'],
  ['Elektronika', 'Kapasitor Elektrolit 1000uF 16V', 'pcs', '["elco 1000uF","kapasitor 1000uF","1000uF 16V"]'],
  ['Elektronika', 'Kapasitor Elektrolit 100uF 16V', 'pcs', '["elco 100uF","100uF 16V"]'],
  ['Elektronika', 'Kapasitor Keramik 100nF', 'pcs', '["kapasitor 100n","keramik 0.1uF","100nF"]'],
  ['Elektronika', 'Dioda 1N4007', 'pcs', '["1N4007","dioda 1N4007","diode 1A"]'],
  ['Elektronika', 'Dioda 1N4148', 'pcs', '["1N4148","signal diode"]'],
  ['Elektronika', 'Zener Diode 5.1V', 'pcs', '["zener 5.1V","5.1V zener"]'],
  ['Elektronika', 'Transistor NPN BC547', 'pcs', '["BC547","transistor NPN","NPN transistor"]'],
  ['Elektronika', 'Transistor NPN 2N2222', 'pcs', '["2N2222","NPN 2N2222"]'],
  ['Elektronika', 'MOSFET IRFZ44N', 'pcs', '["IRFZ44N","MOSFET N-channel","N MOSFET"]'],
  ['Elektronika', 'MOSFET IRF540N', 'pcs', '["IRF540N","IRF 540N"]'],

  // ICs
  ['Elektronika', 'LM358 Op-Amp', 'pcs', '["LM358","op-amp","opamp"]'],
  ['Elektronika', 'NE555 Timer IC', 'pcs', '["NE555","555 timer","IC timer"]'],
  ['Elektronika', '74HC595 Shift Register', 'pcs', '["74HC595","shift register","595"]'],
  ['Elektronika', 'PCF8574 I2C Expander', 'pcs', '["PCF8574","I2C expander","IO expander"]'],
  ['Elektronika', 'MCP4725 DAC I2C', 'pcs', '["MCP4725","DAC module","12-bit DAC"]'],
  ['Elektronika', 'RFID RC522 Module', 'pcs', '["RC522","RFID reader","RFID module"]'],
  ['Elektronika', 'Fingerprint Sensor R307', 'pcs', '["fingerprint sensor","R307","sidik jari"]'],
  ['Elektronika', 'Crystal 16MHz', 'pcs', '["crystal 16MHz","osilator 16MHz","quartz crystal"]'],
  ['Elektronika', 'Buzzer 5V Aktif', 'pcs', '["buzzer aktif","active buzzer","buzzer 5V"]'],
  ['Elektronika', 'Buzzer Pasif 5V', 'pcs', '["buzzer pasif","passive buzzer"]'],
  ['Elektronika', 'Mikrofon Kondenser', 'pcs', '["microphone","kondenser mic","electret microphone"]'],
  ['Elektronika', 'Speaker 0.5W 8 Ohm', 'pcs', '["speaker 8ohm","speaker 0.5W","speaker mini"]'],
  ['Elektronika', 'Motor Driver L298N', 'pcs', '["L298N","motor driver","H-bridge"]'],
  ['Elektronika', 'Motor Driver L293D', 'pcs', '["L293D","L293","motor driver IC"]'],
  ['Elektronika', 'Servo MG996R', 'pcs', '["MG996R","servo motor","servo 180"]'],
  ['Elektronika', 'Servo SG90', 'pcs', '["SG90","micro servo","servo SG90"]'],
  ['Elektronika', 'Motor DC 3-6V', 'pcs', '["motor DC","DC motor","motor 5V"]'],
  ['Elektronika', 'Motor Stepper NEMA17', 'pcs', '["NEMA17","stepper motor","NEMA 17"]'],
  ['Elektronika', 'Driver Stepper A4988', 'pcs', '["A4988","stepper driver","Pololu A4988"]'],
  ['Elektronika', 'Driver Stepper DRV8825', 'pcs', '["DRV8825","stepper driver 2A"]'],

  // PCB & Tools
  ['Elektronika', 'Breadboard 830 Pin', 'pcs', '["breadboard","protoboard 830"]'],
  ['Elektronika', 'PCB Lubang 5x7cm', 'pcs', '["PCB bolong","veroboard","stripboard"]'],
  ['Elektronika', 'Kabel Jumper Male-Male 20cm', 'pcs', '["jumper MM","kabel dupont MM","male to male jumper"]'],
  ['Elektronika', 'Kabel Jumper Female-Female 20cm', 'pcs', '["jumper FF","kabel dupont FF"]'],
  ['Elektronika', 'Kabel Jumper Male-Female 20cm', 'pcs', '["jumper MF","kabel dupont MF"]'],
  ['Elektronika', 'Header Pin Male 40 Pin', 'pcs', '["header male","pin header","40pin header"]'],
  ['Elektronika', 'Header Pin Female 40 Pin', 'pcs', '["header female","female header"]'],
  ['Elektronika', 'Solder Timah 60/40 0.8mm', 'gram', '["solder wire 60/40","timah solder","solder tin"]'],
  ['Elektronika', 'Flux Solder Pasta', 'pcs', '["flux pasta","solder flux","rosin flux"]'],

  // ═══════════════════════════════════════════════
  // MEKANIK — ~90 item
  // ═══════════════════════════════════════════════

  // Fasteners
  ['Mekanik', 'Baut M3 x 10mm', 'pcs', '["baut M3 10","M3x10","screw M3"]'],
  ['Mekanik', 'Baut M3 x 16mm', 'pcs', '["baut M3 16","M3x16"]'],
  ['Mekanik', 'Baut M3 x 20mm', 'pcs', '["baut M3 20","M3x20"]'],
  ['Mekanik', 'Baut M3 x 30mm', 'pcs', '["baut M3 30","M3x30"]'],
  ['Mekanik', 'Baut M4 x 10mm', 'pcs', '["baut M4 10","M4x10"]'],
  ['Mekanik', 'Baut M4 x 20mm', 'pcs', '["baut M4 20","M4x20","M4 screw"]'],
  ['Mekanik', 'Baut M5 x 10mm', 'pcs', '["baut M5 10","M5x10"]'],
  ['Mekanik', 'Baut M5 x 20mm', 'pcs', '["baut M5 20","M5x20"]'],
  ['Mekanik', 'Baut M6 x 20mm', 'pcs', '["baut M6 20","M6x20"]'],
  ['Mekanik', 'Baut M6 x 40mm', 'pcs', '["baut M6 40","M6x40"]'],
  ['Mekanik', 'Mur M3', 'pcs', '["nut M3","mur M3","M3 nut"]'],
  ['Mekanik', 'Mur M4', 'pcs', '["nut M4","mur M4"]'],
  ['Mekanik', 'Mur M5', 'pcs', '["nut M5","mur M5"]'],
  ['Mekanik', 'Mur M6', 'pcs', '["nut M6","mur M6"]'],
  ['Mekanik', 'Mur Nylock M3', 'pcs', '["nylock M3","nyloc M3","lock nut M3"]'],
  ['Mekanik', 'Mur Nylock M4', 'pcs', '["nylock M4","nyloc M4"]'],
  ['Mekanik', 'Washer M3', 'pcs', '["ring M3","washer M3","cincin M3"]'],
  ['Mekanik', 'Washer M4', 'pcs', '["ring M4","washer M4"]'],
  ['Mekanik', 'Baut Self-Tapping 2.9 x 10mm', 'pcs', '["self tapping 2.9","sekrup self tapping"]'],
  ['Mekanik', 'Baut Self-Tapping 3.5 x 12mm', 'pcs', '["self tapping 3.5x12"]'],
  ['Mekanik', 'Mur T-nut M3 2020', 'pcs', '["T-nut M3","T nut 2020","t-slot nut M3"]'],
  ['Mekanik', 'Mur T-nut M4 2020', 'pcs', '["T-nut M4","T nut 4040"]'],
  ['Mekanik', 'Baut Allen M3 x 8mm', 'pcs', '["baut hex M3","allen M3x8","socket head M3"]'],
  ['Mekanik', 'Baut Allen M4 x 10mm', 'pcs', '["baut hex M4","allen M4x10"]'],

  // Structural
  ['Mekanik', 'Aluminium Extrusion 2020 400mm', 'pcs', '["extrusion 2020","profil aluminium 2020","alu profile 2020"]'],
  ['Mekanik', 'Aluminium Extrusion 2040 500mm', 'pcs', '["extrusion 2040","profil aluminium 2040"]'],
  ['Mekanik', 'Aluminium Extrusion 3030', 'pcs', '["extrusion 3030","profil aluminium 3030"]'],
  ['Mekanik', 'Corner Bracket 2020', 'pcs', '["corner bracket","L bracket 2020","sudut profil"]'],
  ['Mekanik', 'End Cap 2020', 'pcs', '["end cap","tutup profil 2020"]'],
  ['Mekanik', 'Acrylic 3mm Clear 300x300mm', 'pcs', '["acrylic 3mm","mika 3mm bening","acrilyc clear"]'],
  ['Mekanik', 'Acrylic 5mm Black 300x300mm', 'pcs', '["acrylic 5mm hitam","mika hitam"]'],
  ['Mekanik', 'Plat Aluminium 2mm 200x200mm', 'pcs', '["plat aluminium","aluminium plate","alu plate 2mm"]'],
  ['Mekanik', 'Plat Besi 3mm 200x200mm', 'pcs', '["plat besi","steel plate 3mm","iron plate"]'],

  // 3D Printing
  ['Mekanik', 'PLA Filament 1kg Putih', 'pcs', '["PLA white","filamen PLA","PLA filament 1kg"]'],
  ['Mekanik', 'PLA Filament 1kg Hitam', 'pcs', '["PLA black","PLA hitam"]'],
  ['Mekanik', 'PETG Filament 1kg', 'pcs', '["PETG","filamen PETG","PETG 1kg"]'],
  ['Mekanik', 'ABS Filament 1kg', 'pcs', '["ABS filament","filamen ABS"]'],
  ['Mekanik', 'TPU Flexible Filament 500g', 'pcs', '["TPU","flexible filament","filamen TPU"]'],

  // Bearings & Motion
  ['Mekanik', 'Bearing 608ZZ', 'pcs', '["bearing 608","608 ZZ","skate bearing"]'],
  ['Mekanik', 'Bearing 625ZZ', 'pcs', '["bearing 625","625 ZZ"]'],
  ['Mekanik', 'Bearing Linear LM8UU', 'pcs', '["LM8UU","linear bearing 8mm","linear bushing 8mm"]'],
  ['Mekanik', 'Smooth Rod 8mm 300mm', 'pcs', '["rod 8mm","smooth rod 8","batang besi 8mm"]'],
  ['Mekanik', 'Lead Screw T8 300mm', 'pcs', '["lead screw T8","ulir T8","acme screw 8mm"]'],
  ['Mekanik', 'Lead Screw Nut T8', 'pcs', '["nut T8","mur lead screw","T8 nut"]'],
  ['Mekanik', 'GT2 Belt 2mm Pitch /m', 'm', '["GT2 belt","timing belt GT2","sabuk GT2"]'],
  ['Mekanik', 'GT2 Pulley 20 Teeth 5mm', 'pcs', '["pulley GT2 20T","GT2 pulley","timing pulley"]'],
  ['Mekanik', 'GT2 Belt Tensioner', 'pcs', '["belt tensioner","idler pulley","tensioner GT2"]'],
  ['Mekanik', 'Shaft Coupler 5mm to 5mm', 'pcs', '["coupling 5mm","kopling poros","flexible coupling"]'],
  ['Mekanik', 'Linear Rails MGN12 300mm', 'pcs', '["MGN12","linear rail","linear slider MGN12"]'],
  ['Mekanik', 'Carriage MGN12H', 'pcs', '["MGN12H carriage","slider MGN12"]'],

  // Actuators
  ['Mekanik', 'Motor DC Gearbox 6V', 'pcs', '["motor gearbox","gear motor DC","motor DC reduktor"]'],
  ['Mekanik', 'Linear Actuator 12V 100mm', 'pcs', '["linear actuator","aktuator linear","electric linear"]'],
  ['Mekanik', 'Solenoid Valve 12V 1/2 inch', 'pcs', '["solenoid valve","katup solenoid","valve solenoid 12V"]'],
  ['Mekanik', 'Solenoid Valve 24V', 'pcs', '["solenoid 24V","valve 24V"]'],
  ['Mekanik', 'Air Pump 5V Mini', 'pcs', '["mini air pump","pompa udara mini","mini pump 5V"]'],
  ['Mekanik', 'Water Pump 12V Submersible', 'pcs', '["water pump","pompa air submersible","pompa mini 12V"]'],
  ['Mekanik', 'Pneumatic Cylinder 30mm', 'pcs', '["silinder pneumatik","pneumatic actuator","air cylinder"]'],
  ['Mekanik', 'NEMA17 Stepper Motor 0.9 deg', 'pcs', '["stepper 0.9","NEMA17 0.9deg"]'],
  ['Mekanik', 'Pegas Tekan Spring 10mm', 'pcs', '["spring","pegas tekan","compression spring"]'],
  ['Mekanik', 'Rubber Damper M4', 'pcs', '["anti vibration rubber","rubber damper","isolator getar"]'],

  // Housing & Enclosure
  ['Mekanik', 'Project Box ABS 100x68mm', 'pcs', '["enclosure","project box","plastik box","boks plastik"]'],
  ['Mekanik', 'DIN Rail 35mm 1m', 'pcs', '["DIN rail","rel DIN 35mm"]'],
  ['Mekanik', 'DIN Rail Mount Clip', 'pcs', '["DIN clip","klip DIN","DIN rail clip"]'],
  ['Mekanik', 'Heatsink TO-220', 'pcs', '["heatsink TO220","pendingin TO-220","aluminium heatsink"]'],
  ['Mekanik', 'Thermal Paste', 'pcs', '["thermal paste","pasta panas","thermal compound"]'],
  ['Mekanik', 'Cable Gland PG9', 'pcs', '["cable gland","klem kabel","PG9 gland"]'],
  ['Mekanik', 'Standoff M3 10mm Brass', 'pcs', '["standoff M3","spacer M3","hex standoff brass"]'],
  ['Mekanik', 'Standoff M3 20mm Nylon', 'pcs', '["standoff nylon","PCB spacer nylon"]'],
  ['Mekanik', 'Zip Tie 100mm', 'pcs', '["cable tie","zip tie","pengikat kabel","tie wrap"]'],
  ['Mekanik', 'Heat Shrink 3mm', 'm', '["heat shrink","selongsong panas","heat tube"]'],
  ['Mekanik', 'Kabel AWG22 Merah /m', 'm', '["kabel merah AWG22","hookup wire red","kabel tembaga merah"]'],
  ['Mekanik', 'Kabel AWG22 Hitam /m', 'm', '["kabel hitam AWG22","hookup wire black"]'],
  ['Mekanik', 'Silicone Wire AWG20 /m', 'm', '["silicone cable","kabel fleksibel","flexible wire"]'],

  // ═══════════════════════════════════════════════
  // KIMIA — ~55 item
  // ═══════════════════════════════════════════════

  // Acids & Bases
  ['Kimia', 'Asam Klorida HCl 37%', 'liter', '["HCl","hydrochloric acid","asam klorida","asam HCl"]'],
  ['Kimia', 'Asam Sulfat H2SO4 98%', 'liter', '["H2SO4","sulfuric acid","asam sulfat"]'],
  ['Kimia', 'Asam Nitrat HNO3 65%', 'liter', '["HNO3","nitric acid","asam nitrat"]'],
  ['Kimia', 'Asam Asetat CH3COOH', 'liter', '["acetic acid","asam asetat","cuka teknis"]'],
  ['Kimia', 'Natrium Hidroksida NaOH', 'kg', '["NaOH","caustic soda","soda kaustik"]'],
  ['Kimia', 'Kalium Hidroksida KOH', 'kg', '["KOH","potassium hydroxide"]'],
  ['Kimia', 'Amonia NH3 25%', 'liter', '["NH3","ammonia solution","ammonium hydroxide"]'],

  // Salts & Compounds
  ['Kimia', 'Natrium Klorida NaCl', 'kg', '["NaCl","garam dapur teknis","sodium chloride"]'],
  ['Kimia', 'Kalium Permanganat KMnO4', 'kg', '["KMnO4","permanganate","PK"]'],
  ['Kimia', 'Hidrogen Peroksida H2O2 30%', 'liter', '["H2O2","hydrogen peroxide","peroksida"]'],
  ['Kimia', 'Natrium Karbonat Na2CO3', 'kg', '["Na2CO3","soda abu","washing soda"]'],
  ['Kimia', 'Natrium Bikarbonat NaHCO3', 'kg', '["NaHCO3","baking soda","bikarbonat soda"]'],
  ['Kimia', 'Kalsium Klorida CaCl2', 'kg', '["CaCl2","calcium chloride","desikan"]'],
  ['Kimia', 'Ferri Klorida FeCl3', 'kg', '["FeCl3","ferric chloride","etching PCB","FeCl3 PCB"]'],
  ['Kimia', 'Natrium Sulfat Na2SO4', 'kg', '["Na2SO4","sodium sulfate"]'],
  ['Kimia', 'Tembaga Sulfat CuSO4', 'kg', '["CuSO4","copper sulfate","biru tembaga","vitriol biru"]'],
  ['Kimia', 'Aluminium Sulfat Al2(SO4)3', 'kg', '["aluminium sulfat","alum","tawas"]'],
  ['Kimia', 'Kalium Dikromat K2Cr2O7', 'kg', '["dikromat","K2Cr2O7","potassium dichromate"]'],

  // Organic Solvents
  ['Kimia', 'Etanol 96%', 'liter', '["ethanol 96","alkohol 96","alkohol teknis","spiritus"]'],
  ['Kimia', 'Isopropanol IPA 99%', 'liter', '["IPA","isopropyl alcohol","isopropanol","alkohol isopropil"]'],
  ['Kimia', 'Aseton Teknis', 'liter', '["acetone","aseton","nail polish remover technical"]'],
  ['Kimia', 'Toluena', 'liter', '["toluene","toluol"]'],
  ['Kimia', 'n-Heksana', 'liter', '["hexane","heksana","n-hexane"]'],
  ['Kimia', 'Kloroform CHCl3', 'liter', '["chloroform","CHCl3","triklorometana"]'],
  ['Kimia', 'Dikloro Metana DCM', 'liter', '["DCM","dichloromethane","metilen klorida"]'],
  ['Kimia', 'Metanol CH3OH', 'liter', '["methanol","wood alcohol","metanol teknis"]'],

  // Lab Chemicals
  ['Kimia', 'Natrium Tiosulfat Na2S2O3', 'kg', '["tiosulfat","Na2S2O3","sodium thiosulfate","anti klor"]'],
  ['Kimia', 'Agar-Agar Bakteriologis', 'gram', '["agar agar lab","bacteriological agar","media agar"]'],
  ['Kimia', 'Glukosa Anhidrat D-Glucose', 'kg', '["glukosa","glucose","dextrose"]'],
  ['Kimia', 'Sukrosa Teknis', 'kg', '["sucrose","sukrosa","gula teknis"]'],
  ['Kimia', 'Indikator PP Fenolftalein', 'liter', '["pH indicator PP","phenolphthalein","indikator asam basa"]'],
  ['Kimia', 'Indikator Metil Jingga', 'liter', '["methyl orange","MO indicator"]'],
  ['Kimia', 'Buffer pH 7 Standard', 'liter', '["pH buffer 7","larutan buffer pH 7"]'],
  ['Kimia', 'Buffer pH 4 Standard', 'liter', '["pH buffer 4","larutan buffer pH 4"]'],
  ['Kimia', 'Buffer pH 10 Standard', 'liter', '["pH buffer 10"]'],

  // Industrial & Adhesives
  ['Kimia', 'Epoxy Resin 250ml Kit', 'pcs', '["resin epoksi","epoxy resin","AB glue besar"]'],
  ['Kimia', 'Lem Epoxy 5 Menit 2-Part', 'pcs', '["lem epoxy","epoxy glue","A+B epoxy cepat"]'],
  ['Kimia', 'Super Glue Cyanoacrylate 3ml', 'pcs', '["super glue","lem super","cyanoacrylate","lem power"]'],
  ['Kimia', 'PVA Putih Kayu 500ml', 'liter', '["lem PVA","PVA glue","lem kayu putih"]'],
  ['Kimia', 'Silikon Sealant RTV', 'pcs', '["silicone sealant","RTV silicone","lem silikon"]'],
  ['Kimia', 'Loctite Threadlocker 243 Blue', 'pcs', '["loctite 243","threadlocker","lem baut"]'],
  ['Kimia', 'Cat Semprot Primer Grey', 'pcs', '["primer spray","cat dasar semprot","primer abu"]'],
  ['Kimia', 'Cat Semprot Besi Hitam Doff', 'pcs', '["cat hitam doff","matte black spray"]'],
  ['Kimia', 'Minyak Pelumas WD-40 360ml', 'pcs', '["WD40","WD-40","penetrating oil","pelumas serbaguna"]'],
  ['Kimia', 'Grease Lithium Putih 100g', 'pcs', '["white lithium grease","grease putih","pelumas gemuk"]'],
  ['Kimia', 'PCB Coating Lacquer Spray', 'pcs', '["conformal coating","PCB lacquer","pelindung PCB"]'],
  ['Kimia', 'Flux Pen No-Clean', 'pcs', '["flux pen","pen flux","no clean flux"]'],
  ['Kimia', 'Desoldering Wick Braid 2.5mm', 'pcs', '["solder wick","desoldering wick","suction flux"]'],
  ['Kimia', 'Nitrogen Gas Teknis N2', 'tabung', '["N2","nitrogen gas","gas nitrogen teknis"]'],

  // Lab Equipment Consumables
  ['Kimia', 'Sarung Tangan Nitril M', 'pcs', '["nitrile glove","sarung tangan lab","disposable glove M"]'],
  ['Kimia', 'Masker N95', 'pcs', '["N95 mask","respirator N95","masker debu N95"]'],
  ['Kimia', 'Pipet Plastik 5ml', 'pcs', '["plastic pipette","pipet disposable","dropper 5ml"]'],
  ['Kimia', 'Beaker Gelas Borosilikat 250ml', 'pcs', '["beaker 250ml","gelas kimia 250","borosilicate beaker"]'],
  ['Kimia', 'Erlenmeyer 250ml', 'pcs', '["erlenmeyer 250","flask 250ml"]'],
  ['Kimia', 'Labu Ukur 100ml', 'pcs', '["labu ukur","volumetric flask 100ml"]'],
  ['Kimia', 'Kertas Saring Whatman Grade 1', 'pcs', '["filter paper","kertas saring","Whatman 1"]'],
];
