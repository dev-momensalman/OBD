import 'package:equatable/equatable.dart';

/// Discovered BLE OBD-II adapter metadata.
class BleDiscoveredDevice extends Equatable {
  final String id;
  final String name;
  final int rssi;

  const BleDiscoveredDevice({
    required this.id,
    required this.name,
    required this.rssi,
  });

  @override
  List<Object?> get props => [id, name, rssi];
}
