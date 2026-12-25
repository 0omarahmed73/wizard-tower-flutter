import 'package:audioplayers/audioplayers.dart';

class GameAudio {
  static const List<String> _sfxFiles = [
    'jump.wav',
    'super_jump.wav',
    'wall_bounce.wav',
    'land.wav',
    'combo_chime.wav',
    'combo_bank.wav',
    'hurry_up.wav',
    'milestone.wav',
    'game_over.wav',
    'ui_click.wav',
  ];

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPool = List.generate(4, (_) => AudioPlayer());
  int _poolIdx = 0;

  bool sfxEnabled = true;
  bool bgmEnabled = true;
  bool _bgmShouldPlay = false;
  bool _initialized = false;

  Future<void> preload({
    required bool sfx,
    required bool bgm,
    void Function(double progress)? onProgress,
  }) async {
    sfxEnabled = sfx;
    bgmEnabled = bgm;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.28);
      await _bgmPlayer.setSource(AssetSource('audio/bgm.wav'));

      for (final p in _sfxPool) {
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setVolume(0.82);
      }

      // Warm asset cache so first play has zero hitch
      final total = _sfxFiles.length;
      for (var i = 0; i < total; i++) {
        await _sfxPool[i % _sfxPool.length].setSource(AssetSource('audio/${_sfxFiles[i]}'));
        onProgress?.call((i + 1) / total);
      }
      _initialized = true;
    } catch (_) {
      // Gracefully tolerate missing audio backend in headless tests
      onProgress?.call(1.0);
    }
  }

  void setSfxEnabled(bool enabled) {
    sfxEnabled = enabled;
  }

  Future<void> setBgmEnabled(bool enabled) async {
    bgmEnabled = enabled;
    if (!_initialized) return;
    try {
      if (enabled && _bgmShouldPlay) {
        await _bgmPlayer.resume();
      } else {
        await _bgmPlayer.pause();
      }
    } catch (_) {}
  }

  Future<void> startBgm() async {
    _bgmShouldPlay = true;
    if (!_initialized || !bgmEnabled) return;
    try {
      await _bgmPlayer.setPlaybackRate(1.0);
      await _bgmPlayer.resume();
    } catch (_) {}
  }

  Future<void> pauseBgm() async {
    _bgmShouldPlay = false;
    if (!_initialized) return;
    try {
      await _bgmPlayer.pause();
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    _bgmShouldPlay = false;
    if (!_initialized) return;
    try {
      await _bgmPlayer.stop();
      await _bgmPlayer.setSource(AssetSource('audio/bgm.wav'));
    } catch (_) {}
  }

  Future<void> setTempoScale(double scale) async {
    if (!_initialized) return;
    try {
      await _bgmPlayer.setPlaybackRate(scale.clamp(1.0, 1.38));
    } catch (_) {}
  }

  void _playSfx(String file, {double volume = 0.85}) {
    if (!_initialized || !sfxEnabled) return;
    final player = _sfxPool[_poolIdx];
    _poolIdx = (_poolIdx + 1) % _sfxPool.length;
    player.stop().then((_) async {
      await player.setVolume(volume);
      await player.play(AssetSource('audio/$file'));
    }).catchError((_) {});
  }

  void playJump({required bool isSuper}) {
    _playSfx(isSuper ? 'super_jump.wav' : 'jump.wav', volume: isSuper ? 0.9 : 0.72);
  }

  void playWallBounce() => _playSfx('wall_bounce.wav', volume: 0.92);
  void playLand({required int floorsJumped}) {
    _playSfx(floorsJumped >= 2 ? 'combo_chime.wav' : 'land.wav', volume: floorsJumped >= 2 ? 0.8 : 0.45);
  }
  void playComboBank() => _playSfx('combo_bank.wav', volume: 0.92);
  void playHurryUp() => _playSfx('hurry_up.wav', volume: 0.88);
  void playMilestone() => _playSfx('milestone.wav', volume: 0.92);
  void playGameOver() => _playSfx('game_over.wav', volume: 0.9);
  void playUiClick() => _playSfx('ui_click.wav', volume: 0.65);

  Future<void> dispose() async {
    await _bgmPlayer.dispose();
    for (final p in _sfxPool) {
      await p.dispose();
    }
  }
}
