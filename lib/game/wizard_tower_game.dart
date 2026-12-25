import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/game_storage.dart';
import '../data/tower_realms.dart';
import 'game_audio.dart';

enum GamePhase { title, playing, paused, gameover }

class GameSnapshot {
  final GamePhase phase;
  final int score;
  final int floor;
  final int bestComboRun;
  final int bestScore;
  final int bestFloor;
  final int bestCombo;
  final bool isNewRecord;
  final int lastRunId;
  final List<RunEntry> topRuns;

  const GameSnapshot({
    required this.phase,
    required this.score,
    required this.floor,
    required this.bestComboRun,
    required this.bestScore,
    required this.bestFloor,
    required this.bestCombo,
    required this.isNewRecord,
    required this.lastRunId,
    required this.topRuns,
  });
}

class _Platform {
  final int floor;
  final double x;
  final double y;
  final double w;
  final double h;
  final bool milestone;
  final TowerRealm realm;
  final String? plaque;

  const _Platform({
    required this.floor,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.milestone,
    required this.realm,
    this.plaque,
  });
}

class _Particle {
  double x, y, vx, vy, g, life, maxLife, size;
  Color color;
  bool star;

  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.g,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
    required this.star,
  });
}

class _AmbientMote {
  double x, y, size, vx, vy, phase, alpha;
  _AmbientMote({
    required this.x,
    required this.y,
    required this.size,
    required this.vx,
    required this.vy,
    required this.phase,
    required this.alpha,
  });
}

class _FloatingText {
  double x, y, vy, life, maxLife, size;
  String text;
  Color color;

  _FloatingText({
    required this.x,
    required this.y,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.text,
    required this.color,
  });
}

class _AfterImage {
  double x, y, rot, alpha;
  ui.Image image;
  bool flip;
  _AfterImage({
    required this.x,
    required this.y,
    required this.rot,
    required this.alpha,
    required this.image,
    required this.flip,
  });
}

class _Banner {
  final String text;
  final String subtext;
  final Color color;
  double timer;
  final double duration;
  _Banner({
    required this.text,
    required this.subtext,
    required this.color,
    required this.duration,
  }) : timer = duration;
}

class WizardTowerGame extends FlameGame with KeyboardEvents {
  // Logical arcade canvas (matches web version 1:1)
  static const double kCanvasW = 640;
  static const double kCanvasH = 720;
  static const double kWallW = 64;
  static const double kShaftLeft = kWallW;
  static const double kShaftRight = kCanvasW - kWallW;
  static const double kShaftW = kShaftRight - kShaftLeft; // 512

  static const double kSpriteW = 35;
  static const double kSpriteH = 45;
  static const double kPixelScale = 2;
  static const double kDrawW = kSpriteW * kPixelScale; // 70
  static const double kDrawH = kSpriteH * kPixelScale; // 90
  static const double kHitW = 30;
  static const double kHitH = 72;

  static const double kFloorGap = 96;
  static const double kPlatH = 18;
  static const double kFixedDt = 1 / 120;

  // Tuned Icy Tower physics with forgiving mobile buffer & coyote windows
  static const double kGravity = 1620;
  static const double kBaseJumpVy = 665;
  static const double kSpeedJumpBonus = 285;
  static const double kWallBounceBonusVy = 105;
  static const double kMaxRunVx = 425;
  static const double kMaxAirVx = 495;
  static const double kGroundAccel = 1950;
  static const double kTurnAccel = 3250;
  static const double kAirAccel = 1320;
  static const double kJumpBufferTime = 0.18;
  static const double kCoyoteTime = 0.11;
  static const double kComboDuration = 3.25;
  static const double kHurryInterval = 30.0;

  final GameStorage storage;
  final GameAudio audio;
  final void Function(GameSnapshot snapshot) onSnapshot;

  WizardTowerGame({
    required this.storage,
    required this.audio,
    required this.onSnapshot,
  });

  final math.Random _rng = math.Random();
  final Map<String, ui.Image> _sprites = {};

  GamePhase phase = GamePhase.title;
  double _wallTime = 0;
  double _accumulator = 0;

  // Input state (combined keyboard + mobile touch)
  bool _keyLeft = false;
  bool _keyRight = false;
  bool _keyJump = false;
  bool _touchLeft = false;
  bool _touchRight = false;
  bool _touchJump = false;
  double _jumpBuffer = 0;
  bool _jumpHeldLast = false;

  // World & camera
  final List<_Platform> _platforms = [];
  int _highestFloorGenerated = 0;
  double _cameraY = 0;
  bool _scrollStarted = false;
  double _hurryTimer = 0;
  int _speedTier = 1;
  double _shakeTrauma = 0;
  double _speedRingFlash = 0;
  int _realmAnnounced = 0;

  // Scoring
  int score = 0;
  int _floorScore = 0;
  int _comboBonusTotal = 0;
  int highestFloor = 0;
  int bestComboRun = 0;
  bool _isNewRecord = false;
  int _lastRunId = 0;

  // Active combo
  int _comboFloors = 0;
  double _comboTimer = 0;

  // Effects
  final List<_Particle> _particles = [];
  final List<_AmbientMote> _motes = [];
  final List<_FloatingText> _floatingTexts = [];
  final List<_AfterImage> _trail = [];
  _Banner? _banner;

  // Player state
  double _px = kCanvasW / 2;
  double _py = 0;
  double _prevPy = 0;
  double _vx = 0;
  double _vy = 0;
  int _facing = -1; // -1 = original left-facing wand, 1 = mirrored right
  bool _onGround = true;
  double _coyote = kCoyoteTime;
  int _floor = 0;
  bool _isSpinning = false;
  double _spinAngle = 0;
  double _spinDir = 1;
  double _wallBounceCd = 0;
  double _runCycle = 0;
  double _blinkTimer = 2.4;
  double _scaleX = 1;
  double _scaleY = 1;
  double _wandSparkTimer = 0;

