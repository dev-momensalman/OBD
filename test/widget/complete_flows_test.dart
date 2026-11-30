import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_vision/core/constants/app_router.dart';
import 'package:obd_vision/core/constants/app_routes.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/diagnostic_report.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/dtc_fault.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/measured_evidence.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ranked_cause.dart';
import 'package:obd_vision/features/diagnostics/presentation/pages/live_data_page.dart';
import 'package:obd_vision/features/diagnostics/presentation/pages/report_causes_page.dart';
import 'package:obd_vision/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:obd_vision/features/profile/presentation/pages/language_units_page.dart';
import 'package:obd_vision/features/profile/presentation/pages/my_device_page.dart';
import 'package:obd_vision/features/vehicle/presentation/pages/my_vehicle_page.dart';

void main() {
  group('Figma Complete Screen Verification', () {
    testWidgets('LanguageUnitsPage renders language and measurement units',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LanguageUnitsPage(),
        ),
      );

      expect(find.text('Language & Units'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('Units of Measurement'), findsOneWidget);
      expect(find.text('Distance'), findsOneWidget);
      expect(find.text('Temperature'), findsOneWidget);
    });

    testWidgets('EditProfilePage renders fields and save button',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EditProfilePage(),
        ),
      );

      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('First Name'), findsOneWidget);
      expect(find.text('Last Name'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('All data will be encrypted'), findsOneWidget);
    });

    testWidgets(
        'ReportCausesPage renders AI estimate and causes when online AI succeeded',
        (tester) async {
      final onlineReport = DiagnosticReport(
        id: 'rpt_online',
        timestamp: DateTime(2026, 11, 30),
        dtcs: const [
          DtcFault(
            code: 'P0303',
            system: 'Powertrain',
            description: 'Cylinder 3 Misfire Detected',
            severity: DtcSeverity.warning,
          ),
        ],
        measuredEvidence: MeasuredEvidence(
          detectedDtcs: const ['P0303'],
          coolantTempC: 94,
          batteryVoltage: 14.0,
          engineRpm: 840,
          measuredAt: DateTime(2026, 11, 30),
        ),
        overallSeverity: DtcSeverity.warning,
        vehicleHealthScore: 76,
        plainLanguageExplanation: 'Cylinder 3 ignition misfire detected.',
        rankedCauses: const [
          RankedCause(
            cause: 'Ignition Coil Pack #3',
            probability: 0.72,
            description: 'Primary resistance deviation on Cylinder 3.',
          ),
        ],
        recommendedNextAction: 'Inspect Ignition Coil #3.',
        confidenceScore: 0.88,
        minCostUsd: 80,
        maxCostUsd: 160,
        isAiAvailable: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReportCausesPage(reportArg: onlineReport),
        ),
      );

      expect(find.text('Report'), findsOneWidget);
      expect(find.text('AI estimate'), findsOneWidget);
      expect(find.text('Ranked by likelihood'), findsOneWidget);
      expect(find.text('Ignition Coil Pack #3'), findsOneWidget);
      expect(find.text('Find service center'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets(
        'ReportCausesPage shows explicit offline notice and never fabricates causes when AI is unavailable',
        (tester) async {
      final offlineReport = DiagnosticReport(
        id: 'rpt_offline',
        timestamp: DateTime(2026, 11, 30),
        dtcs: const [
          DtcFault(
            code: 'P0420',
            system: 'Emissions',
            description: 'Catalyst System Efficiency Below Threshold',
            severity: DtcSeverity.warning,
          ),
        ],
        measuredEvidence: MeasuredEvidence(
          detectedDtcs: const ['P0420'],
          coolantTempC: 92,
          batteryVoltage: 14.1,
          engineRpm: 800,
          measuredAt: DateTime(2026, 11, 30),
        ),
        overallSeverity: DtcSeverity.warning,
        vehicleHealthScore: 76,
        plainLanguageExplanation: 'Offline ECU scan: P0420 detected.',
        rankedCauses: const [],
        recommendedNextAction: 'Retry when online.',
        confidenceScore: 0.89,
        minCostUsd: 0,
        maxCostUsd: 0,
        isAiAvailable: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReportCausesPage(reportArg: offlineReport),
        ),
      );

      expect(find.text('AI estimate'), findsNothing);
      expect(find.text('Worn spark plug'), findsNothing);
      expect(find.text('AI Analysis Unavailable Offline'), findsOneWidget);
      expect(find.textContaining('P0420'), findsOneWidget);
    });

    testWidgets('LiveDataPage renders telemetry cards and action controls',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LiveDataPage(),
        ),
      );

      expect(find.text('Live data'), findsOneWidget);
      expect(find.text('Engine speed'), findsOneWidget);
      expect(find.text('Battery'), findsOneWidget);
      expect(find.text('Short fuel trim'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Run Diagnosis'), findsOneWidget);
    });

    testWidgets('MyVehiclePage and MyDevicePage render successfully',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MyVehiclePage(),
        ),
      );
      expect(find.text('My Vehicle'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: MyDevicePage(),
        ),
      );
      expect(find.text('My device'), findsOneWidget);
    });

    test('AppRouter contains all Figma declared routes', () {
      final routes = AppRouter.routes;
      expect(routes.containsKey(AppRoutes.myVehicle), isTrue);
      expect(routes.containsKey(AppRoutes.addVehicle), isTrue);
      expect(routes.containsKey(AppRoutes.editVehicle), isTrue);
      expect(routes.containsKey(AppRoutes.myDevice), isTrue);
      expect(routes.containsKey(AppRoutes.notifications), isTrue);
      expect(routes.containsKey(AppRoutes.helpSupport), isTrue);
      expect(routes.containsKey(AppRoutes.privacyData), isTrue);
      expect(routes.containsKey(AppRoutes.languageUnits), isTrue);
      expect(routes.containsKey(AppRoutes.editProfile), isTrue);
      expect(routes.containsKey(AppRoutes.reportCauses), isTrue);
      expect(routes.containsKey(AppRoutes.liveData), isTrue);
      expect(routes.containsKey(AppRoutes.centerDetails), isTrue);
      expect(routes.containsKey(AppRoutes.bookAppointment), isTrue);
      expect(routes.containsKey(AppRoutes.bookingConfirm), isTrue);
    });
  });
}
