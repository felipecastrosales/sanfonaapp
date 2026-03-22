import 'package:just_audio/just_audio.dart';

/// Carrega `sanfona.mp3` e expõe operações mínimas de play/stop/loop/velocidade.
class SanfonaAudioService {
  SanfonaAudioService({this.assetPath = 'assets/sanfona1.mp3'});

  final String assetPath;
  final AudioPlayer _player = AudioPlayer();
  bool _ready = false;

  AudioPlayer get player => _player;

  Future<void> dispose() async {
    await _player.dispose();
  }

  Future<void> _ensureLoaded() async {
    if (_ready) return;
    await _player.setAsset(assetPath);
    _ready = true;
  }

  Future<void> setLoopMode(LoopMode mode) async {
    await _ensureLoaded();
    await _player.setLoopMode(mode);
  }

  /// Loop contínuo (modo loop).
  Future<void> startLoop() async {
    await _ensureLoaded();
    await _player.setLoopMode(LoopMode.one);
    await _player.seek(Duration.zero);
    await _player.play();
  }

  /// Uma única reprodução (modos motion / single / gatilho).
  Future<void> playFromStart({double volume = 1.0, double speed = 1.0}) async {
    await _ensureLoaded();
    await _player.setLoopMode(LoopMode.off);
    await _player.setVolume(volume.clamp(0.0, 1.0));
    await _player.setSpeed(speed.clamp(0.5, 2.0));
    await _player.seek(Duration.zero);
    await _player.play();
  }

  Future<void> stop() async {
    if (!_ready) return;
    await _player.stop();
  }
}