  @override
  Color backgroundColor() => const Color(0xFF141122);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final frameNames = ['idle', 'blink', 'run1', 'run2', 'jump', 'fall'];
    for (final name in frameNames) {
      _sprites[name] = await images.load('wizard_$name.png');
    }
    _initAmbientMotes();
    _resetWorld();
    _emitSnapshot();
  }

  // ==========================================================================
  // PUBLIC CONTROLS API (Called by Flutter Touch Controls & Overlays)
  // ==========================================================================
  void setTouchDirection({required bool left, required bool right}) {
    _touchLeft = left;
    _touchRight = right;
  }

  void setTouchJump(bool down) {
    if (down && !_touchJump) {
      _jumpBuffer = kJumpBufferTime;
    }
    _touchJump = down;
  }

  void clearTouchInput() {
    _touchLeft = false;
    _touchRight = false;
    _touchJump = false;
  }

  void triggerAutoJumpIfGrounded() {
    if (phase == GamePhase.playing && _onGround) {
      _jumpBuffer = kJumpBufferTime;
    }
  }

  void startGame() {
    _hapticLight();
    audio.playUiClick();
    _resetWorld();
    phase = GamePhase.playing;
    audio.startBgm();
    _emitSnapshot();
  }

  void pauseGame() {
    if (phase != GamePhase.playing) return;
    audio.playUiClick();
    audio.pauseBgm();
    clearTouchInput();
    phase = GamePhase.paused;
    _emitSnapshot();
  }

  void resumeGame() {
    if (phase != GamePhase.paused) return;
    audio.playUiClick();
    clearTouchInput();
    phase = GamePhase.playing;
    audio.startBgm();
    _emitSnapshot();
  }

  void goToTitle() {
    audio.playUiClick();
    audio.stopBgm();
    clearTouchInput();
    _resetWorld();
    phase = GamePhase.title;
    _emitSnapshot();
  }

  void _hapticLight() {
    if (storage.haptics) HapticFeedback.lightImpact();
  }

  void _hapticMedium() {
    if (storage.haptics) HapticFeedback.mediumImpact();
  }

  void _hapticHeavy() {
    if (storage.haptics) HapticFeedback.heavyImpact();
  }

  void _emitSnapshot() {
    onSnapshot(GameSnapshot(
      phase: phase,
      score: score,
      floor: highestFloor,
      bestComboRun: bestComboRun,
      bestScore: storage.bestScore,
      bestFloor: storage.bestFloor,
      bestCombo: storage.bestCombo,
      isNewRecord: _isNewRecord,
      lastRunId: _lastRunId,
      topRuns: List.unmodifiable(storage.topRuns),
    ));
  }

  // ==========================================================================
  // KEYBOARD SUPPORT (Desktop / Emulator testing)
  // ==========================================================================
  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    final isDown = event is KeyDownEvent || event is KeyRepeatEvent;
    final key = event.logicalKey;

    if (event is KeyDownEvent) {
      if (phase == GamePhase.title &&
          (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter)) {
        startGame();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
        if (phase == GamePhase.playing) {
          pauseGame();
        } else if (phase == GamePhase.paused) {
          resumeGame();
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyR &&
          (phase == GamePhase.playing ||
              phase == GamePhase.paused ||
              phase == GamePhase.gameover)) {
        startGame();
        return KeyEventResult.handled;
      }
    }

    _keyLeft = keysPressed.contains(LogicalKeyboardKey.arrowLeft) ||
        keysPressed.contains(LogicalKeyboardKey.keyA);
    _keyRight = keysPressed.contains(LogicalKeyboardKey.arrowRight) ||
        keysPressed.contains(LogicalKeyboardKey.keyD);

    final jumpNow = keysPressed.contains(LogicalKeyboardKey.space) ||
        keysPressed.contains(LogicalKeyboardKey.arrowUp) ||
        keysPressed.contains(LogicalKeyboardKey.keyW);
    if (jumpNow && !_jumpHeldLast && isDown) {
      _jumpBuffer = kJumpBufferTime;
    }
    _keyJump = jumpNow;
    _jumpHeldLast = jumpNow;

    return KeyEventResult.handled;
  }

  // ==========================================================================
  // WORLD GENERATION
  // ==========================================================================
  void _resetWorld() {
    _platforms.clear();
    _highestFloorGenerated = 0;
    _platforms.add(_createPlatform(0));
    _ensurePlatformsUpTo(30);

    _cameraY = -kCanvasH + 110;
    _scrollStarted = false;
    _hurryTimer = 0;
    _speedTier = 1;
    _shakeTrauma = 0;
    _speedRingFlash = 0;
    _realmAnnounced = 0;

    score = 0;
    _floorScore = 0;
    _comboBonusTotal = 0;
    highestFloor = 0;
    bestComboRun = 0;
    _isNewRecord = false;

    _comboFloors = 0;
    _comboTimer = 0;

    _particles.clear();
    _floatingTexts.clear();
    _trail.clear();
    _banner = null;
    _jumpBuffer = 0;

    _px = kCanvasW / 2;
    _py = 0;
    _prevPy = 0;
    _vx = 0;
    _vy = 0;
    _facing = -1;
    _onGround = true;
    _coyote = kCoyoteTime;
    _floor = 0;
    _isSpinning = false;
    _spinAngle = 0;
    _spinDir = 1;
    _wallBounceCd = 0;
    _runCycle = 0;
    _scaleX = 1;
    _scaleY = 1;
  }

  _Platform _createPlatform(int floorNum) {
    final y = -floorNum * kFloorGap;
    final realm = getRealmForFloor(floorNum);

    if (floorNum == 0 || floorNum % 50 == 0) {
      return _Platform(
        floor: floorNum,
        x: kShaftLeft,
        y: y,
        w: kShaftW,
        h: kPlatH,
        milestone: floorNum > 0,
        realm: realm,
        plaque: floorNum > 0 ? '$floorNum' : null,
      );
    }

    final diff = math.min(1.0, floorNum / 220.0);
    final minW = (145 - diff * 45).round();
    final maxW = (235 - diff * 85).round();
    final w = minW + _rng.nextDouble() * (maxW - minW);

    final prev = _platforms.isNotEmpty ? _platforms.last : null;
    final minX = kShaftLeft + 8;
    final maxX = kShaftRight - w - 8;
    double x;

    if (prev != null && prev.w < kShaftW) {
      final prevCenter = prev.x + prev.w * 0.5;
      const maxShift = 245.0;
      final lo = math.max(minX, prevCenter - maxShift - w * 0.5);
      final hi = math.min(maxX, prevCenter + maxShift - w * 0.5);
      x = lo;
      for (var tries = 0; tries < 5; tries++) {
        x = lo + _rng.nextDouble() * math.max(1.0, hi - lo);
        final newCenter = x + w * 0.5;
        if ((newCenter - prevCenter).abs() > 70) break;
      }
    } else {
      x = minX + _rng.nextDouble() * math.max(1.0, maxX - minX);
    }

    return _Platform(
      floor: floorNum,
      x: x.roundToDouble(),
      y: y,
      w: w.roundToDouble(),
      h: kPlatH,
      milestone: false,
      realm: realm,
      plaque: floorNum % 10 == 0 ? '$floorNum' : null,
    );
  }

  void _ensurePlatformsUpTo(int targetFloor) {
    while (_highestFloorGenerated < targetFloor) {
      _highestFloorGenerated++;
      _platforms.add(_createPlatform(_highestFloorGenerated));
    }
  }

  void _initAmbientMotes() {
    _motes.clear();
    for (var i = 0; i < 34; i++) {
      _motes.add(_AmbientMote(
        x: kShaftLeft + _rng.nextDouble() * kShaftW,
        y: _rng.nextDouble() * kCanvasH,
        size: 2 + _rng.nextInt(3).toDouble(),
        vx: (_rng.nextDouble() - 0.5) * 18,
        vy: 14 + _rng.nextDouble() * 24,
        phase: _rng.nextDouble() * math.pi * 2,
        alpha: 0.25 + _rng.nextDouble() * 0.55,
      ));
    }
  }

  void _spawnParticles(
    double x,
    double y,
    int count, {
    required List<Color> colors,
    double speedMin = 40,
    double speedMax = 190,
    double angleMin = 0,
    double angleMax = math.pi * 2,
    double gravity = 380,
    double lifeMin = 0.25,
    double lifeMax = 0.65,
    double sizeMin = 3,
    double sizeMax = 6,
    bool star = false,
  }) {
    for (var i = 0; i < count; i++) {
      if (_particles.length > 220) _particles.removeAt(0);
      final ang = angleMin + _rng.nextDouble() * (angleMax - angleMin);
      final spd = speedMin + _rng.nextDouble() * (speedMax - speedMin);
      _particles.add(_Particle(
        x: x,
        y: y,
        vx: math.cos(ang) * spd,
        vy: math.sin(ang) * spd,
        g: gravity,
        life: lifeMin + _rng.nextDouble() * (lifeMax - lifeMin),
        maxLife: lifeMax,
        size: sizeMin + _rng.nextDouble() * (sizeMax - sizeMin),
        color: colors[_rng.nextInt(colors.length)],
        star: star,
      ));
    }
  }

  void _showBanner(String text, String subtext, Color color, double duration) {
    _banner = _Banner(
      text: text,
      subtext: subtext,
      color: color,
      duration: duration,
    );
  }

  void _finishCombo() {
    if (_comboFloors >= 4) {
      final bonus = _comboFloors * _comboFloors;
      _comboBonusTotal += bonus;
      score = _floorScore + _comboBonusTotal;
      if (_comboFloors > bestComboRun) bestComboRun = _comboFloors;

      final callout = getComboCallout(_comboFloors);
      _showBanner(
        callout.text,
        '$_comboFloors FLOORS  +$bonus PTS',
        callout.color,
        1.75,
      );
      _shakeTrauma = math.min(1.0, _shakeTrauma + 0.35);
      _hapticHeavy();
      audio.playComboBank();

      _spawnParticles(
        _px,
        _py - 45,
        26,
        colors: [callout.color, const Color(0xFFFFE17D), Colors.white, const Color(0xFFFF6B6B)],
        speedMin: 90,
        speedMax: 290,
        gravity: 340,
        lifeMin: 0.45,
        lifeMax: 0.9,
        sizeMin: 4,
        sizeMax: 7,
        star: true,
      );
    } else if (_comboFloors > bestComboRun) {
      bestComboRun = _comboFloors;
    }
    _comboFloors = 0;
    _comboTimer = 0;
  }

  void _triggerGameOver() {
    if (phase == GamePhase.gameover) return;
    if (_comboFloors >= 4) _finishCombo();
    phase = GamePhase.gameover;
    clearTouchInput();
    audio.stopBgm();
    audio.playGameOver();
    _hapticHeavy();

    _isNewRecord = score > storage.bestScore && score > 0;
    if (score > storage.bestScore) storage.bestScore = score;
    if (highestFloor > storage.bestFloor) storage.bestFloor = highestFloor;
    if (bestComboRun > storage.bestCombo) storage.bestCombo = bestComboRun;

    _lastRunId = DateTime.now().millisecondsSinceEpoch;
    if (score > 0 || highestFloor > 0) {
      storage.topRuns.add(RunEntry(
        id: _lastRunId,
        score: score,
        floor: highestFloor,
        combo: bestComboRun,
      ));
      storage.topRuns.sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : b.floor.compareTo(a.floor);
      });
      if (storage.topRuns.length > 5) {
        storage.topRuns = storage.topRuns.sublist(0, 5);
      }
    }
    storage.save();
    _emitSnapshot();
  }

  // ==========================================================================
  // UPDATE LOOP (Fixed 120Hz physics + wall-clock visual effects)
  // ==========================================================================
  @override
  void update(double dt) {
    super.update(dt);
    final rawDt = dt.clamp(0.0, 0.05);
    _wallTime += rawDt;

    if (phase == GamePhase.playing) {
      _accumulator += rawDt;
      while (_accumulator >= kFixedDt) {
        _stepPhysics(kFixedDt);
        _accumulator -= kFixedDt;
        if (phase != GamePhase.playing) {
          _accumulator = 0;
          break;
        }
      }
      _updateVisuals(rawDt);
    } else if (phase == GamePhase.title) {
      _updateVisuals(rawDt);
      _cameraY = -kCanvasH + 110 - math.sin(_wallTime * 0.45) * 35;
    } else {
      _updateVisuals(rawDt);
    }
  }

  void _stepPhysics(double dt) {
    _prevPy = _py;

    if (_jumpBuffer > 0) _jumpBuffer = math.max(0.0, _jumpBuffer - dt);
    if (_wallBounceCd > 0) _wallBounceCd = math.max(0.0, _wallBounceCd - dt);
    if (_onGround) {
      _coyote = kCoyoteTime;
    } else if (_coyote > 0) {
      _coyote = math.max(0.0, _coyote - dt);
    }

    final ease = 1 - math.exp(-18 * dt);
    _scaleX += (1 - _scaleX) * ease;
    _scaleY += (1 - _scaleY) * ease;

    final realm = getRealmForFloor(_floor);
    final left = _keyLeft || _touchLeft;
    final right = _keyRight || _touchRight;
    final moveDir = (right ? 1 : 0) - (left ? 1 : 0);

    if (moveDir != 0) {
      _facing = moveDir > 0 ? 1 : -1;
      final reversing = _vx != 0 && _vx.sign != moveDir.toDouble();
      final accel = _onGround ? (reversing ? kTurnAccel : kGroundAccel) : kAirAccel;
      _vx += moveDir * accel * dt;
      final maxV = _onGround ? kMaxRunVx : kMaxAirVx;
      if (_vx.abs() > maxV) {
        final target = _vx.sign * maxV;
        _vx += (target - _vx) * (1 - math.exp(-8 * dt));
      }
    } else {
      final fric = _onGround ? realm.friction : 220.0;
      if (_vx.abs() <= fric * dt) {
        _vx = 0;
      } else {
        _vx -= _vx.sign * fric * dt;
      }
    }

    // Buffered Jump / Super-Jump
    if (_jumpBuffer > 0 && (_onGround || _coyote > 0)) {
      final speedRatio = math.min(1.0, _vx.abs() / kMaxRunVx);
      final jumpPower = kBaseJumpVy + kSpeedJumpBonus * math.pow(speedRatio, 1.32);
      final isSuper = speedRatio >= 0.72;

      _vy = -jumpPower;
      _onGround = false;
      _coyote = 0;
      _jumpBuffer = 0;
      _scaleX = isSuper ? 0.78 : 0.85;
      _scaleY = isSuper ? 1.26 : 1.18;

      if (isSuper) {
        _isSpinning = true;
        _spinDir = _vx >= 0 ? 1 : -1;
        _spinAngle = 0;
        _hapticMedium();
        audio.playJump(isSuper: true);
        _spawnParticles(
          _px,
          _py - 6,
          14,
          colors: const [Color(0xFFFFE17D), Color(0xFF7CE6FF), Colors.white, Color(0xFFFF8A5C)],
          speedMin: 60,
          speedMax: 210,
          angleMin: math.pi * 0.1,
          angleMax: math.pi * 0.9,
          gravity: 220,
          lifeMin: 0.25,
          lifeMax: 0.55,
          star: true,
        );
      } else {
        _isSpinning = false;
        _spinAngle = 0;
        if (!storage.autoJump) _hapticLight();
        audio.playJump(isSuper: false);
        _spawnParticles(
          _px,
          _py - 2,
          6,
          colors: [realm.platTop, const Color(0xFFE8E3D5)],
          speedMin: 25,
          speedMax: 95,
          angleMin: math.pi * 1.1,
          angleMax: math.pi * 1.9,
          gravity: 340,
          lifeMin: 0.18,
          lifeMax: 0.35,
          sizeMin: 2,
          sizeMax: 4,
        );
      }
    }

    // Variable jump height cut when tapping jump lightly
    final holdingJump = _keyJump || _touchJump;
    if (!holdingJump && !storage.autoJump && !_onGround && _vy < -280 && !_isSpinning) {
      _vy += kGravity * 0.75 * dt;
    }

    // Integrate
    _vy = math.min(1180.0, _vy + kGravity * dt);
    _px += _vx * dt;
    _py += _vy * dt;

    if (_isSpinning) {
      _spinAngle += _spinDir * 14.5 * dt;
      if (_vy > 190) {
        final rem = ((_spinAngle % (math.pi * 2)) + math.pi * 2) % (math.pi * 2);
        if (rem < 0.35 || rem > math.pi * 2 - 0.35) {
          _isSpinning = false;
          _spinAngle = 0;
        }
      }
    }

    // Iconic wall rebound!
    const wallHalf = 22.0;
    const halfHit = kHitW * 0.5;
    if (_px - wallHalf < kShaftLeft) {
      _px = kShaftLeft + wallHalf;
      if (_vx < -95 && _wallBounceCd <= 0) {
        final impact = _vx.abs();
        _vx = math.min(kMaxAirVx, impact * 1.07 + 30);
        _facing = 1;
        _wallBounceCd = 0.11;
        if (!_onGround) {
          if (_vy > -620 && _vy < 260) {
            _vy = math.min(_vy, -360) -
                kWallBounceBonusVy * math.min(1.2, impact / kMaxRunVx);
          }
          if (impact >= 210) {
            _isSpinning = true;
            _spinDir = 1;
          }
          _scaleX = 0.76;
          _scaleY = 1.24;
          _shakeTrauma = math.min(1.0, _shakeTrauma + 0.18);
          _hapticMedium();
          audio.playWallBounce();
          _spawnParticles(
            kShaftLeft + 2,
            _py - 36,
            12,
            colors: [const Color(0xFFFFE17D), Colors.white, realm.accent],
            speedMin: 80,
            speedMax: 240,
            angleMin: -math.pi * 0.42,
            angleMax: math.pi * 0.42,
            gravity: 320,
            lifeMin: 0.22,
            lifeMax: 0.45,
            star: true,
          );
        }
      } else if (_vx < 0) {
        _vx = 0;
      }
    } else if (_px + wallHalf > kShaftRight) {
      _px = kShaftRight - wallHalf;
      if (_vx > 95 && _wallBounceCd <= 0) {
        final impact = _vx.abs();
        _vx = -math.min(kMaxAirVx, impact * 1.07 + 30);
        _facing = -1;
        _wallBounceCd = 0.11;
        if (!_onGround) {
          if (_vy > -620 && _vy < 260) {
            _vy = math.min(_vy, -360) -
                kWallBounceBonusVy * math.min(1.2, impact / kMaxRunVx);
          }
          if (impact >= 210) {
            _isSpinning = true;
            _spinDir = -1;
          }
          _scaleX = 0.76;
          _scaleY = 1.24;
          _shakeTrauma = math.min(1.0, _shakeTrauma + 0.18);
          _hapticMedium();
          audio.playWallBounce();
          _spawnParticles(
            kShaftRight - 2,
            _py - 36,
            12,
            colors: [const Color(0xFFFFE17D), Colors.white, realm.accent],
            speedMin: 80,
            speedMax: 240,
            angleMin: math.pi * 0.58,
            angleMax: math.pi * 1.42,
            gravity: 320,
            lifeMin: 0.22,
            lifeMax: 0.45,
            star: true,
          );
        }
      } else if (_vx > 0) {
        _vx = 0;
      }
    }

    // Swept one-way platform collision
    final wasOnGround = _onGround;
    _onGround = false;

    if (_vy >= 0) {
      final pLeft = _px - halfHit;
      final pRight = _px + halfHit;
      for (final plat in _platforms) {
        if (pRight < plat.x + 2 || pLeft > plat.x + plat.w - 2) continue;
        if (_prevPy <= plat.y + 8 && _py >= plat.y) {
          _py = plat.y;
          _vy = 0;
          _onGround = true;
          _isSpinning = false;
          _spinAngle = 0;
          if (!wasOnGround) {
            _onLandOnPlatform(plat);
          } else {
            _floor = plat.floor;
          }
          break;
        }
      }
    }

    if (_onGround && _vx.abs() > 25) {
      _runCycle += _vx.abs() * dt * 0.032;
    } else {
      _runCycle = 0;
    }

    // Wand sparkles & flip afterimages
    if (_isSpinning || _comboFloors >= 2) {
      _wandSparkTimer -= dt;
      if (_wandSparkTimer <= 0) {
        _wandSparkTimer = _isSpinning ? 0.025 : 0.065;
        final tipOffsetX = _facing < 0 ? -28.0 : 28.0;
        _spawnParticles(
          _px + tipOffsetX,
          _py - 48,
          1,
          colors: _comboFloors >= 10
              ? const [Color(0xFFFF7EF2), Color(0xFF7CE6FF), Color(0xFFFFE17D)]
              : const [Color(0xFFFFE17D), Colors.white, Color(0xFFF5B83D)],
          speedMin: 12,
          speedMax: 48,
          gravity: 40,
          lifeMin: 0.25,
          lifeMax: 0.45,
          sizeMin: 3,
          sizeMax: 5,
          star: true,
        );
      }
      if (_isSpinning) {
        final frame = _sprites[_chooseWizardFrame()];
        if (frame != null) {
          _trail.add(_AfterImage(
            x: _px,
            y: _py - kDrawH * 0.5,
            rot: _spinAngle,
            alpha: 0.42,
            image: frame,
            flip: _facing > 0,
          ));
          if (_trail.length > 7) _trail.removeAt(0);
        }
      }
    }

    for (var i = _trail.length - 1; i >= 0; i--) {
      _trail[i].alpha -= dt * 2.1;
      if (_trail[i].alpha <= 0) _trail.removeAt(i);
    }

    // Combo decay
    if (_comboFloors > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) _finishCombo();
    }

    // Rising tower camera & Hurry-Up clock
    if (highestFloor >= 5 && !_scrollStarted) {
      _scrollStarted = true;
      _hurryTimer = 0;
    }

    if (_scrollStarted) {
      _hurryTimer += dt;
      if (_hurryTimer >= kHurryInterval) {
        _hurryTimer -= kHurryInterval;
        if (_speedTier < 5) {
          _speedTier++;
          _speedRingFlash = 1.0;
          _shakeTrauma = math.min(1.0, _shakeTrauma + 0.32);
          _showBanner('HURRY UP!', 'TOWER SPEED LEVEL $_speedTier', const Color(0xFFFF6659), 1.85);
          _hapticMedium();
          audio.playHurryUp();
          audio.setTempoScale(1.0 + (_speedTier - 1) * 0.09);
        } else {
          _speedRingFlash = 1.0;
          _showBanner('MAX SPEED!', "DON'T LOOK DOWN!", const Color(0xFFFF5983), 1.5);
          audio.playHurryUp();
        }
      }
      const scrollSpeeds = [0.0, 62.0, 94.0, 130.0, 170.0, 212.0];
      _cameraY -= scrollSpeeds[_speedTier] * dt;
    }

    final desiredCamY = _py - kCanvasH * 0.44;
    if (desiredCamY < _cameraY) {
      final rate = _py < _cameraY + 120 ? 11.5 : 6.2;
      _cameraY += (desiredCamY - _cameraY) * (1 - math.exp(-rate * dt));
    }

    final topVisibleFloor = ((-_cameraY + 260) / kFloorGap).ceil() + 12;
    _ensurePlatformsUpTo(topVisibleFloor);

    final pruneY = _cameraY + kCanvasH + 180;
    while (_platforms.isNotEmpty && _platforms.first.y > pruneY) {
      _platforms.removeAt(0);
    }

    if (_py - kHitH > _cameraY + kCanvasH + 24) {
      _triggerGameOver();
    }
  }

  void _onLandOnPlatform(_Platform plat) {
    final prevFloor = _floor;
    final jumped = plat.floor - prevFloor;
    _floor = plat.floor;
    _scaleX = 1.18;
    _scaleY = 0.84;

    if (plat.floor > highestFloor) {
      highestFloor = plat.floor;
      _floorScore = highestFloor * 10;
      score = _floorScore + _comboBonusTotal;

      final realmIdx = highestFloor ~/ 50;
      if (realmIdx > _realmAnnounced) {
        _realmAnnounced = realmIdx;
        final newRealm = getRealmForFloor(highestFloor);
        _showBanner('FLOOR ${realmIdx * 50}!', newRealm.name, newRealm.accent, 2.2);
        _hapticHeavy();
        audio.playMilestone();
        _spawnParticles(
          _px,
          _py - 30,
          30,
          colors: [newRealm.accent, const Color(0xFFFFE17D), Colors.white],
          speedMin: 80,
          speedMax: 290,
          gravity: 260,
          lifeMin: 0.5,
          lifeMax: 1.0,
          sizeMin: 4,
          sizeMax: 7,
          star: true,
        );
      }
    }

    if (jumped >= 2) {
      _comboFloors += jumped;
      _comboTimer = kComboDuration;
      _floatingTexts.add(_FloatingText(
        x: _px,
        y: _py - 76,
        vy: -68,
        life: 1.05,
        maxLife: 1.05,
        size: jumped >= 3 ? 16 : 13,
        text: '+$jumped FL!',
        color: _comboFloors >= 10 ? const Color(0xFFFFE17D) : const Color(0xFF7CE6FF),
      ));
      _spawnParticles(
        _px,
        _py - 2,
        10 + jumped * 3,
        colors: [const Color(0xFFFFE17D), plat.realm.accent, Colors.white],
        speedMin: 45,
        speedMax: 165,
        angleMin: math.pi * 1.08,
        angleMax: math.pi * 1.92,
        gravity: 340,
        lifeMin: 0.25,
        lifeMax: 0.5,
        star: true,
      );
    } else if (_comboFloors >= 4) {
      _finishCombo();
    } else {
      _comboFloors = 0;
      _comboTimer = 0;
    }

    audio.playLand(floorsJumped: jumped);
    if (storage.autoJump && phase == GamePhase.playing) {
      _jumpBuffer = kJumpBufferTime;
    }
  }

  void _updateVisuals(double dt) {
    _blinkTimer -= dt;
    if (_blinkTimer <= -0.14) {
      _blinkTimer = 2.2 + _rng.nextDouble() * 2.8;
    }
    if (_shakeTrauma > 0) _shakeTrauma = math.max(0.0, _shakeTrauma - 2.2 * dt);
    if (_speedRingFlash > 0) _speedRingFlash = math.max(0.0, _speedRingFlash - 1.8 * dt);

    if (_banner != null) {
      _banner!.timer -= dt;
      if (_banner!.timer <= 0) _banner = null;
    }

    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.vy += p.g * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (p.life <= 0) _particles.removeAt(i);
    }

    for (var i = _floatingTexts.length - 1; i >= 0; i--) {
      final f = _floatingTexts[i];
      f.y += f.vy * dt;
      f.vy *= math.exp(-3.5 * dt);
      f.life -= dt;
      if (f.life <= 0) _floatingTexts.removeAt(i);
    }

    final realm = getRealmForFloor(highestFloor);
    for (final m in _motes) {
      if (realm.style == RealmStyle.ember) {
        m.y -= m.vy * 1.4 * dt;
        m.x += math.sin(_wallTime * 2.6 + m.phase) * 22 * dt;
        if (m.y < -8) {
          m.y = kCanvasH + 8;
          m.x = kShaftLeft + _rng.nextDouble() * kShaftW;
        }
      } else if (realm.style == RealmStyle.ice) {
        m.y += m.vy * 1.5 * dt;
        m.x += math.sin(_wallTime * 1.9 + m.phase) * 28 * dt;
        if (m.y > kCanvasH + 8) {
          m.y = -8;
          m.x = kShaftLeft + _rng.nextDouble() * kShaftW;
        }
      } else {
        m.y += math.sin(_wallTime * 1.1 + m.phase) * 10 * dt;
        m.x += m.vx * 0.4 * dt;
        if (m.x < kShaftLeft) m.x = kShaftRight;
        if (m.x > kShaftRight) m.x = kShaftLeft;
      }
    }
  }

  String _chooseWizardFrame() {
    if (!_onGround) return _vy < 45 ? 'jump' : 'fall';
    if (_vx.abs() > 28) return (_runCycle.floor() % 2 == 0) ? 'run1' : 'run2';
    return _blinkTimer <= 0 ? 'blink' : 'idle';
  }

  // ==========================================================================
  // RENDERING (Scaled cleanly to any mobile viewport with crisp pixel art!)
  // ==========================================================================
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final scale = math.min(size.x / kCanvasW, size.y / kCanvasH);
    final offsetX = (size.x - kCanvasW * scale) * 0.5;
    final offsetY = (size.y - kCanvasH * scale) * 0.5;

    final realm = getRealmForFloor(highestFloor);

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale, scale);
    canvas.clipRect(const Rect.fromLTWH(0, 0, kCanvasW, kCanvasH));

    // Trauma screen shake
    if (_shakeTrauma > 0) {
      final mag = _shakeTrauma * _shakeTrauma * 9;
      canvas.translate(
        math.sin(_wallTime * 68) * mag,
        math.cos(_wallTime * 54) * mag * 0.8,
      );
    }

    _drawBackground(canvas, realm);
    _drawAmbientMotes(canvas, realm);

    for (final plat in _platforms) {
      final sy = plat.y - _cameraY;
      if (sy < -40 || sy > kCanvasH + 40) continue;
      _drawPlatform(canvas, plat, sy);
    }

    _drawWizard(canvas);
    _drawParticles(canvas);
    _drawFloatingTexts(canvas);
    _drawTowerWalls(canvas, realm);

    if (phase == GamePhase.playing || phase == GamePhase.paused) {
      _drawHud(canvas, realm);
    }
    if (_banner != null && (phase == GamePhase.playing || phase == GamePhase.paused)) {
      _drawBanner(canvas);
    }

    canvas.restore();
  }

  void _drawBackground(Canvas canvas, TowerRealm realm) {
    final rect = const Rect.fromLTWH(kShaftLeft, 0, kShaftW, kCanvasH);
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        const Offset(0, kCanvasH),
        [realm.bgTop, realm.bgBottom],
      );
    canvas.drawRect(rect, paint);

    final paraY = -(_cameraY * 0.35);
    const blockH = 180.0;
    final startRow = (-paraY / blockH).floor() - 1;
    final endRow = startRow + (kCanvasH / blockH).ceil() + 3;

    final shadow = Paint()..color = const Color(0x38000000);
    canvas.drawRect(const Rect.fromLTWH(kShaftLeft, 0, 22, kCanvasH), shadow);
    canvas.drawRect(const Rect.fromLTWH(kShaftRight - 22, 0, 22, kCanvasH), shadow);

    final linePaint = Paint()..color = const Color(0x09FFFFFF);
    final winFrame = Paint()..color = const Color(0x57000000);
    final winGlass = Paint()
      ..color = realm.style == RealmStyle.ember
          ? const Color(0x24FF6E30)
          : const Color(0x1696C8FF);
    final mullion = Paint()..color = const Color(0x800A0A14);

    for (var row = startRow; row <= endRow; row++) {
      final sy = row * blockH + paraY;
      canvas.drawRect(Rect.fromLTWH(kShaftLeft + 16, sy, kShaftW - 32, 2), linePaint);

      if (row.abs() % 2 == 0) {
        const wx = kCanvasW / 2 - 42;
        final wy = sy + 24;
        const ww = 84.0;
        const wh = 112.0;
        canvas.drawRect(Rect.fromLTWH(wx - 6, wy + 18, ww + 12, wh - 12), winFrame);
        canvas.drawCircle(Offset(kCanvasW / 2, wy + 22), ww / 2 + 6, winFrame);
        canvas.drawRect(Rect.fromLTWH(wx, wy + 20, ww, wh - 20), winGlass);
        canvas.drawCircle(Offset(kCanvasW / 2, wy + 22), ww / 2, winGlass);
        canvas.drawRect(Rect.fromLTWH(kCanvasW / 2 - 3, wy - 18, 6, wh + 18), mullion);
        canvas.drawRect(Rect.fromLTWH(wx, wy + 52, ww, 5), mullion);
      }
    }

    if (realm.style == RealmStyle.star || realm.style == RealmStyle.prism) {
      for (var i = 0; i < 22; i++) {
        final sx = kShaftLeft + ((i * 73) % (kShaftW.toInt() - 20)) + 10;
        final sy = ((i * 97 + (paraY * 0.4).floor()) % kCanvasH.toInt() + kCanvasH.toInt()) %
            kCanvasH.toInt();
        final tw = 0.35 + 0.65 * math.sin(_wallTime * 2.5 + i).abs();
        canvas.drawRect(
          Rect.fromLTWH(sx, sy.toDouble(), 3, 3),
          Paint()..color = const Color(0xFFFFF5C8).withValues(alpha: tw),
        );
      }
    }
  }

  void _drawAmbientMotes(Canvas canvas, TowerRealm realm) {
    for (final m in _motes) {
      Color c;
      if (realm.style == RealmStyle.ice) {
        c = Color.fromRGBO(220, 246, 255, (m.alpha + 0.15).clamp(0, 1));
      } else if (realm.style == RealmStyle.ember) {
        c = Color.fromRGBO(255, 134, 64, (m.alpha + 0.15).clamp(0, 1));
      } else if (realm.style == RealmStyle.star) {
        c = Color.fromRGBO(214, 224, 255, (m.alpha + 0.1).clamp(0, 1));
      } else if (realm.style == RealmStyle.prism) {
        c = HSVColor.fromAHSV((m.alpha + 0.1).clamp(0, 1), (_wallTime * 60 + m.phase * 60) % 360, 0.85, 1).toColor();
      } else {
        c = Color.fromRGBO(255, 232, 166, m.alpha);
      }
      canvas.drawRect(Rect.fromLTWH(m.x, m.y, m.size, m.size), Paint()..color = c);
    }
  }

  void _drawTowerWalls(Canvas canvas, TowerRealm realm) {
    const brickH = 24.0;
    final scrollOff = ((-_cameraY) % (brickH * 2) + brickH * 2) % (brickH * 2);
    final mortarPaint = Paint()..color = realm.mortar;
    final wallAPaint = Paint()..color = realm.wallA;
    final wallBPaint = Paint()..color = realm.wallB;
    final bevelPaint = Paint()..color = const Color(0x14FFFFFF);
    final trimPaint = Paint()..color = realm.wallTrim;
    final edgeLine = Paint()..color = const Color(0xFF100E18);

    for (final side in [0, 1]) {
      final wx = side == 0 ? 0.0 : kShaftRight;
      canvas.drawRect(Rect.fromLTWH(wx, 0, kWallW, kCanvasH), mortarPaint);

      for (var row = -2; row < (kCanvasH / brickH).ceil() + 2; row++) {
        final by = row * brickH + scrollOff - brickH * 2;
        final stagger = ((row % 2) + 2) % 2 == 0;
        canvas.drawRect(Rect.fromLTWH(wx + 2, by + 2, 28, brickH - 3), stagger ? wallAPaint : wallBPaint);
        canvas.drawRect(Rect.fromLTWH(wx + 32, by + 2, 30, brickH - 3), stagger ? wallBPaint : wallAPaint);
        canvas.drawRect(Rect.fromLTWH(wx + 2, by + 2, 28, 2), bevelPaint);
        canvas.drawRect(Rect.fromLTWH(wx + 32, by + 2, 30, 2), bevelPaint);
      }

      canvas.drawRect(
        Rect.fromLTWH(side == 0 ? kWallW - 6 : kShaftRight, 0, 4, kCanvasH),
        trimPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(side == 0 ? kWallW - 2 : kShaftRight + 4, 0, 2, kCanvasH),
        edgeLine,
      );
    }

    // Flickering wall torches every 3 floors
    const spacing = kFloorGap * 3;
    final firstIdx = ((_cameraY - 120) / spacing).floor();
    final lastIdx = ((_cameraY + kCanvasH + 120) / spacing).ceil();

    for (var idx = firstIdx; idx <= lastIdx; idx++) {
      final sy = idx * spacing - _cameraY;
      final flick = math.sin(_wallTime * 16 + idx * 3.1) * 1.5;

      for (final side in [0, 1]) {
        final tx = side == 0 ? kShaftLeft + 6 : kShaftRight - 14;
        final gx = side == 0 ? kShaftLeft + 10 : kShaftRight - 10;
        final glowR = 46 + flick * 3 + (_comboFloors >= 2 ? 12 : 0);

        final glowPaint = Paint()
          ..shader = ui.Gradient.radial(
            Offset(gx, sy - 6),
            glowR,
            realm.style == RealmStyle.ice
                ? [const Color(0x5282E8FF), const Color(0x0082E8FF)]
                : [const Color(0x57FFBE4E), const Color(0x00FF821E)],
          );
        canvas.drawCircle(Offset(gx, sy - 6), glowR, glowPaint);

        canvas.drawRect(Rect.fromLTWH(tx, sy, 8, 12), Paint()..color = const Color(0xFF24222E));
        canvas.drawRect(Rect.fromLTWH(tx + 2, sy - 4, 4, 10), Paint()..color = const Color(0xFF7C522C));
        canvas.drawRect(
          Rect.fromLTWH(tx + 1, sy - 11 - flick, 6, 8 + flick),
          Paint()..color = realm.style == RealmStyle.ice ? const Color(0xFF54C6FF) : const Color(0xFFFF6A26),
        );
        canvas.drawRect(
          Rect.fromLTWH(tx + 2, sy - 9, 4, 5),
          Paint()..color = realm.style == RealmStyle.ice ? const Color(0xFFE0FBFF) : const Color(0xFFFFE875),
        );
      }
    }
  }

  void _drawPlatform(Canvas canvas, _Platform plat, double sy) {
    final realm = plat.realm;
    canvas.drawRect(
      Rect.fromLTWH(plat.x + 3, sy + plat.h, plat.w - 2, 5),
      Paint()..color = const Color(0x61000000),
    );
    canvas.drawRect(Rect.fromLTWH(plat.x, sy, plat.w, plat.h), Paint()..color = realm.platEdge);

    var bodyCol = realm.platBody;
    var topCol = realm.platTop;
    if (realm.style == RealmStyle.prism) {
      final hue = (plat.floor * 19 + _wallTime * 35) % 360;
      bodyCol = HSVColor.fromAHSV(1, hue, 0.62, 0.8).toColor();
      topCol = HSVColor.fromAHSV(1, (hue + 28) % 360, 0.82, 0.98).toColor();
    }

    canvas.drawRect(Rect.fromLTWH(plat.x + 2, sy + 2, plat.w - 4, plat.h - 4), Paint()..color = bodyCol);
    canvas.drawRect(
      Rect.fromLTWH(plat.x + 2, sy + 2, plat.w - 4, 6),
      Paint()..color = plat.milestone ? const Color(0xFFFFE17D) : topCol,
    );

    final div = Paint()..color = const Color(0x40000000);
    for (var bx = plat.x + 24; bx < plat.x + plat.w - 8; bx += 24) {
      canvas.drawRect(Rect.fromLTWH(bx, sy + 8, 2, plat.h - 10), div);
    }

    if (realm.style == RealmStyle.ice && !plat.milestone) {
      for (var ix = plat.x + 10; ix < plat.x + plat.w - 12; ix += 26) {
        final len = 4 + ((ix.toInt() + plat.floor * 7) % 6).toDouble();
        canvas.drawRect(Rect.fromLTWH(ix, sy + plat.h, 4, len), Paint()..color = const Color(0xFFB8F2FF));
        canvas.drawRect(Rect.fromLTWH(ix + 1, sy + plat.h, 2, math.max(2, len - 2)), Paint()..color = Colors.white);
      }
    } else if (realm.style == RealmStyle.stone && !plat.milestone) {
      final moss = Paint()..color = const Color(0xFF529152);
      for (var mx = plat.x + 8; mx < plat.x + plat.w - 16; mx += 38) {
        canvas.drawRect(Rect.fromLTWH(mx, sy + 2, 8, 3), moss);
        canvas.drawRect(Rect.fromLTWH(mx + 2, sy + 5, 4, 2), moss);
      }
    } else if (realm.style == RealmStyle.ember && !plat.milestone) {
      final lava = Paint()..color = const Color(0xFFFF5522);
      for (var ex = plat.x + 14; ex < plat.x + plat.w - 18; ex += 34) {
        canvas.drawRect(Rect.fromLTWH(ex, sy + 9, 10, 2), lava);
      }
    }

    if (plat.milestone) {
      canvas.drawRect(
        Rect.fromLTWH(plat.x + 6, sy + 9, plat.w - 12, 5),
        Paint()..color = const Color(0xFFB82828),
      );
      final gold = Paint()..color = const Color(0xFFFFE17D);
      for (var gx = plat.x + 14; gx < plat.x + plat.w - 14; gx += 28) {
        canvas.drawRect(Rect.fromLTWH(gx, sy + 10, 6, 3), gold);
      }
    }

    if (plat.plaque != null) {
      final label = plat.milestone ? 'FLOOR ${plat.plaque}' : plat.plaque!;
      final pw = plat.milestone ? 92.0 : 38.0;
      final px = plat.x + plat.w * 0.5 - pw * 0.5;
      final py = sy + 1;
      canvas.drawRect(Rect.fromLTWH(px, py, pw, 16), Paint()..color = const Color(0xFF181524));
      canvas.drawRect(
        Rect.fromLTWH(px + 1, py + 1, pw - 2, 14),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = plat.milestone ? const Color(0xFFFFE17D) : const Color(0xFFA09AB8),
      );
      _drawText(
        canvas,
        label,
        Offset(px + pw / 2, py + 8),
        color: plat.milestone ? const Color(0xFFFFE17D) : Colors.white,
        fontSize: 10,
        center: true,
      );
    }
  }

  void _drawWizard(Canvas canvas) {
    final frameName = _chooseWizardFrame();
    final img = _sprites[frameName];
    if (img == null) return;

    final pixelPaint = Paint()..filterQuality = FilterQuality.none;
    const src = Rect.fromLTWH(0, 0, kSpriteW, kSpriteH);

    // Flip afterimages
    for (final t in _trail) {
      canvas.save();
      canvas.translate(t.x, t.y - _cameraY);
      canvas.rotate(t.rot);
      if (t.flip) canvas.scale(-1, 1);
      canvas.drawImageRect(
        t.image,
        src,
        const Rect.fromLTWH(-kDrawW / 2, -kDrawH / 2, kDrawW, kDrawH),
        Paint()
          ..filterQuality = FilterQuality.none
          ..color = Colors.white.withValues(alpha: t.alpha * 0.45),
      );
      canvas.restore();
    }

    final feetY = _py - _cameraY;
    if (_onGround) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(_px, feetY + 1), width: 40, height: 10),
        Paint()..color = const Color(0x57000000),
      );
    }

    if (_comboFloors >= 2) {
      final auraR = 44 + math.sin(_wallTime * 14) * 5;
      canvas.drawCircle(
        Offset(_px, feetY - 42),
        auraR,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(_px, feetY - 42),
            auraR,
            const [Color(0x52FFE17D), Color(0x00FFE17D)],
          ),
      );
    }

    canvas.save();
    if (_isSpinning) {
      canvas.translate(_px, feetY - kDrawH * 0.5);
      canvas.rotate(_spinAngle);
      canvas.scale((_facing > 0 ? -1 : 1) * _scaleX, _scaleY);
      canvas.drawImageRect(
        img,
        src,
        const Rect.fromLTWH(-kDrawW / 2, -kDrawH / 2, kDrawW, kDrawH),
        pixelPaint,
      );
    } else {
      canvas.translate(_px, feetY);
      canvas.scale((_facing > 0 ? -1 : 1) * _scaleX, _scaleY);
      canvas.drawImageRect(
        img,
        src,
        const Rect.fromLTWH(-kDrawW / 2, -kDrawH, kDrawW, kDrawH),
        pixelPaint,
      );
    }
    canvas.restore();
  }

  void _drawParticles(Canvas canvas) {
    for (final p in _particles) {
      final sy = p.y - _cameraY;
      if (sy < -20 || sy > kCanvasH + 20) continue;
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: alpha);
      if (p.star) {
        canvas.drawRect(Rect.fromLTWH(p.x - p.size / 2, sy - 1, p.size, 2), paint);
        canvas.drawRect(Rect.fromLTWH(p.x - 1, sy - p.size / 2, 2, p.size), paint);
      } else {
        canvas.drawRect(Rect.fromLTWH(p.x - p.size / 2, sy - p.size / 2, p.size, p.size), paint);
      }
    }
  }

  void _drawFloatingTexts(Canvas canvas) {
    for (final f in _floatingTexts) {
      final alpha = (f.life / 0.45).clamp(0.0, 1.0);
      _drawText(
        canvas,
        f.text,
        Offset(f.x, f.y - _cameraY),
        color: f.color.withValues(alpha: alpha),
        fontSize: f.size,
        center: true,
        shadow: true,
      );
    }
  }

  void _drawHud(Canvas canvas, TowerRealm realm) {
    // Top-left Hurry-Up Clock
    const cx = 32.0;
    const cy = 40.0;
    const r = 22.0;

    canvas.save();
    if (_speedRingFlash > 0) {
      canvas.translate(math.sin(_wallTime * 55) * 3 * _speedRingFlash, 0);
    }
    canvas.drawCircle(const Offset(cx, cy), r + 3, Paint()..color = const Color(0xFF1A1426));
    canvas.drawCircle(
      const Offset(cx, cy),
      r - 1,
      Paint()..color = _speedRingFlash > 0.2 ? const Color(0xFFFF6B6B) : const Color(0xFFF5EBD6),
    );
    canvas.drawCircle(
      const Offset(cx, cy),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFF5B83D),
    );

    final angle = -math.pi / 2 + (_hurryTimer / kHurryInterval) * math.pi * 2;
    canvas.drawLine(
      const Offset(cx, cy),
      Offset(cx + math.cos(angle) * (r - 6), cy + math.sin(angle) * (r - 6)),
      Paint()
        ..strokeWidth = 3
        ..color = _scrollStarted ? const Color(0xFFC92A2A) : const Color(0xFF4F4A66),
    );
    canvas.drawCircle(const Offset(cx, cy), 3, Paint()..color = const Color(0xFF1A1426));

    for (var i = 1; i <= 5; i++) {
      canvas.drawRect(
        Rect.fromLTWH(9 + (i - 1) * 10, cy + 28, 7, 5),
        Paint()
          ..color = i <= _speedTier && _scrollStarted
              ? (_speedTier >= 4 ? const Color(0xFFFF5252) : const Color(0xFFFFE17D))
              : const Color(0xFF36314A),
      );
    }
    canvas.restore();

    // Left-side vertical Combo Gauge
    const barX = 18.0;
    const barY = 96.0;
    const barW = 28.0;
    const barH = 160.0;
    canvas.drawRect(
      const Rect.fromLTWH(barX - 3, barY - 3, barW + 6, barH + 6),
      Paint()..color = const Color(0xD90E0C18),
    );
    canvas.drawRect(
      const Rect.fromLTWH(barX - 2, barY - 2, barW + 4, barH + 4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _comboFloors >= 4 ? const Color(0xFFFFE17D) : const Color(0xFF5C537A),
    );

    if (_comboFloors > 0) {
      final frac = (_comboTimer / kComboDuration).clamp(0.0, 1.0);
      final fh = barH * frac;
      final fy = barY + barH - fh;
      canvas.drawRect(
        Rect.fromLTWH(barX, fy, barW, fh),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, barY + barH),
            const Offset(0, barY),
            const [Color(0xFFFF4D4D), Color(0xFFF5B83D), Color(0xFF7CE6FF)],
          ),
      );

      canvas.drawRect(
        const Rect.fromLTWH(6, barY + barH + 10, 52, 26),
        Paint()..color = const Color(0xFF120E1C),
      );
      canvas.drawRect(
        const Rect.fromLTWH(6, barY + barH + 10, 52, 26),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFFFE17D),
      );
      _drawText(
        canvas,
        '+$_comboFloors',
        const Offset(32, barY + barH + 23),
        color: const Color(0xFFFFE17D),
        fontSize: 13,
        center: true,
      );
    }

    // Top Score / Floor / Realm plaque (cleanly spaced away from Flutter top-right buttons)
    const hudX = kShaftLeft + 12;
    const hudY = 10.0;
    canvas.drawRect(
      const Rect.fromLTWH(hudX, hudY, 282, 42),
      Paint()..color = const Color(0xC70E0D18),
    );
    canvas.drawRect(
      const Rect.fromLTWH(hudX, hudY, 282, 42),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x8CF5B83D),
    );
    _drawText(canvas, 'SCORE', const Offset(hudX + 10, hudY + 6), color: const Color(0xFFA9A2C4), fontSize: 9);
    _drawText(canvas, 'FLOOR', const Offset(hudX + 126, hudY + 6), color: const Color(0xFFA9A2C4), fontSize: 9);
    _drawText(canvas, 'REALM', const Offset(hudX + 196, hudY + 6), color: const Color(0xFFA9A2C4), fontSize: 9);

    _drawText(canvas, '$score', const Offset(hudX + 10, hudY + 20), color: const Color(0xFFFFE17D), fontSize: 15);
    _drawText(canvas, '$highestFloor', const Offset(hudX + 126, hudY + 20), color: const Color(0xFF8CE4FF), fontSize: 15);
    _drawText(canvas, realm.shortName, const Offset(hudX + 196, hudY + 22), color: realm.accent, fontSize: 11);
  }

  void _drawBanner(Canvas canvas) {
    final b = _banner!;
    final elapsed = b.duration - b.timer;
    final pop = elapsed < 0.14
        ? 0.55 + (elapsed / 0.14) * 0.55
        : elapsed < 0.24
            ? 1.1 - ((elapsed - 0.14) / 0.1) * 0.1
            : 1.0;
    final alpha = b.timer < 0.35 ? (b.timer / 0.35).clamp(0.0, 1.0) : 1.0;

    canvas.save();
    canvas.translate(kCanvasW / 2, 168);
    canvas.scale(pop, pop);
    _drawText(
      canvas,
      b.text,
      Offset.zero,
      color: b.color.withValues(alpha: alpha),
      fontSize: 34,
      center: true,
      shadow: true,
    );
    if (b.subtext.isNotEmpty) {
      _drawText(
        canvas,
        b.subtext,
        const Offset(0, 32),
        color: Colors.white.withValues(alpha: alpha),
        fontSize: 13,
        center: true,
        shadow: true,
      );
    }
    canvas.restore();
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos, {
    required Color color,
    required double fontSize,
    bool center = false,
    bool shadow = false,
  }) {
    if (shadow) {
      final sp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: const Color(0xFF120A18).withValues(alpha: color.a),
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
            letterSpacing: 1.1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      sp.paint(
        canvas,
        center
            ? Offset(pos.dx - sp.width / 2 + 2.5, pos.dy - sp.height / 2 + 2.5)
            : Offset(pos.dx + 2.5, pos.dy + 2.5),
      );
    }

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
          letterSpacing: 1.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      center ? Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2) : pos,
    );
  }
}
