import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion_sensor_service.dart';
import 'play_mode.dart';
import 'sanfona_audio_service.dart';
import 'sanfona_visual.dart';

/// Tela principal: escolha do modo, play/stop e feedback visual do movimento.
class SanfonaHome extends StatefulWidget {
  const SanfonaHome({super.key});

  @override
  State<SanfonaHome> createState() => _SanfonaHomeState();
}

class _SanfonaHomeState extends State<SanfonaHome>
    with TickerProviderStateMixin {
  late final SanfonaAudioService _audio;
  final MotionSensorService _sensors = MotionSensorService();

  PlayMode _mode = PlayMode.motion;
  /// Em [loop], [motion] e [rotation]: indica se está “ligado” (tocando ou ouvindo sensor).
  bool _running = false;
  double _motionLevel = 0;
  Timer? _decayTimer;

  /// Alterna destaque esq./dir. a cada nota (sincronia com o MIDI).
  int _beatPhase = 0;

  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _pulse.reverse();
        }
      });
    _audio = SanfonaAudioService(onVisualPulse: _handleAudioPulse);
  }

  void _handleAudioPulse() {
    if (!mounted) return;
    setState(() => _beatPhase ^= 1);
    _pulse.forward(from: 0);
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
    if (m != PlayMode.loop) await _audio.setLoopModeOff();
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
      backgroundColor: const Color(0xFFFFF3E0),
      appBar: AppBar(
        title: const Text('Sanfona POC'),
        backgroundColor: const Color(0xFF4E342E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF8E1), Color(0xFFFFE0B2)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Modo',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: const Color(0xFF3E2723),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in PlayMode.values)
                      FilterChip(
                        label: Text(_modeLabel(m)),
                        selected: _mode == m,
                        onSelected: (_) => _setMode(m),
                        selectedColor: const Color(0xFFFFB74D),
                        checkmarkColor: const Color(0xFF3E2723),
                        backgroundColor: Colors.white.withValues(alpha: 0.85),
                        side: const BorderSide(color: Color(0xFF8D6E63)),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                              border: Border.all(
                                color: const Color(0xFF8D6E63).withValues(alpha: 0.35),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
                              child: AnimatedBuilder(
                                animation: _pulse,
                                builder: (context, _) {
                                  final pulseT = Curves.easeOut
                                      .transform(_pulse.value);
                                  final open =
                                      (0.2 + _motionLevel * 0.52 + pulseT * 0.24)
                                          .clamp(0.0, 1.0);
                                  final leftA = _beatPhase == 0
                                      ? pulseT
                                      : pulseT * 0.18;
                                  final rightA = _beatPhase == 1
                                      ? pulseT
                                      : pulseT * 0.18;
                                  return SanfonaAccordion2D(
                                    bellowsOpen: open,
                                    leftAccent: leftA,
                                    rightAccent: rightA,
                                    motionFill: _motionLevel,
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Fole e teclas acompanham cada nota.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF5D4037),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_mode == PlayMode.single) ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE65100),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _playSingle,
                    icon: const Icon(Icons.music_note),
                    label: const Text('Tocar uma vez'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4E342E),
                      side: const BorderSide(color: Color(0xFF8D6E63)),
                    ),
                    onPressed: _stopAll,
                    icon: const Icon(Icons.stop),
                    label: const Text('Parar'),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE65100),
                            foregroundColor: Colors.white,
                          ),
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
                      color: const Color(0xFF5D4037),
                    ),
                  ),
                ],
              ],
            ),
          ),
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
