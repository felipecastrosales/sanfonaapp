import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import 'motion_sensor_service.dart';
import 'play_mode.dart';
import 'sanfona_audio_service.dart';

/// Tela principal: escolha do modo, play/stop e feedback visual do movimento.
class SanfonaHome extends StatefulWidget {
  const SanfonaHome({super.key});

  @override
  State<SanfonaHome> createState() => _SanfonaHomeState();
}

class _SanfonaHomeState extends State<SanfonaHome>
    with SingleTickerProviderStateMixin {
  final SanfonaAudioService _audio = SanfonaAudioService();
  final MotionSensorService _sensors = MotionSensorService();

  PlayMode _mode = PlayMode.motion;
  /// Em [loop], [motion] e [rotation]: indica se está “ligado” (tocando ou ouvindo sensor).
  bool _running = false;
  double _motionLevel = 0;
  Timer? _decayTimer;

  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
  }

  @override
  void dispose() {
    _decayTimer?.cancel();
    _sensors.dispose();
    _audio.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _kickDecay() {
    _decayTimer?.cancel();
    _decayTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted) return;
      setState(() {
        _motionLevel = (_motionLevel * 0.86).clamp(0.0, 1.0);
        if (_motionLevel < 0.03) _motionLevel = 0;
      });
      if (_motionLevel == 0) _decayTimer?.cancel();
    });
  }

  void _onMotionVisual(double intensity) {
    final v = (intensity / 12).clamp(0.15, 1.0);
    setState(() => _motionLevel = v);
    _kickDecay();
    _pulse.forward(from: 0);
  }

  double _volumeForIntensity(double i) {
    return (0.35 + (i - 2.8) * 0.08).clamp(0.35, 1.0);
  }

  Future<void> _fireMotionSound(double intensity) async {
    if (!mounted || !_running || _mode != PlayMode.motion) return;
    HapticFeedback.lightImpact();
    _onMotionVisual(intensity);
    await _audio.playFromStart(volume: _volumeForIntensity(intensity));
  }

  Future<void> _fireRotationSound(double gyroMag) async {
    if (!mounted || !_running || _mode != PlayMode.rotation) return;
    HapticFeedback.lightImpact();
    _onMotionVisual(gyroMag * 2);
    final speed = (0.9 + gyroMag * 0.06).clamp(0.75, 1.45);
    await _audio.playFromStart(speed: speed, volume: 0.95);
  }

  void _syncSensors() {
    _sensors.stop();
    if (!_running) return;
    switch (_mode) {
      case PlayMode.motion:
        _sensors.listenVertical(_fireMotionSound);
        break;
      case PlayMode.rotation:
        _sensors.listenRotation(_fireRotationSound);
        break;
      case PlayMode.loop:
      case PlayMode.single:
        break;
    }
  }

  Future<void> _setMode(PlayMode m) async {
    if (m == PlayMode.single) {
      _sensors.stop();
      await _audio.stop();
      setState(() {
        _mode = m;
        _running = false;
      });
      return;
    }

    final wasLoop = _mode == PlayMode.loop;
    setState(() => _mode = m);
    if (m != PlayMode.loop) await _audio.setLoopMode(LoopMode.off);
    if (wasLoop && m != PlayMode.loop && _running) await _audio.stop();
    _sensors.stop();
    if (!_running) return;
    if (m == PlayMode.loop) {
      await _audio.startLoop();
    } else {
      _syncSensors();
    }
  }

  Future<void> _toggleRun() async {
    if (_mode == PlayMode.single) return;

    setState(() => _running = !_running);

    if (_running) {
      if (_mode == PlayMode.loop) {
        await _audio.startLoop();
      } else {
        _syncSensors();
      }
    } else {
      _sensors.stop();
      await _audio.stop();
    }
  }

  Future<void> _playSingle() async {
    HapticFeedback.lightImpact();
    _onMotionVisual(0.7);
    await _audio.playFromStart();
  }

  Future<void> _stopAll() async {
    setState(() => _running = false);
    _sensors.stop();
    await _audio.stop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sanfona POC')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Modo', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in PlayMode.values)
                  ChoiceChip(
                    label: Text(_modeLabel(m)),
                    selected: _mode == m,
                    onSelected: (_) => _setMode(m),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            ScaleTransition(
              scale: Tween<double>(begin: 1, end: 1.06).animate(
                CurvedAnimation(parent: _pulse, curve: Curves.easeOut),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                        bottomLeft: Radius.circular(10),
                      ),
                    ),
                  ),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Movimento', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _motionLevel <= 0 ? 0 : _motionLevel,
                minHeight: 12,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const Spacer(),
            if (_mode == PlayMode.single) ...[
              FilledButton.icon(
                onPressed: _playSingle,
                icon: const Icon(Icons.music_note),
                label: const Text('Tocar uma vez'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _stopAll,
                icon: const Icon(Icons.stop),
                label: const Text('Parar'),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _running ? _stopAll : _toggleRun,
                      icon: Icon(_running ? Icons.stop : Icons.play_arrow),
                      label: Text(_running ? 'Parar' : 'Play'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _mode == PlayMode.loop
                    ? 'Loop contínuo enquanto Play estiver ativo.'
                    : _mode == PlayMode.motion
                    ? 'Play liga o sensor: mova o celular para cima/baixo.'
                    : 'Play liga o giroscópio: gire o aparelho com firmeza.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _modeLabel(PlayMode m) {
    switch (m) {
      case PlayMode.motion:
        return 'Movimento';
      case PlayMode.loop:
        return 'Loop';
      case PlayMode.single:
        return 'Toque único';
      case PlayMode.rotation:
        return 'Rotação';
    }
  }
}
