import 'package:bodyflex_meter/app.dart';
import 'package:bodyflex_meter/core/services/auth_service.dart';
import 'package:bodyflex_meter/core/services/offline_queue_service.dart';
import 'package:bodyflex_meter/core/services/preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.init();
    await OfflineQueueService.instance.init();
    await AuthService.instance.loadSession();
  });

  testWidgets('App loads login view', (WidgetTester tester) async {
    await tester.pumpWidget(const BodyFlexApp());
    expect(find.text('BodyFlex Meter'), findsOneWidget);
    expect(find.text('进入应用'), findsOneWidget);
  });
}
