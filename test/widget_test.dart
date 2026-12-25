import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_tower/data/game_storage.dart';
import 'package:wizard_tower/main.dart';

void main() {
  testWidgets('Wizard Tower app boots with Title overlay and touch modes',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = GameStorage();
    await storage.load();

    await tester.pumpWidget(WizardTowerApp(storage: storage, skipSplash: true));
    await tester.pump();

    expect(find.text('WIZARD'), findsOneWidget);
    expect(find.text('TOWER'), findsOneWidget);
    expect(find.text('▶ PLAY NOW'), findsOneWidget);
    expect(find.text('JOY'), findsOneWidget);
    expect(find.text('PAD'), findsOneWidget);
    expect(find.text('AUTO JUMP'), findsOneWidget);
  });
}
