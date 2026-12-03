class ServerException implements Exception {
  final String message;
  final int? statusCode;

  const ServerException(this.message, {this.statusCode});

  @override
  String toString() => 'ServerException($statusCode): $message';
}

class NetworkTimeoutException implements Exception {
  final String message;

  const NetworkTimeoutException(this.message);

  @override
  String toString() => 'NetworkTimeoutException: $message';
}

class BleCommandTimeoutException implements Exception {
  final String command;
  final Duration timeout;

  const BleCommandTimeoutException(this.command, this.timeout);

  @override
  String toString() =>
      'BleCommandTimeoutException: Command "$command" timed out after ${timeout.inMilliseconds}ms';
}

class BleDisconnectedException implements Exception {
  final String message;

  const BleDisconnectedException([
    this.message = 'ESP32 BLE adapter disconnected before operation completed',
  ]);

  @override
  String toString() => 'BleDisconnectedException: $message';
}

class ObdProtocolException implements Exception {
  final String message;

  const ObdProtocolException(this.message);

  @override
  String toString() => 'ObdProtocolException: $message';
}
