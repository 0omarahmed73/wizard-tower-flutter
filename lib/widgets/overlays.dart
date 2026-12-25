import 'package:material_ui/material_ui.dart';

import '../data/tower_realms.dart';
import '../game/wizard_tower_game.dart';

class TitleOverlay extends StatelessWidget {
  final GameSnapshot snapshot;
  final VoidCallback onPlay;

  const TitleOverlay({
    super.key,
    required this.snapshot,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x8F090A12),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              color: const Color(0xE610111C),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF5B83D), width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0xB3000000), blurRadius: 32, offset: Offset(0, 12)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'monospace',
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'WIZARD',
                  style: TextStyle(
                    color: Color(0xFFFFE17D),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    letterSpacing: 2,
                    shadows: [Shadow(color: Color(0xFF7A3E00), offset: Offset(0, 4))],
                  ),
                ),
                const Text(
                  'TOWER',
                  style: TextStyle(
                    color: Color(0xFF9BE4FF),
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    letterSpacing: 2,
                    shadows: [Shadow(color: Color(0xFF1B527A), offset: Offset(0, 4))],
                  ),
                ),
                const SizedBox(height: 6),
                Image.asset(
                  'assets/images/wizard_idle.png',
                  width: 84,
                  height: 108,
                  filterQuality: FilterQuality.none,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Build speed. Bounce off walls. Chain combos!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFD7D2E8),
                    fontSize: 10,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 14),
                _ArcadeButton(
                  label: '▶ PLAY NOW',
                  primary: true,
                  onTap: onPlay,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatPill(label: 'BEST', value: '${snapshot.bestScore}'),
                    const SizedBox(width: 6),
                    _StatPill(label: 'FLOOR', value: '${snapshot.bestFloor}'),
                    const SizedBox(width: 6),
                    _StatPill(label: 'COMBO', value: '${snapshot.bestCombo}'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PauseOverlay extends StatelessWidget {
  final GameSnapshot snapshot;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  const PauseOverlay({
    super.key,
    required this.snapshot,
    required this.onResume,
    required this.onRestart,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x99090A12),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xEE10111C),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF5B83D), width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  color: Color(0xFFFFE17D),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _StatPill(label: 'FLOOR', value: '${snapshot.floor}'),
                  const SizedBox(width: 6),
                  _StatPill(label: 'SCORE', value: '${snapshot.score}'),
                  const SizedBox(width: 6),
                  _StatPill(label: 'COMBO', value: '${snapshot.bestComboRun}'),
                ],
              ),
              const SizedBox(height: 14),
              _ArcadeButton(label: '▶ RESUME', primary: true, onTap: onResume),
              const SizedBox(height: 8),
              _ArcadeButton(label: '↻ RESTART', danger: true, onTap: onRestart),
              const SizedBox(height: 8),
              _ArcadeButton(label: '⌂ TITLE', onTap: onMenu),
            ],
          ),
        ),
      ),
    );
  }
}

class GameOverOverlay extends StatelessWidget {
  final GameSnapshot snapshot;
  final VoidCallback onRetry;
  final VoidCallback onMenu;

  const GameOverOverlay({
    super.key,
    required this.snapshot,
    required this.onRetry,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xA6090A12),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xEE10111C),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF5B83D), width: 3),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (snapshot.isNewRecord) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE17D),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '★ NEW HIGH SCORE! ★',
                      style: TextStyle(
                        color: Color(0xFF211000),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const Text(
                  'GAME OVER',
                  style: TextStyle(
                    color: Color(0xFFFF6B6B),
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    shadows: [Shadow(color: Color(0xFF661010), offset: Offset(0, 3))],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  getWizardRank(snapshot.floor),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF6CD4FF),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatPill(label: 'SCORE', value: '${snapshot.score}', highlight: true),
                    const SizedBox(width: 6),
                    _StatPill(label: 'FLOOR', value: '${snapshot.floor}'),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _StatPill(label: 'COMBO', value: '${snapshot.bestComboRun}'),
                    const SizedBox(width: 6),
                    _StatPill(label: 'BEST', value: '${snapshot.bestScore}'),
                  ],
                ),
                if (snapshot.topRuns.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xB8080912),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF353052), width: 2),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'TOP RUNS',
                          style: TextStyle(
                            color: Color(0xFFF5B83D),
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (var i = 0; i < snapshot.topRuns.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '#${i + 1}  FL ${snapshot.topRuns[i].floor}',
                                  style: TextStyle(
                                    color: snapshot.topRuns[i].id == snapshot.lastRunId
                                        ? const Color(0xFFFFE17D)
                                        : const Color(0xFFDAD4ED),
                                    fontSize: 10,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                Text(
                                  '${snapshot.topRuns[i].score} PTS',
                                  style: TextStyle(
                                    color: snapshot.topRuns[i].id == snapshot.lastRunId
                                        ? const Color(0xFFFFE17D)
                                        : const Color(0xFFDAD4ED),
                                    fontSize: 10,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _ArcadeButton(label: '▶ PLAY AGAIN', primary: true, onTap: onRetry),
                const SizedBox(height: 8),
                _ArcadeButton(label: '⌂ TITLE', onTap: onMenu),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _StatPill({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: highlight ? const Color(0x8C30220E) : const Color(0xBA080912),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: highlight ? const Color(0xFFF5B83D) : const Color(0xFF353052),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFA6A0BC),
                fontSize: 8,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFFFFE17D),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArcadeButton extends StatelessWidget {
  final String label;
  final bool primary;
  final bool danger;
  final VoidCallback onTap;

  const _ArcadeButton({
    required this.label,
    this.primary = false,
    this.danger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = primary
        ? const [Color(0xFFFFD45E), Color(0xFFE5931A)]
        : danger
            ? const [Color(0xFFD84343), Color(0xFF962222)]
            : const [Color(0xFF28263D), Color(0xFF1E1C2E)];
    final textColor = primary ? const Color(0xFF211000) : const Color(0xFFFFF6EA);
    final borderColor = primary
        ? const Color(0xFFFFF0AD)
        : danger
            ? const Color(0xFFF48C8C)
            : const Color(0xFF534C75);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: primary
                  ? const Color(0xFF8A4900)
                  : danger
                      ? const Color(0xFF540F0F)
                      : const Color(0xFF12101F),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}
