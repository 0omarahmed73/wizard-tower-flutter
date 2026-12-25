import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum ControlMode { joy, pad }

class RunEntry {
  final int id;
  final int score;
  final int floor;
  final int combo;

  const RunEntry({
    required this.id,
    required this.score,
    required this.floor,
    required this.combo,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'score': score,
        'floor': floor,
        'combo': combo,
      };

  factory RunEntry.fromJson(Map<String, dynamic> json) => RunEntry(
        id: (json['id'] as num?)?.toInt() ?? 0,
        score: (json['score'] as num?)?.toInt() ?? 0,
        floor: (json['floor'] as num?)?.toInt() ?? 0,
        combo: (json['combo'] as num?)?.toInt() ?? 0,
      );
}

class GameStorage {
  static const _storageKey = 'wizard_tower_flutter_save_v1';

  int bestScore = 0;
  int bestFloor = 0;
  int bestCombo = 0;
  ControlMode controlMode = ControlMode.joy;
  bool autoJump = false;
  bool haptics = true;
  bool sfx = true;
  bool bgm = true;
  List<RunEntry> topRuns = [];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      bestScore = (map['bestScore'] as num?)?.toInt() ?? 0;
      bestFloor = (map['bestFloor'] as num?)?.toInt() ?? 0;
      bestCombo = (map['bestCombo'] as num?)?.toInt() ?? 0;
      controlMode = map['controlMode'] == 'pad' ? ControlMode.pad : ControlMode.joy;
      autoJump = map['autoJump'] == true;
      haptics = map['haptics'] != false;
      sfx = map['sfx'] != false;
      bgm = map['bgm'] != false;
      final runs = map['topRuns'];
      if (runs is List) {
        topRuns = runs
            .whereType<Map<String, dynamic>>()
            .map(RunEntry.fromJson)
            .take(5)
            .toList();
      }
    } catch (_) {
      // Corrupt save; keep safe defaults.
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'bestScore': bestScore,
      'bestFloor': bestFloor,
      'bestCombo': bestCombo,
      'controlMode': controlMode == ControlMode.pad ? 'pad' : 'joy',
      'autoJump': autoJump,
      'haptics': haptics,
      'sfx': sfx,
      'bgm': bgm,
      'topRuns': topRuns.map((e) => e.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }
}
