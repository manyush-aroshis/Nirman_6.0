import 'package:hive_flutter/hive_flutter.dart';

import '../core/constants.dart';
import '../models/sensor_reading.dart';

class StorageService {
  static const String _boxName = 'agrisense';
  Box? _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  Box get box {
    _box ??= Hive.box(_boxName);
    return _box!;
  }

  String get baseUrl => box.get(
    AppConstants.keyBaseUrl,
    defaultValue: AppConstants.defaultBaseUrl,
  ) as String;
  set baseUrl(String v) => box.put(AppConstants.keyBaseUrl, v);

  bool get demoMode =>
      box.get(AppConstants.keyDemoMode, defaultValue: true) as bool;
  set demoMode(bool v) => box.put(AppConstants.keyDemoMode, v);

  int get pollInterval =>
      box.get(AppConstants.keyPollInterval, defaultValue: 5) as int;
  set pollInterval(int v) => box.put(AppConstants.keyPollInterval, v);

  String get themeMode =>
      box.get(AppConstants.keyThemeMode, defaultValue: 'system') as String;
  set themeMode(String v) => box.put(AppConstants.keyThemeMode, v);

  String get locale =>
      box.get(AppConstants.keyLocale, defaultValue: 'en') as String;
  set locale(String v) => box.put(AppConstants.keyLocale, v);

  List<Map> get alertsRaw =>
      (box.get(AppConstants.keyAlerts, defaultValue: <Map>[]) as List)
          .cast<Map>();
  set alertsRaw(List<Map> v) => box.put(AppConstants.keyAlerts, v);

  SensorReading? get cachedLatest {
    final value = box.get(AppConstants.keyCachedLatest);
    if (value is! Map) return null;
    try {
      return SensorReading.fromJson(Map<String, dynamic>.from(value));
    } catch (_) {
      return null;
    }
  }

  List<SensorReading> get cachedHistory {
    final value = box.get(AppConstants.keyCachedHistory);
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((reading) {
          try {
            return SensorReading.fromJson(Map<String, dynamic>.from(reading));
          } catch (_) {
            return null;
          }
        })
        .whereType<SensorReading>()
        .toList();
  }

  DateTime? get lastSyncedAt {
    final value = box.get(AppConstants.keyLastSyncedAt);
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Future<void> cacheSensorData({
    required SensorReading latest,
    required List<SensorReading> history,
    required DateTime syncedAt,
  }) async {
    await box.put(AppConstants.keyCachedLatest, latest.toJson());
    await box.put(
      AppConstants.keyCachedHistory,
      history.map((reading) => reading.toJson()).toList(),
    );
    await box.put(AppConstants.keyLastSyncedAt, syncedAt.toIso8601String());
  }
}
