import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../data/models/transaction.dart';
import '../../settings/providers/settings_provider.dart';
import '../services/receipt_builder.dart';

enum PrinterConnectionState { disconnected, connecting, connected }

class PrinterProvider extends ChangeNotifier {
  PrinterConnectionState connectionState = PrinterConnectionState.disconnected;
  List<BluetoothInfo> devices = [];
  String? connectedMac;
  String? connectedName;
  String? statusMessage;
  bool isBusy = false;

  final ReceiptBuilder _receiptBuilder = ReceiptBuilder();

  Future<void> init() async {
    // Restore last-known connection name; we don't auto-connect aggressively.
    statusMessage = 'Printer belum terhubung.';
    notifyListeners();
  }

  Future<bool> _ensurePermissions() async {
    if (!Platform.isAndroid) return true;

    // Android 12+ uses bluetoothScan/connect; older uses bluetooth + location in some stacks,
    // but print_bluetooth_thermal relies on bluetooth permissions. We request the modern ones.
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? false;
    final connectOk = statuses[Permission.bluetoothConnect]?.isGranted ?? false;

    // On older Android these may be permanently denied / not applicable; fall back to legacy.
    if (scanOk && connectOk) return true;

    final legacy = await Permission.bluetooth.request();
    if (legacy.isGranted) return true;

    // As a last check, ask the plugin.
    final pluginGranted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
    return pluginGranted;
  }

  Future<void> loadPairedDevices() async {
    isBusy = true;
    statusMessage = 'Mencari printer...';
    notifyListeners();
    try {
      final granted = await _ensurePermissions();
      if (!granted) {
        statusMessage = 'Izin Bluetooth ditolak. Aktifkan izin Bluetooth di pengaturan.';
        devices = [];
        return;
      }
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (!enabled) {
        statusMessage = 'Bluetooth belum aktif. Nyalakan Bluetooth lalu coba lagi.';
        devices = [];
        return;
      }
      devices = await PrintBluetoothThermal.pairedBluetooths;
      if (devices.isEmpty) {
        statusMessage = 'Tidak ada printer Bluetooth yang dipasangkan. Pair printer di pengaturan Android dulu.';
      } else {
        statusMessage = 'Pilih printer untuk dihubungkan.';
      }
    } catch (e) {
      statusMessage = 'Gagal memuat printer: $e';
      devices = [];
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> connect(BluetoothInfo device, SettingsProvider settings) async {
    connectionState = PrinterConnectionState.connecting;
    statusMessage = 'Menghubungkan ke ${device.name}...';
    notifyListeners();
    try {
      final granted = await _ensurePermissions();
      if (!granted) {
        statusMessage = 'Izin Bluetooth ditolak.';
        connectionState = PrinterConnectionState.disconnected;
        notifyListeners();
        return false;
      }
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (!enabled) {
        statusMessage = 'Bluetooth belum aktif.';
        connectionState = PrinterConnectionState.disconnected;
        notifyListeners();
        return false;
      }
      final ok = await PrintBluetoothThermal.connect(macPrinterAddress: device.macAdress);
      if (ok) {
        connectionState = PrinterConnectionState.connected;
        connectedMac = device.macAdress;
        connectedName = device.name;
        statusMessage = 'Terhubung ke ${device.name}.';
        await settings.setPrinter(mac: device.macAdress, name: device.name);
      } else {
        connectionState = PrinterConnectionState.disconnected;
        statusMessage = 'Gagal terhubung ke ${device.name}. Pastikan printer menyala dan dekat.';
      }
      notifyListeners();
      return ok;
    } catch (e) {
      connectionState = PrinterConnectionState.disconnected;
      statusMessage = 'Gagal terhubung: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect(SettingsProvider settings, {bool clearSaved = false}) async {
    try {
      await PrintBluetoothThermal.disconnect;
    } catch (_) {}
    connectionState = PrinterConnectionState.disconnected;
    connectedMac = null;
    connectedName = null;
    statusMessage = 'Printer diputus.';
    if (clearSaved) {
      await settings.setPrinter(mac: null, name: null);
    }
    notifyListeners();
  }

  Future<bool> _ensureConnected(SettingsProvider settings) async {
    final isConnected = await PrintBluetoothThermal.connectionStatus;
    if (isConnected) {
      connectionState = PrinterConnectionState.connected;
      connectedMac ??= settings.selectedPrinterMac;
      connectedName ??= settings.selectedPrinterName;
      notifyListeners();
      return true;
    }

    final mac = settings.selectedPrinterMac;
    final name = settings.selectedPrinterName;
    if (mac != null && mac.isNotEmpty) {
      statusMessage = 'Mencoba menghubungkan ulang printer...';
      notifyListeners();
      final ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
      if (ok) {
        connectionState = PrinterConnectionState.connected;
        connectedMac = mac;
        connectedName = name;
        statusMessage = 'Terhubung ke ${name ?? mac}.';
        notifyListeners();
        return true;
      }
    }

    connectionState = PrinterConnectionState.disconnected;
    statusMessage = 'Printer belum terhubung. Buka Pengaturan > Printer untuk menghubungkan.';
    notifyListeners();
    return false;
  }

  Future<bool> printTransaction({
    required TransactionWithItems data,
    required SettingsProvider settings,
  }) async {
    if (isBusy) {
      statusMessage = 'Printer sedang sibuk. Coba lagi sebentar.';
      notifyListeners();
      return false;
    }
    isBusy = true;
    notifyListeners();
    try {
      final ready = await _ensureConnected(settings);
      if (!ready) return false;
      final bytes = await _receiptBuilder.build(
        data: data,
        businessName: settings.businessName,
        businessAddress: settings.businessAddress,
        businessPhone: settings.businessPhone,
      );
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      statusMessage = ok
          ? 'Struk ${data.transaction.transactionNumber} berhasil dicetak.'
          : 'Gagal mencetak struk. Periksa koneksi/printer.';
      notifyListeners();
      return ok;
    } catch (e) {
      statusMessage = 'Gagal mencetak: $e';
      notifyListeners();
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> printTest(SettingsProvider settings) async {
    if (isBusy) return false;
    isBusy = true;
    notifyListeners();
    try {
      final ready = await _ensureConnected(settings);
      if (!ready) return false;
      final bytes = await _receiptBuilder.buildTest(
        businessName: settings.businessName,
        businessAddress: settings.businessAddress,
      );
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      statusMessage = ok ? 'Tes cetak berhasil.' : 'Tes cetak gagal. Periksa printer.';
      notifyListeners();
      return ok;
    } catch (e) {
      statusMessage = 'Tes cetak gagal: $e';
      notifyListeners();
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> refreshConnectionStatus(SettingsProvider settings) async {
    try {
      final ok = await PrintBluetoothThermal.connectionStatus;
      connectionState = ok ? PrinterConnectionState.connected : PrinterConnectionState.disconnected;
      if (ok) {
        connectedMac ??= settings.selectedPrinterMac;
        connectedName ??= settings.selectedPrinterName;
        statusMessage = 'Terhubung ke ${connectedName ?? 'printer'}.';
      } else {
        statusMessage = 'Printer belum terhubung.';
      }
    } catch (e) {
      statusMessage = 'Tidak bisa cek status printer: $e';
    }
    notifyListeners();
  }
}
