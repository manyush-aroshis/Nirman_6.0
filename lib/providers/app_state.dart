import 'dart:async';

import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../core/constants.dart';
import '../models/sensor_reading.dart';
import '../models/command_log.dart';
import '../services/storage_service.dart';
import '../services/api_service.dart';
import '../services/demo_service.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;
  late ApiService api;
  final DemoService demo = DemoService();

  bool _demoMode = true;
  bool get demoMode => _demoMode;

  SensorReading? latest;
  List<SensorReading> history = [];
  List<AlertItem> alerts = [];
  bool deviceOnline = true;
  String mode = 'auto';
  bool isPumpBusy = false;
  String? lastError;
  DateTime? lastSyncedAt;
  final List<CommandLogEntry> commandLog = [];

  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _running = false;
  bool _isRefreshing = false;

  AppState(this.storage) {
    _demoMode = storage.demoMode;
    api = ApiService(baseUrl: storage.baseUrl);
    latest = storage.cachedLatest;
    history = storage.cachedHistory;
    mode = latest?.mode ?? 'auto';
    lastSyncedAt = storage.lastSyncedAt;
    deviceOnline = _demoMode;
    _loadAlerts();
  }

  bool get canControlHardware => _demoMode || deviceOnline;

  bool get isShowingCachedData =>
      !_demoMode && !deviceOnline && (latest != null || history.isNotEmpty);

  void _loadAlerts() {
    try {
      final raw = storage.alertsRaw;
      alerts = raw
          .map((e) => AlertItem.fromJson(Map<String, dynamic>.from(e)))
          .where((alert) => alert.key != 'alertTankTitle')
          .toList();
    } catch (_) {
      alerts = [];
    }
  }

  void _saveAlerts() {
    storage.alertsRaw = alerts
        .map((a) => Map<String, dynamic>.from(a.toJson()))
        .toList();
  }

  void setBaseUrl(String url) {
    storage.baseUrl = url;
    api.baseUrl = url;
    notifyListeners();
    if (!_demoMode) unawaited(_tick());
  }

  void setDemoMode(bool v) {
    _demoMode = v;
    storage.demoMode = v;
    deviceOnline = v;
    lastError = null;
    notifyListeners();
    unawaited(_tick());
  }

  void setPollInterval(int s) {
    storage.pollInterval = s;
    if (_running) {
      stopPolling();
      startPolling();
    }
    notifyListeners();
  }

  int get pollInterval => storage.pollInterval;

  void startPolling() {
    if (_running) return;
    _running = true;
    unawaited(_tick());
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(seconds: storage.pollInterval),
      (_) => _tick(),
    );
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _onConnectivityChanged,
      onError: (Object error) {
        deviceOnline = false;
        lastError = 'offline';
        notifyListeners();
      },
    );
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (!_running || _demoMode) return;
    final hasNetwork = results.any(
      (result) => result != ConnectivityResult.none,
    );
    if (!hasNetwork) {
      deviceOnline = false;
      lastError = 'offline';
      notifyListeners();
      return;
    }
    unawaited(_tick());
  }

  void stopPolling() {
    _running = false;
    _timer?.cancel();
    _timer = null;
    final subscription = _connectivitySubscription;
    _connectivitySubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  Future<void> refreshNow() => _tick();

  Future<void> _tick() async {
    if (_isRefreshing) return;
    if (!_demoMode) _isRefreshing = true;
    try {
      if (_demoMode) {
        final r = demo.next(mode: mode);
        latest = r;
        _appendHistory(r);
        deviceOnline = true;
        lastError = null;
        _evaluateAlerts(r);
      } else {
        final wasOnline = deviceOnline;
        final r = await api.fetchLatest();
        latest = r;
        mode = r.mode;
        _appendHistory(r);
        deviceOnline = true;
        lastError = null;
        lastSyncedAt = DateTime.now();
        _evaluateAlerts(r);
        try {
          await storage.cacheSensorData(
            latest: r,
            history: history,
            syncedAt: lastSyncedAt!,
          );
        } catch (e) {
          lastError = 'cache_failed';
        }
        if (!wasOnline) unawaited(refreshHistory());
      }
    } catch (e) {
      if (!_demoMode) deviceOnline = false;
      lastError = e.toString();
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  void _appendHistory(SensorReading r) {
    history.add(r);
    if (history.length > 200) {
      history.removeRange(0, history.length - 200);
    }
  }

  Future<void> refreshHistory() async {
    if (_demoMode) {
      // generate a batch if empty
      if (history.length < 20) {
        final batch = demo.history(30, mode: mode);
        history = batch;
      }
      notifyListeners();
      return;
    }
    if (!deviceOnline) {
      notifyListeners();
      return;
    }
    try {
      final h = await api.fetchHistory(limit: 100);
      if (h.isNotEmpty) {
        history = h;
        final current = latest;
        if (current != null &&
            (history.isEmpty ||
                history.last.timestamp.isBefore(current.timestamp))) {
          _appendHistory(current);
        }
        final syncedAt = lastSyncedAt ?? DateTime.now();
        try {
          await storage.cacheSensorData(
            latest: latest ?? history.last,
            history: history,
            syncedAt: syncedAt,
          );
        } catch (e) {
          lastError = 'cache_failed';
        }
      }
      notifyListeners();
    } catch (e) {
      deviceOnline = false;
      lastError = e.toString();
      notifyListeners();
    }
  }

  Future<bool> setPump(bool on) async {
    if (!_demoMode && !deviceOnline) {
      lastError = 'offline';
      notifyListeners();
      return false;
    }
    if (latest != null && on && !latest!.tankOk) {
      _addAlert(
        'Pump blocked',
        'Cannot turn pump ON: water tank is low.',
        'danger',
        key: 'alertPumpBlockedTitle',
      );
      notifyListeners();
      return false;
    }
    isPumpBusy = true;
    notifyListeners();
    bool ok = true;
    try {
      if (_demoMode) {
        demo.setPump(on, waterLevel: latest?.waterLevel ?? 'OK');
        // reflect immediately
        if (latest != null) {
          latest = SensorReading(
            soil1: latest!.soil1,
            soil2: latest!.soil2,
            temperature: latest!.temperature,
            humidity: latest!.humidity,
            waterLevel: latest!.waterLevel,
            pump: on ? 'ON' : 'OFF',
            mode: latest!.mode,
            timestamp: latest!.timestamp,
          );
        }
      } else {
        ok = await api.setPump(on);
        if (!ok) lastError = 'command_failed';
        if (ok) await _tick();
      }
    } catch (e) {
      ok = false;
      deviceOnline = false;
      lastError = e.toString();
    }
    isPumpBusy = false;
    notifyListeners();
    return ok;
  }

  Future<bool> setMode(String newMode) async {
    if (!_demoMode && !deviceOnline) {
      lastError = 'offline';
      notifyListeners();
      return false;
    }
    if (!_demoMode) {
      try {
        final ok = await api.setMode(newMode);
        if (!ok) {
          lastError = 'command_failed';
          notifyListeners();
          return false;
        }
      } catch (e) {
        deviceOnline = false;
        lastError = e.toString();
        notifyListeners();
        return false;
      }
    }
    mode = newMode;
    notifyListeners();
    return true;
  }

  /// Send a typed command to the hardware (demo mode simulates a response).
  Future<CommandLogEntry> sendCommand(String raw) async {
    final command = raw.trim();
    var response = '';
    var success = false;
    var simulated = false;
    final upper = command.toUpperCase();

    if (_demoMode) {
      simulated = true;
      // Simulate hardware response for offline use.
      if (upper.startsWith('PUMP ON')) {
        if (latest != null && !latest!.tankOk) {
          response = 'BLOCKED: tank low';
        } else {
          success = await setPump(true);
          response = success ? 'SIMULATED: PUMP ON' : 'BLOCKED: tank low';
        }
      } else if (upper.startsWith('PUMP OFF')) {
        success = await setPump(false);
        response = success ? 'SIMULATED: PUMP OFF' : 'NOT SENT';
      } else if (upper.startsWith('MODE AUTO') || upper == 'AUTO') {
        success = await setMode('auto');
        response = success ? 'SIMULATED: MODE AUTO' : 'NOT SENT';
      } else if (upper.startsWith('MODE MANUAL') || upper == 'MANUAL') {
        success = await setMode('manual');
        response = success ? 'SIMULATED: MODE MANUAL' : 'NOT SENT';
      } else if (upper == 'STATUS') {
        success = latest != null;
        response = latest != null
            ? 'S1:${latest!.soil1} S2:${latest!.soil2} T:${latest!.temperature} H:${latest!.humidity} PUMP:${latest!.pump}'
            : 'NO DATA';
      } else if (upper == 'TANK CHECK') {
        response = 'SIMULATED: TANK CHECK';
        success = latest != null;
      } else if (upper.startsWith('SET THRESHOLD')) {
        final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(command);
        response = m != null
            ? 'SIMULATED: threshold=${m.group(1)}%'
            : 'ERR: no value';
        success = m != null;
      } else {
        response = 'SIMULATED: $command';
        success = true;
      }
    } else if (!deviceOnline) {
      response = 'offlineCommandNotSent';
    } else {
      try {
        response = await api.sendCommand(command);
        success = true;
      } catch (e) {
        response = 'FAILED: $e';
        success = false;
        deviceOnline = false;
        lastError = e.toString();
      }
    }

    final entry = CommandLogEntry(
      command: command,
      response: response,
      success: success,
      simulated: simulated,
    );
    commandLog.insert(0, entry);
    if (commandLog.length > 50) commandLog.removeRange(50, commandLog.length);
    notifyListeners();
    return entry;
  }

  void clearCommandLog() {
    commandLog.clear();
    notifyListeners();
  }

  void _evaluateAlerts(SensorReading r) {
    // dry soil
    if (r.soil1 < AppConstants.drySoilThreshold ||
        r.soil2 < AppConstants.drySoilThreshold) {
      _addAlert(
        'Dry soil detected',
        'Soil moisture low (S1: ${r.soil1}%, S2: ${r.soil2}%). Consider irrigation.',
        'warning',
        key: 'alertDryTitle',
      );
    }
    if (!deviceOnline) {
      _addAlert(
        'Device offline',
        'ESP32 is not responding.',
        'danger',
        key: 'alertOfflineTitle',
      );
    }
  }

  void _addAlert(String title, String message, String severity, {String? key}) {
    // dedupe by key/title within last 5 min
    final now = DateTime.now();
    final recent = alerts.where(
      (a) =>
          (a.key ?? a.title) == (key ?? title) &&
          now.difference(a.timestamp).inMinutes < 5,
    );
    if (recent.isNotEmpty) return;
    final a = AlertItem(
      id: now.millisecondsSinceEpoch.toString(),
      title: title,
      message: message,
      severity: severity,
      key: key,
      timestamp: now,
    );
    alerts.insert(0, a);
    if (alerts.length > 100) alerts.removeRange(100, alerts.length);
    _saveAlerts();
  }

  void markAlertRead(String id) {
    final idx = alerts.indexWhere((a) => a.id == id);
    if (idx >= 0) {
      alerts[idx] = alerts[idx].copyWith(read: true);
      _saveAlerts();
      notifyListeners();
    }
  }

  void clearAlerts() {
    alerts.clear();
    _saveAlerts();
    notifyListeners();
  }

  int get unreadAlerts => alerts.where((a) => !a.read).length;

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
