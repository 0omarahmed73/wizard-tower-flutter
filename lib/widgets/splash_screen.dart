import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class SplashScreen extends StatefulWidget {
  final double progress;
  const SplashScreen({super.key, required this.progress});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = (widget.progress * 100).round().clamp(0, 100);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0E0C1A), Color(0xFF1A142E), Color(0xFF0B0A14)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final t = _ctrl.value * math.pi * 2;
                final bob = math.sin(t) * 8;
                final spark = 0.55 + 0.45 * math.sin(t * 2.5);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7D1B22), Color(0xFFC93838), Color(0xFF7D1B22)],
                        ),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFF5B83D), width: 2),
                      ),
                      child: const Text(
                        '★ SPELLBOUND ARCADE ★',
                        style: TextStyle(
                          color: Color(0xFFFFE17D),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Transform.translate(
                      offset: Offset(0, bob),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 148,
                            height: 148,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFFF5B83D).withValues(alpha: 0.28 * spark),
                                  const Color(0x00F5B83D),
                                ],
                              ),
                            ),
                          ),
                          Image.asset(
                            'assets/images/wizard_idle.png',
                            width: 105,
                            height: 135,
                            filterQuality: FilterQuality.none,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'WIZARD',
                      style: TextStyle(
                        color: Color(0xFFFFE17D),
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                        letterSpacing: 3,
                        shadows: [Shadow(color: Color(0xFF7A3E00), offset: Offset(0, 4))],
                      ),
                    ),
                    const Text(
                      'TOWER',
                      style: TextStyle(
                        color: Color(0xFF9BE4FF),
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                        letterSpacing: 3,
                        shadows: [Shadow(color: Color(0xFF1B527A), offset: Offset(0, 4))],
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Crisp golden arcade loading bar
                    Container(
                      width: 224,
                      height: 18,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF110F1F),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFF5B83D), width: 2),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: const Duration(milliseconds: 140),
                          widthFactor: widget.progress.clamp(0.06, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFA726), Color(0xFFFFE17D), Color(0xFF7CE6FF)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'LOADING SPELLS... $pct%',
                      style: const TextStyle(
                        color: Color(0xFFA6A0BC),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
