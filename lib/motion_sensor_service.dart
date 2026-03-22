import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

/// Escuta acelerômetro / giroscópio com [throttle] para não disparar em rajada.
class MotionSensorService {
  MotionSensorService({
    this.throttle = const Duration(milliseconds: 240),
    this.verticalDeltaThreshold = 2.8,
    this.gyroMagnitudeThreshold = 1.35,
  });

  /// Intervalo mínimo entre dois disparos (economiza bateria e evita ruído).
  final Duration throttle;
  final double verticalDeltaThreshold;
  final double gyroMagnitudeThreshold;

  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  DateTime _lastVertical = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastRotation = DateTime.fromMillisecondsSinceEpoch(0);

  double _prevY = 0;
  bool _hasY = false;

  /// Variação forte no eixo Y (movimento para cima/baixo).
  void listenVertical(void Function(double intensity) onJolt) {
    _accSub?.cancel();
    _hasY = false;
    _accSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.normalInterval,
    ).listen((e) {
      if (!_hasY) {
        _prevY = e.y;
        _hasY = true;
        return;
      }
      final dy = e.y - _prevY;
      _prevY = e.y;
      final intensity = dy.abs();
      if (intensity < verticalDeltaThreshold) return;

      final now = DateTime.now();
      if (now.difference(_lastVertical) < throttle) return;
      _lastVertical = now;
      onJolt(intensity);
    });
  }

  /// Rotação rápida: magnitude do vetor angular (rad/s).
  void listenRotation(void Function(double gyroMagnitude) onSpin) {
    _gyroSub?.cancel();
    _gyroSub = gyroscopeEventStream(
      samplingPeriod: SensorInterval.normalInterval,
    ).listen((e) {
      final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      if (mag < gyroMagnitudeThreshold) return;

      final now = DateTime.now();
      if (now.difference(_lastRotation) < throttle) return;
      _lastRotation = now;
      onSpin(mag);
    });
  }

  void stop() {
    _accSub?.cancel();
    _gyroSub?.cancel();
    _accSub = null;
    _gyroSub = null;
    _hasY = false;
  }

  void dispose() => stop();
}
