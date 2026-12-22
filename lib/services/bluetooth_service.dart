import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class BluetoothService extends ChangeNotifier {
  List<BluetoothInfo> pairedDevices = [];
  BluetoothInfo? selectedDevice;
  bool isConnected = false;
  bool isScanning = false;

  Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    return statuses.values.any((s) => s.isGranted);
  }

  Future<void> loadPairedDevices() async {
    isScanning = true;
    notifyListeners();

    await requestPermissions();
    final List<BluetoothInfo> devices = await PrintBluetoothThermal.pairedBluetooths;
    pairedDevices = devices;
    isScanning = false;
    notifyListeners();
  }

  Future<bool> connect(BluetoothInfo device) async {
    selectedDevice = device;
    final bool result = await PrintBluetoothThermal.connect(
      macPrinterAddress: device.macAdress,
    );
    isConnected = result;
    notifyListeners();
    return result;
  }

  Future<void> disconnect() async {
    await PrintBluetoothThermal.disconnect;
    isConnected = false;
    notifyListeners();
  }

  /// Mengirim data ESC/POS per chunk agar buffer printer tidak penuh
  Future<bool> writeBytesChunked(List<int> bytes, {int chunkSize = 512}) async {
    if (!isConnected) return false;

    for (int i = 0; i < bytes.length; i += chunkSize) {
      final end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
      final chunk = bytes.sublist(i, end);
      final ok = await PrintBluetoothThermal.writeBytes(chunk);
      if (!ok) return false;
      await Future.delayed(const Duration(milliseconds: 25));
    }
    return true;
  }
}
