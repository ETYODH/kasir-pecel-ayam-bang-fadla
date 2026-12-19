import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

  bool get _supportsBluetoothPrinter {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  String get _unsupportedMessage =>
      'Fitur printer Bluetooth hanya tersedia di aplikasi Android (APK), bukan di browser/web.';

  Future<bool> _ensurePermissions() async {
    if (!_supportsBluetoothPrinter) return false;

    // Android 12+ requires BLUETOOTH_CONNECT to access paired devices / connect.
    // BLUETOOTH_SCAN is only needed for discovery; this app uses already-paired devices.
    final statuses = await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
    ].request();

    final connectStatus = statuses[Permission.bluetoothConnect];
    final scanStatus = statuses[Permission.bluetoothScan];
    final connectOk = connectStatus?.isGranted ?? false;
    final scanOk = scanStatus?.isGranted ?? false;

    // For paired-device listing/connecting, CONNECT is what matters.
    if (connectOk) return true;

    // On Android < 12 these permissions may be "denied"/notApplicable; fall back to legacy.
    final legacy = await Permission.bluetooth.request();
    if (legacy.isGranted) return true;

    // Some devices report limited/restricted states differently; trust the plugin check too.
    final pluginGranted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
    if (pluginGranted) return true;

    // If scan was the only one explicitly denied while connect wasn't applicable,
    // don't block the user; let the plugin attempt the operation.
    final connectNotApplicable =
        connectStatus == null || connectStatus.isDenied || connectStatus.isRestricted || connectStatus.isLimited;
    final scanDenied = scanStatus?.isPermanentlyDenied ?? false;
    if (connectNotApplicable && !scanDenied && !scanOk) {
      return true;
    }

    return false;
  }

  Future<void> loadPairedDevices() async {
    isBusy = true;
    statusMessage = 'Mencari printer...';
    notifyListeners();
    if (!_supportsBluetoothPrinter) {
      isBusy = false;
      devices = [];
      statusMessage = _unsupportedMessage;
      notifyListeners();
      return;
    }
    try {
      final granted = await _ensurePermissions();
      if (!granted) {
        statusMessage = 'Izin Bluetooth ditolak. Aktifkan izin "Perangkat terdekat" / Bluetooth untuk aplikasi ini.';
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
    } on PlatformException catch (e) {
      final msg = (e.message ?? '').toLowerCase();
      final code = e.code.toLowerCase();
      final permissionIssue = code.contains('permission') || msg.contains('permission');
      statusMessage = permissionIssue
          ? 'Akses Bluetooth ditolak sistem. Buka Pengaturan Aplikasi > Izin > izinkan "Perangkat terdekat" (Bluetooth), lalu coba lagi.'
          : 'Gagal memuat printer: ${e.message ?? e.code}';
      devices = [];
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
    if (!_supportsBluetoothPrinter) {
      connectionState = PrinterConnectionState.disconnected;
      statusMessage = _unsupportedMessage;
      notifyListeners();
      return false;
    }
    try {
      final granted = await _ensurePermissions();
      if (!granted) {
        statusMessage = 'Izin Bluetooth ditolak. Izinkan "Perangkat terdekat" / Bluetooth di pengaturan aplikasi.';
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
        statusMessage = 'Gagal terhubung ke ${device.name}. Pastikan printer menyala, sudah dipair, dan dekat.';
      }
      notifyListeners();
      return ok;
    } on PlatformException catch (e) {
      connectionState = PrinterConnectionState.disconnected;
      final msg = (e.message ?? '').toLowerCase();
      final permissionIssue = e.code.toLowerCase().contains('permission') || msg.contains('permission');
      statusMessage = permissionIssue
          ? 'Akses Bluetooth ditolak sistem. Izinkan izin Bluetooth/Perangkat terdekat di pengaturan aplikasi.'
          : 'Gagal terhubung: ${e.message ?? e.code}';
      notifyListeners();
      return false;
    } catch (e) {
      connectionState = PrinterConnectionState.disconnected;
      statusMessage = 'Gagal terhubung: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect(SettingsProvider settings, {bool clearSaved = false}) async {
    if (_supportsBluetoothPrinter) {
      try {
        await PrintBluetoothThermal.disconnect;
      } catch (_) {}
    }
    connectionState = PrinterConnectionState.disconnected;
    connectedMac = null;
    connectedName = null;
    statusMessage = _supportsBluetoothPrinter ? 'Printer diputus.' : _unsupportedMessage;
    if (clearSaved) {
      await settings.setPrinter(mac: null, name: null);
    }
    notifyListeners();
  }

  Future<bool> _ensureConnected(SettingsProvider settings) async {
    if (!_supportsBluetoothPrinter) {
      connectionState = PrinterConnectionState.disconnected;
      statusMessage = _unsupportedMessage;
      notifyListeners();
      return false;
    }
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
    if (!_supportsBluetoothPrinter) {
      connectionState = PrinterConnectionState.disconnected;
      statusMessage = _unsupportedMessage;
      notifyListeners();
      return;
    }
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
