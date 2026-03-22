import 'dart:async';

import 'package:flutter_midi_pro/flutter_midi_pro.dart';

/// Carrega `accordion.sf2` e toca notas MIDI (movimento, loop, toque único).
class SanfonaAudioService {
  SanfonaAudioService({
    this.soundfontAsset = 'assets/accordion.sf2',
    this.defaultKey = 60,
    this.loopKey = 60,
    this.onVisualPulse,
  });

  final String soundfontAsset;
  final int defaultKey;
  final int loopKey;

  /// Disparado no mesmo instante em que uma nota começa (loop, movimento, toque único).
  final void Function()? onVisualPulse;

  final MidiPro _midi = MidiPro();
  int? _sfId;
  Future<void>? _loadFuture;
  Timer? _loopTimer;

  Future<void> dispose() async {
    _cancelLoop();
    await _midi.dispose();
    _sfId = null;
    _loadFuture = null;
  }

  Future<void> _ensureLoaded() async {
    if (_sfId != null) return;
    _loadFuture ??= _loadSoundfontOnce();
    await _loadFuture;
    if (_sfId == null) {
      throw StateError('Soundfont não carregou: $soundfontAsset');
    }
  }

  Future<void> _loadSoundfontOnce() async {
    try {
      final id = await _midi.loadSoundfontAsset(
        assetPath: soundfontAsset,
        bank: 0,
        program: 0,
      );
      _sfId = id;
      await _midi.selectInstrument(
        sfId: id,
        channel: 0,
        bank: 0,
        program: 0,
      );
    } catch (_) {
      _loadFuture = null;
      rethrow;
    }
  }

  void _cancelLoop() {
    _loopTimer?.cancel();
    _loopTimer = null;
  }

  /// Ao sair do modo loop: interrompe o “metrônomo” de notas.
  Future<void> setLoopModeOff() async {
    _cancelLoop();
    final id = _sfId;
    if (id != null) {
      await _midi.stopAllNotes(sfId: id);
    }
  }

  void _notifyVisualPulse() => onVisualPulse?.call();

  Future<void> _loopTick() async {
    final id = _sfId;
    if (id == null) return;
    _notifyVisualPulse();
    await _midi.playNote(sfId: id, channel: 0, key: loopKey, velocity: 105);
    await Future<void>.delayed(const Duration(milliseconds: 140));
    await _midi.stopNote(sfId: id, channel: 0, key: loopKey);
  }

  /// Loop contínuo (notas curtas em sequência).
  Future<void> startLoop() async {
    await _ensureLoaded();
    _cancelLoop();
    final id = _sfId!;
    await _midi.stopAllNotes(sfId: id);
    await _loopTick();
    _loopTimer = Timer.periodic(const Duration(milliseconds: 420), (_) {
      unawaited(_loopTick());
    });
  }

  /// Uma nota curta (modos motion / single / rotação).
  Future<void> playFromStart({
    double volume = 1.0,
    double speed = 1.0,
    int? key,
  }) async {
    await _ensureLoaded();
    final id = _sfId!;
    await _midi.stopAllNotes(sfId: id);

    final k = key ?? defaultKey;
    final vel = (volume * 127).round().clamp(1, 127);
    final holdMs = (160 / speed).round().clamp(70, 280);

    _notifyVisualPulse();
    await _midi.playNote(sfId: id, channel: 0, key: k, velocity: vel);
    final capturedId = id;
    final capturedKey = k;
    Future<void>.delayed(Duration(milliseconds: holdMs), () async {
      if (_sfId == capturedId) {
        await _midi.stopNote(sfId: capturedId, channel: 0, key: capturedKey);
      }
    });
  }

  Future<void> stop() async {
    _cancelLoop();
    final id = _sfId;
    if (id != null) {
      await _midi.stopAllNotes(sfId: id);
    }
  }
}
