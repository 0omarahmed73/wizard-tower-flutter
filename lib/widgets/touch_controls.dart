import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/game_storage.dart';

class TouchControlsDock extends StatefulWidget {
  final ControlMode controlMode;
  final bool autoJump;
  final bool enabled;
  final void Function(ControlMode mode) onModeChanged;
  final VoidCallback onToggleAutoJump;
  final void Function({required bool left, required bool right}) onDirection;
  final void Function(bool down) onJump;

  const TouchControlsDock({
    super.key,
    required this.controlMode,
    required this.autoJump,
    required this.enabled,
    required this.onModeChanged,
    required this.onToggleAutoJump,
    required this.onDirection,
    required this.onJump,
  });

  @override
  State<TouchControlsDock> createState() => _TouchControlsDockState();
}

class _TouchControlsDockState extends State<TouchControlsDock> {
  static const double _joySize = 114;
  static const double _joyMaxRadius = 32;
  static const double _joyDeadzone = 0.06;

  Offset _knobOffset = Offset.zero;
  bool _joyActive = false;
  bool _leftActive = false;
  bool _rightActive = false;
  bool _jumpActive = false;
  int? _movePointerId;
  final Set<int> _jumpPointers = {};

  @override
  void didUpdateWidget(covariant TouchControlsDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) {
      _resetAll();
    }
    if (widget.controlMode != oldWidget.controlMode) {
      _resetMove();
    }
  }

  void _resetMove() {
    _movePointerId = null;
    if (_joyActive || _leftActive || _rightActive || _knobOffset != Offset.zero) {
      setState(() {
        _joyActive = false;
        _leftActive = false;
        _rightActive = false;
        _knobOffset = Offset.zero;
      });
    }
    widget.onDirection(left: false, right: false);
  }

  void _resetAll() {
    _resetMove();
    _jumpPointers.clear();
    if (_jumpActive) {
      setState(() => _jumpActive = false);
      widget.onJump(false);
    }
  }

  void _updateJoystick(Offset localPos) {
    const center = Offset(_joySize / 2, _joySize / 2);
    var delta = localPos - center;
    final dist = delta.distance;
    if (dist > _joyMaxRadius) {
      delta = delta * (_joyMaxRadius / dist);
    }
    final normX = delta.dx / _joyMaxRadius;
    final goLeft = normX < -_joyDeadzone;
    final goRight = normX > _joyDeadzone;

    setState(() {
      _knobOffset = delta;
      _leftActive = goLeft;
      _rightActive = goRight;
    });
    widget.onDirection(left: goLeft, right: goRight);
  }

  void _updatePad(Offset localPos, double width) {
    final goLeft = localPos.dx < width * 0.5;
    if (goLeft != _leftActive || !goLeft != _rightActive) {
      setState(() {
        _leftActive = goLeft;
        _rightActive = !goLeft;
      });
      widget.onDirection(left: goLeft, right: !goLeft);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: widget.enabled ? 1.0 : 0.28,
      child: IgnorePointer(
        ignoring: !widget.enabled,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Compact live control mode switcher pills
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ModePill(
                    label: 'JOY',
                    active: widget.controlMode == ControlMode.joy,
                    onTap: () => widget.onModeChanged(ControlMode.joy),
                  ),
                  const SizedBox(width: 8),
                  _ModePill(
                    label: 'PAD',
                    active: widget.controlMode == ControlMode.pad,
                    onTap: () => widget.onModeChanged(ControlMode.pad),
                  ),
                  const SizedBox(width: 8),
                  _ModePill(
                    label: 'AUTO JUMP',
                    active: widget.autoJump,
                    accent: const Color(0xFF6CD4FF),
                    onTap: widget.onToggleAutoJump,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Main tactile controls row
              SizedBox(
                height: _joySize,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (widget.controlMode == ControlMode.joy)
                      _buildJoystick()
                    else
                      Expanded(child: _buildSplitPad()),
                    const SizedBox(width: 14),
                    _buildJumpButton(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJoystick() {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        if (_movePointerId != null) return;
        _movePointerId = e.pointer;
        setState(() => _joyActive = true);
        _updateJoystick(e.localPosition);
      },
      onPointerMove: (e) {
        if (e.pointer != _movePointerId) return;
        _updateJoystick(e.localPosition);
      },
      onPointerUp: (e) {
        if (e.pointer != _movePointerId) return;
        _resetMove();
      },
      onPointerCancel: (e) {
        if (e.pointer != _movePointerId) return;
        _resetMove();
      },
      child: Container(
        width: _joySize,
        height: _joySize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(0, -0.1),
            colors: [Color(0xD12C2646), Color(0xF50F0D1B)],
          ),
          border: Border.all(
            color: _joyActive
                ? const Color(0xFFF5D87D)
                : const Color(0x7AFFE17D),
            width: 3,
          ),
          boxShadow: [
            const BoxShadow(color: Color(0xF0090812), offset: Offset(0, 6)),
            if (_joyActive)
              const BoxShadow(
                color: Color(0x55F5B83D),
                blurRadius: 18,
                spreadRadius: 1,
              ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Inner dashed-style guide ring
            Container(
              width: _joySize - 28,
              height: _joySize - 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x38FFE17D), width: 2),
              ),
            ),
            Positioned(
              left: 9,
              child: Text(
                '◀',
                style: TextStyle(
                  fontSize: 11,
                  color: _leftActive
                      ? const Color(0xFFFFE17D)
                      : const Color(0x55FFE17D),
                ),
              ),
            ),
            Positioned(
              right: 9,
              child: Text(
                '▶',
                style: TextStyle(
                  fontSize: 11,
                  color: _rightActive
                      ? const Color(0xFFFFE17D)
                      : const Color(0x55FFE17D),
                ),
              ),
            ),
            AnimatedContainer(
              duration: _joyActive
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(
                _knobOffset.dx,
                _knobOffset.dy,
                0,
              ),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-0.25, -0.35),
                  colors: [Color(0xFFFFE799), Color(0xFFF0AD32), Color(0xFFA8640B)],
                ),
                border: Border.all(color: const Color(0xFFFFF4C9), width: 3),
                boxShadow: const [
                  BoxShadow(color: Color(0xFF5C3200), offset: Offset(0, 4)),
                  BoxShadow(color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 6)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitPad() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = math.max(100.0, constraints.maxWidth);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (_movePointerId != null) return;
            _movePointerId = e.pointer;
            _updatePad(e.localPosition, w);
          },
          onPointerMove: (e) {
            if (e.pointer != _movePointerId) return;
            _updatePad(e.localPosition, w);
          },
          onPointerUp: (e) {
            if (e.pointer != _movePointerId) return;
            _resetMove();
          },
          onPointerCancel: (e) {
            if (e.pointer != _movePointerId) return;
            _resetMove();
          },
          child: Container(
            height: 92,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xEB161426),
              border: Border.all(color: const Color(0x8CFFE17D), width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0xF0090812), offset: Offset(0, 6)),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(13),
                      ),
                      color: _leftActive
                          ? const Color(0x57F5B83D)
                          : Colors.transparent,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '◀',
                      style: TextStyle(
                        fontSize: 28,
                        color: _leftActive
                            ? const Color(0xFFFFF8DF)
                            : const Color(0xA6FFE17D),
                      ),
                    ),
                  ),
                ),
                Container(width: 2, color: const Color(0x3DFFE17D)),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(13),
                      ),
                      color: _rightActive
                          ? const Color(0x57F5B83D)
                          : Colors.transparent,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '▶',
                      style: TextStyle(
                        fontSize: 28,
                        color: _rightActive
                            ? const Color(0xFFFFF8DF)
                            : const Color(0xA6FFE17D),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildJumpButton() {
    final isAuto = widget.autoJump;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        final wasEmpty = _jumpPointers.isEmpty;
        _jumpPointers.add(e.pointer);
        setState(() => _jumpActive = true);
        if (wasEmpty) widget.onJump(true);
      },
      onPointerUp: (e) {
        _jumpPointers.remove(e.pointer);
        if (_jumpPointers.isEmpty) {
          setState(() => _jumpActive = false);
          widget.onJump(false);
        }
      },
      onPointerCancel: (e) {
        _jumpPointers.remove(e.pointer);
        if (_jumpPointers.isEmpty) {
          setState(() => _jumpActive = false);
          widget.onJump(false);
        }
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 60),
        scale: _jumpActive ? 0.94 : 1.0,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: isAuto ? 0.6 : 1.0,
          child: Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.25, -0.35),
                colors: isAuto
                    ? const [Color(0xFF4EC5F1), Color(0xFF1C7FB0), Color(0xFF0F425E)]
                    : const [Color(0xFFF06565), Color(0xFFC93232), Color(0xFF7C171B)],
              ),
              border: Border.all(color: const Color(0xD9FFE17D), width: 3),
              boxShadow: [
                BoxShadow(
                  color: isAuto ? const Color(0xFF0A2B3D) : const Color(0xFF4D0E11),
                  offset: Offset(0, _jumpActive ? 2 : 6),
                ),
              ],
            ),
            child: Text(
              isAuto ? 'AUTO' : 'JUMP',
              style: const TextStyle(
                color: Color(0xFFFFF8EA),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _ModePill({
    required this.label,
    required this.active,
    this.accent = const Color(0xFFF5B83D),
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? accent.withValues(alpha: 0.22) : const Color(0xE6141222),
          border: Border.all(
            color: active ? accent : const Color(0x47FFE17D),
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFFFFF6DC) : const Color(0xFFA6A0BC),
            fontSize: 10,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}
