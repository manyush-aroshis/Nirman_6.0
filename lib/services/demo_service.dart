import 'dart:math';
import '../models/sensor_reading.dart';

/// Generates realistic simulated sensor data when backend is unavailable.
class DemoService {
  final _rng = Random();
  double _soil1 = 45;
  double _soil2 = 52;
  double _temp = 28;
  double _hum = 62;
  bool _pump = false;
  String _water = 'OK';

  SensorReading next({String mode = 'auto'}) {
    // random walk
    _soil1 = (_soil1 + (_rng.nextDouble() - 0.5) * 4).clamp(15, 85);
    _soil2 = (_soil2 + (_rng.nextDouble() - 0.5) * 4).clamp(15, 85);
    _temp = (_temp + (_rng.nextDouble() - 0.5) * 1.2).clamp(18, 42);
    _hum = (_hum + (_rng.nextDouble() - 0.5) * 3).clamp(30, 90);

    // auto irrigation logic
    if (mode == 'auto' && !_pump && (_soil1 < 28 || _soil2 < 28) && _water == 'OK') {
      _pump = true;
    }
    if (_pump && _soil1 > 55 && _soil2 > 55) {
      _pump = false;
    }
    // occasional low tank
    if (_rng.nextDouble() < 0.02) {
      _water = _water == 'OK' ? 'LOW' : 'OK';
      if (_water == 'LOW') _pump = false;
    }

    return SensorReading(
      soil1: double.parse(_soil1.toStringAsFixed(1)),
      soil2: double.parse(_soil2.toStringAsFixed(1)),
      temperature: double.parse(_temp.toStringAsFixed(1)),
      humidity: double.parse(_hum.toStringAsFixed(1)),
      waterLevel: _water,
      pump: _pump ? 'ON' : 'OFF',
      mode: mode,
    );
  }

  List<SensorReading> history(int n, {String mode = 'auto'}) {
    final out = <SensorReading>[];
    // reset-ish: generate n by stepping
    for (int i = 0; i < n; i++) {
      out.add(next(mode: mode));
    }
    return out;
  }

  void setPump(bool on, {required String waterLevel}) {
    if (on && waterLevel.toUpperCase() != 'OK') return;
    _pump = on;
  }

  String get waterLevel => _water;
}
