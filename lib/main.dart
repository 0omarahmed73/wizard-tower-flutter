import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'data/game_storage.dart';
import 'game/game_audio.dart';
import 'game/wizard_tower_game.dart';
import 'widgets/overlays.dart';
import 'widgets/splash_screen.dart';
import 'widgets/touch_controls.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0C0D14),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final storage = GameStorage();
  await storage.load();

  runApp(WizardTowerApp(storage: storage));
}

class WizardTowerApp extends StatelessWidget {
  final GameStorage storage;
  final bool skipSplash;
  const WizardTowerApp({
    super.key,
    required this.storage,
    this.skipSplash = false,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wizard Tower',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0C0D14),
      ),
      home: WizardTowerScreen(storage: storage, skipSplash: skipSplash),
    );
  }
}

class WizardTowerScreen extends StatefulWidget {
  final GameStorage storage;
  final bool skipSplash;
  const WizardTowerScreen({
    super.key,
    required this.storage,
    this.skipSplash = false,
  });

  @override
  State<WizardTowerScreen> createState() => _WizardTowerScreenState();
}

class _WizardTowerScreenState extends State<WizardTowerScreen>
    with WidgetsBindingObserver {
  late final GameAudio _audio;
  late final WizardTowerGame _game;
  late GameSnapshot _snapshot;

  bool _loading = true;
  double _loadProgress = 0.08;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audio = GameAudio();
    _snapshot = GameSnapshot(
      phase: GamePhase.title,
      score: 0,
      floor: 0,
      bestComboRun: 0,
      bestScore: widget.storage.bestScore,
      bestFloor: widget.storage.bestFloor,
      bestCombo: widget.storage.bestCombo,
      isNewRecord: false,
      lastRunId: 0,
      topRuns: widget.storage.topRuns,
    );
    _game = WizardTowerGame(
      storage: widget.storage,
      audio: _audio,
      onSnapshot: (snap) {
        if (!mounted) return;
        setState(() => _snapshot = snap);
      },
    );

    if (widget.skipSplash) {
      _loading = false;
      _loadProgress = 1.0;
    } else {
      _runBootPreload();
    }
  }

  Future<void> _runBootPreload() async {
    final start = DateTime.now();
    await _audio.preload(
      sfx: widget.storage.sfx,
      bgm: widget.storage.bgm,
      onProgress: (p) {
        if (!mounted) return;
        setState(() => _loadProgress = 0.15 + p * 0.85);
      },
    );
    if (mounted) setState(() => _loadProgress = 1.0);

    // Ensure splash stays visible briefly so the loading animation feels intentional
    final elapsed = DateTime.now().difference(start).inMilliseconds;
    if (elapsed < 1200) {
      await Future.delayed(Duration(milliseconds: 1200 - elapsed));
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audio.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _game.pauseGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _snapshot.phase == GamePhase.playing;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _loading
          ? SplashScreen(key: const ValueKey('splash'), progress: _loadProgress)
          : Scaffold(
              key: const ValueKey('game'),
              body: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.45),
                    radius: 1.1,
                    colors: [Color(0xFF231D3A), Color(0xFF10101B), Color(0xFF07070C)],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    children: [
                      // Main Flame Game Viewport
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(color: const Color(0xFF352F4C), width: 3),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GameWidget(game: _game),

                                  // Top-right quick Music, Sound, Haptics & Pause controls
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Row(
                                      children: [
                                        _TopIconButton(
                                          icon: Icons.music_note,
                                          muted: !widget.storage.bgm,
                                          onTap: () {
                                            setState(() {
                                              widget.storage.bgm = !widget.storage.bgm;
                                            });
                                            _audio.setBgmEnabled(widget.storage.bgm);
                                            _audio.playUiClick();
                                            widget.storage.save();
                                          },
                                        ),
                                        const SizedBox(width: 5),
                                        _TopIconButton(
                                          icon: widget.storage.sfx
                                              ? Icons.volume_up
                                              : Icons.volume_off,
                                          muted: !widget.storage.sfx,
                                          onTap: () {
                                            setState(() {
                                              widget.storage.sfx = !widget.storage.sfx;
                                            });
                                            _audio.setSfxEnabled(widget.storage.sfx);
                                            if (widget.storage.sfx) _audio.playUiClick();
                                            widget.storage.save();
                                          },
                                        ),
                                        const SizedBox(width: 5),
                                        _TopIconButton(
                                          icon: widget.storage.haptics
                                              ? Icons.vibration
                                              : Icons.phone_android,
                                          muted: !widget.storage.haptics,
                                          onTap: () {
                                            setState(() {
                                              widget.storage.haptics = !widget.storage.haptics;
                                            });
                                            _audio.playUiClick();
                                            widget.storage.save();
                                          },
                                        ),
                                        if (_snapshot.phase == GamePhase.playing ||
                                            _snapshot.phase == GamePhase.paused) ...[
                                          const SizedBox(width: 5),
                                          _TopIconButton(
                                            icon: _snapshot.phase == GamePhase.paused
                                                ? Icons.play_arrow
                                                : Icons.pause,
                                            onTap: () {
                                              if (_snapshot.phase == GamePhase.paused) {
                                                _game.resumeGame();
                                              } else {
                                                _game.pauseGame();
                                              }
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  if (_snapshot.phase == GamePhase.title)
                                    TitleOverlay(
                                      snapshot: _snapshot,
                                      onPlay: _game.startGame,
                                    ),
                                  if (_snapshot.phase == GamePhase.paused)
                                    PauseOverlay(
                                      snapshot: _snapshot,
                                      onResume: _game.resumeGame,
                                      onRestart: _game.startGame,
                                      onMenu: _game.goToTitle,
                                    ),
                                  if (_snapshot.phase == GamePhase.gameover)
                                    GameOverOverlay(
                                      snapshot: _snapshot,
                                      onRetry: _game.startGame,
                                      onMenu: _game.goToTitle,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Native Flutter Touch Controls Dock (JOY | PAD | AUTO JUMP)
                      TouchControlsDock(
                        controlMode: widget.storage.controlMode,
                        autoJump: widget.storage.autoJump,
                        enabled: isPlaying,
                        onModeChanged: (mode) {
                          setState(() => widget.storage.controlMode = mode);
                          _audio.playUiClick();
                          widget.storage.save();
                        },
                        onToggleAutoJump: () {
                          setState(() {
                            widget.storage.autoJump = !widget.storage.autoJump;
                          });
                          _audio.playUiClick();
                          widget.storage.save();
                          if (widget.storage.autoJump) {
                            _game.triggerAutoJumpIfGrounded();
                          }
                        },
                        onDirection: _game.setTouchDirection,
                        onJump: _game.setTouchJump,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final bool muted;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    this.muted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: muted ? 0.45 : 1.0,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xCC0F101A),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0x66FFE17D), width: 2),
          ),
          child: Icon(icon, color: const Color(0xFFFFE17D), size: 17),
        ),
      ),
    );
  }
}
