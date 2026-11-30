import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_vision/core/theme/app_theme.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/mock_obd_datasource.dart';
import 'package:obd_vision/features/home/presentation/pages/home_page.dart';
import 'package:obd_vision/features/home/presentation/widgets/cockpit_cluster_view.dart';
import 'package:obd_vision/injection_container.dart' as di;
import 'package:obd_vision/l10n/app_localizations.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.initDependencies();
  });

  tearDown(() async {
    if (di.sl.isRegistered<MockObdDataSource>()) {
      di.sl<MockObdDataSource>().stopSimulation();
    }
    await di.sl.reset();
  });

  testWidgets('Home Dashboard smoke test with light theme', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomePage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(CockpitClusterView), findsOneWidget);
    expect(find.text('Run diagnosis'), findsOneWidget);
  });
}
