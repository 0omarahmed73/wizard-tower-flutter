import 'package:material_ui/material_ui.dart';

enum RealmStyle { stone, ice, wood, ember, star, prism }

class TowerRealm {
  final String name;
  final Color bgTop;
  final Color bgBottom;
  final Color wallA;
  final Color wallB;
  final Color wallTrim;
  final Color mortar;
  final Color platTop;
  final Color platBody;
  final Color platEdge;
  final Color accent;
  final RealmStyle style;
  final double friction;

  const TowerRealm({
    required this.name,
    required this.bgTop,
    required this.bgBottom,
    required this.wallA,
    required this.wallB,
    required this.wallTrim,
    required this.mortar,
    required this.platTop,
    required this.platBody,
    required this.platEdge,
    required this.accent,
    required this.style,
    required this.friction,
  });

  String get shortName => name.split(' ').first;
}

const double kBaseFriction = 1320.0;
const double kIceFriction = 820.0;

const List<TowerRealm> kTowerRealms = [
  TowerRealm(
    name: 'CASTLE DUNGEON',
    bgTop: Color(0xFF141122),
    bgBottom: Color(0xFF231932),
    wallA: Color(0xFF3C364D),
    wallB: Color(0xFF2D283B),
    wallTrim: Color(0xFF574E6E),
    mortar: Color(0xFF191524),
    platTop: Color(0xFF7F889E),
    platBody: Color(0xFF4A4E61),
    platEdge: Color(0xFF232533),
    accent: Color(0xFFF5B83D),
    style: RealmStyle.stone,
    friction: kBaseFriction,
  ),
  TowerRealm(
    name: 'FROZEN CRYSTAL',
    bgTop: Color(0xFF0C1E36),
    bgBottom: Color(0xFF173758),
    wallA: Color(0xFF3B6B94),
    wallB: Color(0xFF2C5478),
    wallTrim: Color(0xFF85D3FF),
    mortar: Color(0xFF173049),
    platTop: Color(0xFFDCF7FF),
    platBody: Color(0xFF5AAEE0),
    platEdge: Color(0xFF1F4D73),
    accent: Color(0xFF7CE6FF),
    style: RealmStyle.ice,
    friction: kIceFriction,
  ),
  TowerRealm(
    name: 'ENCHANTED LIBRARY',
    bgTop: Color(0xFF1A131F),
    bgBottom: Color(0xFF2C1B29),
    wallA: Color(0xFF583732),
    wallB: Color(0xFF422724),
    wallTrim: Color(0xFFC2864B),
    mortar: Color(0xFF231413),
    platTop: Color(0xFFD99D55),
    platBody: Color(0xFF7C4728),
    platEdge: Color(0xFF361C0F),
    accent: Color(0xFFFFD56B),
    style: RealmStyle.wood,
    friction: kBaseFriction,
  ),
  TowerRealm(
    name: 'EMBER CLOCKTOWER',
    bgTop: Color(0xFF1F0E11),
    bgBottom: Color(0xFF381814),
    wallA: Color(0xFF4A3030),
    wallB: Color(0xFF331F21),
    wallTrim: Color(0xFFE06D38),
    mortar: Color(0xFF1B0E10),
    platTop: Color(0xFFFF9B4A),
    platBody: Color(0xFF6E2E24),
    platEdge: Color(0xFF2B100E),
    accent: Color(0xFFFF7236),
    style: RealmStyle.ember,
    friction: kBaseFriction,
  ),
  TowerRealm(
    name: 'STARLIGHT SPIRE',
    bgTop: Color(0xFF090C21),
    bgBottom: Color(0xFF191C42),
    wallA: Color(0xFF303668),
    wallB: Color(0xFF22264D),
    wallTrim: Color(0xFFA4B0FF),
    mortar: Color(0xFF11132B),
    platTop: Color(0xFFEBE8FF),
    platBody: Color(0xFF5F68B0),
    platEdge: Color(0xFF252954),
    accent: Color(0xFFC8D0FF),
    style: RealmStyle.star,
    friction: kBaseFriction,
  ),
  TowerRealm(
    name: 'ASTRAL PRISM',
    bgTop: Color(0xFF160D2B),
    bgBottom: Color(0xFF281548),
    wallA: Color(0xFF4E3375),
    wallB: Color(0xFF362254),
    wallTrim: Color(0xFFFF8CE3),
    mortar: Color(0xFF1B102D),
    platTop: Color(0xFFFFE985),
    platBody: Color(0xFFB84FD1),
    platEdge: Color(0xFF441759),
    accent: Color(0xFFFF9DE6),
    style: RealmStyle.prism,
    friction: kIceFriction + 140,
  ),
];

TowerRealm getRealmForFloor(int floor) {
  final safeFloor = floor < 0 ? 0 : floor;
  final idx = (safeFloor ~/ 50) % kTowerRealms.length;
  return kTowerRealms[idx];
}

class ComboCallout {
  final String text;
  final Color color;
  const ComboCallout(this.text, this.color);
}

ComboCallout getComboCallout(int floors) {
  if (floors >= 200) return const ComboCallout('NO WAY!!', Color(0xFFFF72F1));
  if (floors >= 140) return const ComboCallout('SPLENDID!', Color(0xFF72F5FF));
  if (floors >= 100) return const ComboCallout('FANTASTIC!', Color(0xFFFFD94A));
  if (floors >= 70) return const ComboCallout('EXTREME!', Color(0xFFFF6647));
  if (floors >= 50) return const ComboCallout('AMAZING!', Color(0xFFA4FF5C));
  if (floors >= 35) return const ComboCallout('WOW!', Color(0xFF6CE6FF));
  if (floors >= 25) return const ComboCallout('SUPER!', Color(0xFFFF9E44));
  if (floors >= 15) return const ComboCallout('GREAT!', Color(0xFFFFE159));
  if (floors >= 7) return const ComboCallout('SWEET!', Color(0xFF8CFF82));
  return const ComboCallout('GOOD!', Color(0xFF80D8FF));
}

String getWizardRank(int floor) {
  if (floor >= 300) return 'GRAND ARCHMAGE OF THE SPIRE';
  if (floor >= 200) return 'ASTRAL SPELLMASTER';
  if (floor >= 150) return 'HEADMASTER OF HEIGHTS';
  if (floor >= 100) return 'ORDER OF THE PHOENIX LEAPER';
  if (floor >= 50) return 'FROST TOWER CONQUEROR';
  if (floor >= 25) return 'NIMBUS ACROBAT';
  if (floor >= 10) return 'WAND-WIELDING JUMPER';
  return 'APPRENTICE CLIMBER';
}
