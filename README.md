# Wizard Tower (Flutter + Flame)

Native mobile **Icy Tower**–style vertical arcade climber built with **Flutter** and the **Flame** game engine, starring a custom pixel-art wizard.

## Features
- Fixed 120Hz physics with momentum super-jumps, wall rebounds, flip afterimages, and wand sparkle trails.
- 6 Tower Realms (every 50 floors): Castle Dungeon, Frozen Crystal, Enchanted Library, Ember Clocktower, Starlight Spire, and Astral Prism.
- Switchable native touch controls (`JOY` circular analog joystick, `PAD` split zones, `AUTO JUMP` toggle) + `HapticFeedback`.
- Pre-generated 8-bit WAV sound effects + looping chiptune BGM that speeds up with the tower (`audioplayers`).
- Animated loading splash screen, custom pixel-art Android launcher icons (`mipmap-mdpi` → `xxxhdpi`), and persistent Top 5 leaderboard (`shared_preferences`).

## Run Locally
```bash
flutter pub get
flutter run
```

## Build Release APK
```bash
flutter build apk --release
```
