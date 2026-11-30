import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ai_scenario.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ble_discovered_device.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/connection_status.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/telemetry_snapshot.dart';
import 'package:obd_vision/features/diagnostics/domain/repositories/i_obd_repository.dart';
import 'package:obd_vision/features/diagnostics/domain/usecases/run_diagnostic_scan_usecase.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final IObdRepository _obdRepository;
  final RunDiagnosticScanUseCase _runDiagnosticScanUseCase;

  StreamSubscription<TelemetrySnapshot>? _telemetrySub;
  StreamSubscription<ConnectionStatus>? _connectionSub;
  DateTime? _sessionStartedAt;

  DashboardCubit({
    required IObdRepository obdRepository,
    required RunDiagnosticScanUseCase runDiagnosticScanUseCase,
  })  : _obdRepository = obdRepository,
        _runDiagnosticScanUseCase = runDiagnosticScanUseCase,
        super(const DashboardState()) {
    _initStreams();
  }

  void _initStreams() {
    _connectionSub = _obdRepository.connectionStatusStream.listen((status) {
      if (status == ConnectionStatus.disconnected) {
        _sessionStartedAt = null;
      }
      emit(state.copyWith(connectionStatus: status));
    });

    _telemetrySub = _obdRepository.streamLiveTelemetry().listen((snapshot) {
      final startedAt = _sessionStartedAt ??= snapshot.timestamp;
      final elapsedSeconds = snapshot.timestamp.difference(startedAt).inSeconds;
      final nextDuration =
          elapsedSeconds > 0 ? Duration(seconds: elapsedSeconds) : Duration.zero;
      final nextMaxSpeed = snapshot.vehicleSpeedKmH > state.maxSpeedKmH
          ? snapshot.vehicleSpeedKmH
          : state.maxSpeedKmH;

      emit(state.copyWith(
        telemetry: snapshot,
        maxSpeedKmH: nextMaxSpeed,
        sessionDuration: nextDuration,
      ));
    });
  }

  Future<void> runFullDiagnosticScan() async {
    emit(state.copyWith(scanStatus: ScanStatus.scanning, clearError: true));

    final result = await _runDiagnosticScanUseCase(
      liveSnapshot: state.telemetry,
    );
    switch (result) {
      case Success(data: final report):
        emit(state.copyWith(
          scanStatus: ScanStatus.completed,
          latestReport: report,
        ));
      case Err(error: final failure):
        emit(state.copyWith(
          scanStatus: ScanStatus.error,
          errorMessage: failure.message,
        ));
    }
  }

  Future<bool> toggleConnectionMode({required bool usePhysicalBle}) async {
    emit(state.copyWith(clearError: true));
    final result = await _obdRepository.toggleConnection(
      usePhysicalBle: usePhysicalBle,
    );
    return switch (result) {
      Success() => () {
          emit(state.copyWith(isSimulatedMode: !usePhysicalBle));
          return true;
        }(),
      Err(error: final failure) => () {
          emit(state.copyWith(
            isSimulatedMode: true,
            errorMessage: failure.message,
          ));
          return false;
        }(),
    };
  }

  String get activeSimulationScenarioKey =>
      _obdRepository.activeSimulationScenarioKey;

  List<AiScenario> get availableSimulationScenarios =>
      _obdRepository.availableSimulationScenarios;

  void setSimulationScenario(String key) {
    _obdRepository.setSimulationScenario(key);
  }

  Future<Result<List<BleDiscoveredDevice>, Failure>> scanForBleAdapters() =>
      _obdRepository.scanForBleAdapters();

  Future<bool> connectToBleDevice(String deviceId) {
    _obdRepository.setPreferredBleDeviceId(deviceId);
    return toggleConnectionMode(usePhysicalBle: true);
  }

  void clearSession() {
    _sessionStartedAt = null;
    emit(DashboardState(
      telemetry: state.telemetry,
      connectionStatus: state.connectionStatus,
      isSimulatedMode: state.isSimulatedMode,
    ));
  }

  @override
  Future<void> close() async {
    await _telemetrySub?.cancel();
    await _connectionSub?.cancel();
    return super.close();
  }
}
