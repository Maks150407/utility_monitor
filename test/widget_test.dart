import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:utility_monitor/main.dart';
import 'package:utility_monitor/services/preferences_service.dart';

void main() {
  testWidgets('App loads LoginScreen smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.initialize();

    await tester.pumpWidget(const UtilityMonitorApp());
    await tester.pump();

    expect(find.text('Монітор комунальних витрат'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
  });
}
