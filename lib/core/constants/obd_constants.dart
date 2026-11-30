/// Standard OBD-II Parameter IDs, AT commands, and ESP32 BLE GATT `0000FFE0` constants.
class ObdConstants {
  ObdConstants._();

  // ESP32 Custom JSON BLE GATT Profile (0000FFE0)
  static const String esp32ServiceUuid = '0000ffe0-0000-1000-8000-00805f9b34fb';
  static const String esp32TxNotifyUuid = '0000ffe1-0000-1000-8000-00805f9b34fb';
  static const String esp32RxWriteUuid = '0000ffe2-0000-1000-8000-00805f9b34fb';
  static const String esp32CmdUuid = '0000ffe3-0000-1000-8000-00805f9b34fb';

  static const String bleCmdConnect = 'connect';
  static const String bleCmdDisconnect = 'disconnect';
  static const String bleCmdStatus = 'status';
  static const String bleCmdReadDtcs = 'read_dtcs';
  static const String bleCmdClearDtcs = 'clear_dtcs';
  static const String bleCmdLiveStart = 'live_start';
  static const String bleCmdLiveStop = 'live_stop';
  static const String bleCmdDiagnose = 'diagnose';
  static const String bleCmdConfigGet = 'config_get';
  static const String bleCmdConfigSet = 'config_set';
  static const String bleCmdRestart = 'restart';

  // Classic ELM327 / SAE J1979 Commands
  static const String cmdReset = 'ATZ\r';
  static const String cmdEchoOff = 'ATE0\r';
  static const String cmdLinefeedsOff = 'ATL0\r';
  static const String cmdAutoProtocol = 'ATSP0\r';

  static const String pidSupported01to20 = '0100\r';
  static const String pidCoolantTemp = '0105\r';
  static const String pidEngineRpm = '010C\r';
  static const String pidVehicleSpeed = '010D\r';
  static const String pidThrottlePos = '0111\r';
  static const String pidBatteryVoltage = '0142\r';

  static const String cmdReadDtc = '03\r';
  static const String cmdClearDtc = '04\r';
  static const String cmdReadPendingDtc = '07\r';
}
