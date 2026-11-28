import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/sensor_reading.dart';

class ApiService {
  ApiService({required this.baseUrl});
  String baseUrl;

  Uri _u(String path, [Map<String, dynamic>? q]) {
    final b = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$b$path').replace(queryParameters: q?.map((k, v) => MapEntry(k, v.toString())));
  }

  Future<SensorReading> fetchLatest() async {
    final res = await http.get(_u(AppConstants.epLatest)).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('latest ${res.statusCode}');
    final data = jsonDecode(res.body);
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data')) {
        return SensorReading.fromJson(data['data'] as Map<String, dynamic>);
      }
      return SensorReading.fromJson(data);
    }
    throw Exception('bad payload');
  }

  Future<List<SensorReading>> fetchHistory({int limit = 50}) async {
    final res = await http.get(_u(AppConstants.epHistory, {'limit': limit})).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('history ${res.statusCode}');
    final data = jsonDecode(res.body);
    List list;
    if (data is List) {
      list = data;
    } else if (data is Map && data['data'] is List) {
      list = data['data'] as List;
    } else if (data is Map && data['readings'] is List) {
      list = data['readings'] as List;
    } else {
      list = [];
    }
    return list.map((e) => SensorReading.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<bool> setPump(bool on) async {
    final res = await http
        .post(_u(AppConstants.epPump),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'action': on ? 'on' : 'off'}))
        .timeout(const Duration(seconds: 8));
    return res.statusCode >= 200 && res.statusCode < 300;
  }

  Future<bool> setMode(String mode) async {
    final res = await http
        .post(_u(AppConstants.epMode),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'mode': mode}))
        .timeout(const Duration(seconds: 8));
    return res.statusCode >= 200 && res.statusCode < 300;
  }

  /// Send a manually typed command to the hardware (Flask -> MQTT -> ESP32).
  Future<String> sendCommand(String command) async {
    final res = await http
        .post(_u('/api/command'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'command': command, 'mode': 'manual'}))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('command ${res.statusCode}');
    }
    final data = jsonDecode(res.body);
    if (data is Map) {
      return (data['response'] ?? data['message'] ?? 'OK').toString();
    }
    return res.body;
  }

  Future<Map<String, dynamic>> fetchStatus() async {
    final res = await http.get(_u(AppConstants.epStatus)).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('status ${res.statusCode}');
    final data = jsonDecode(res.body);
    return data is Map<String, dynamic> ? data : {};
  }

  Future<List<AlertItem>> fetchAlerts() async {
    final res = await http.get(_u(AppConstants.epAlerts)).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('alerts ${res.statusCode}');
    final data = jsonDecode(res.body);
    List list;
    if (data is List) {
      list = data;
    } else if (data is Map && data['data'] is List) {
      list = data['data'] as List;
    } else {
      list = [];
    }
    return list.map((e) => AlertItem.fromJson(e as Map<String, dynamic>)).toList();
  }
}
