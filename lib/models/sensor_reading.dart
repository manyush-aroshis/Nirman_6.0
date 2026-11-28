import 'package:intl/intl.dart';

class SensorReading {
  final double soil1;
  final double soil2;
  final double temperature;
  final double humidity;
  final String waterLevel; // "OK" | "LOW"
  final String pump; // "ON" | "OFF"
  final String mode; // "auto" | "manual"
  final DateTime timestamp;

  SensorReading({
    required this.soil1,
    required this.soil2,
    required this.temperature,
    required this.humidity,
    required this.waterLevel,
    required this.pump,
    this.mode = 'auto',
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  bool get tankOk => waterLevel.toUpperCase() == 'OK';
  bool get pumpOn => pump.toUpperCase() == 'ON';
  double get avgSoil => (soil1 + soil2) / 2;

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      soil1: _toDouble(json['soil1']),
      soil2: _toDouble(json['soil2']),
      temperature: _toDouble(json['temperature']),
      humidity: _toDouble(json['humidity']),
      waterLevel: (json['water_level'] ?? json['waterLevel'] ?? 'OK').toString(),
      pump: (json['pump'] ?? 'OFF').toString(),
      mode: (json['mode'] ?? 'auto').toString(),
      timestamp: _parseTime(json['timestamp']),
    );
  }

  Map<String, dynamic> toJson() => {
        'soil1': soil1,
        'soil2': soil2,
        'temperature': temperature,
        'humidity': humidity,
        'water_level': waterLevel,
        'pump': pump,
        'mode': mode,
        'timestamp': timestamp.toIso8601String(),
      };

  static double _toDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static DateTime _parseTime(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    try {
      return DateTime.parse(v.toString());
    } catch (_) {
      return DateTime.now();
    }
  }

  String get timeLabel => DateFormat('HH:mm:ss').format(timestamp);
  String get dateLabel => DateFormat('dd MMM yyyy').format(timestamp);
}

class AlertItem {
  final String id;
  final String title;
  final String message;
  final String severity; // info | warning | danger
  final String? key; // localization key
  final DateTime timestamp;
  final bool read;

  AlertItem({
    required this.id,
    required this.title,
    required this.message,
    required this.severity,
    this.key,
    DateTime? timestamp,
    this.read = false,
  }) : timestamp = timestamp ?? DateTime.now();

  factory AlertItem.fromJson(Map<String, dynamic> json) => AlertItem(
        id: (json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString()).toString(),
        title: (json['title'] ?? 'Alert').toString(),
        message: (json['message'] ?? '').toString(),
        severity: (json['severity'] ?? 'info').toString(),
        key: json['key']?.toString(),
        timestamp: SensorReading._parseTime(json['timestamp']),
        read: json['read'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'severity': severity,
        'key': key,
        'timestamp': timestamp.toIso8601String(),
        'read': read,
      };

  AlertItem copyWith({bool? read}) => AlertItem(
        id: id,
        title: title,
        message: message,
        severity: severity,
        key: key,
        timestamp: timestamp,
        read: read ?? this.read,
      );
}