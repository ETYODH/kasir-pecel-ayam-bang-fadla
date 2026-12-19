import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';

class SettingsProvider extends ChangeNotifier {
  String businessName = AppConstants.businessName;
  String businessAddress = AppConstants.businessAddress;
  String businessPhone = AppConstants.businessPhone;
  bool autoPrint = false;
  bool soundEnabled = false;
  String paperSize = '58mm';
  String? selectedPrinterMac;
  String? selectedPrinterName;
  double fontScale = AppConstants.defaultFontScale;
  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    businessName = prefs.getString(AppConstants.keyBusinessName) ?? AppConstants.businessName;
    businessAddress = prefs.getString(AppConstants.keyBusinessAddress) ?? AppConstants.businessAddress;
    businessPhone = prefs.getString(AppConstants.keyBusinessPhone) ?? AppConstants.businessPhone;
    autoPrint = prefs.getBool(AppConstants.keyAutoPrint) ?? false;
    soundEnabled = prefs.getBool(AppConstants.keySoundEnabled) ?? false;
    paperSize = prefs.getString(AppConstants.keyPaperSize) ?? '58mm';
    selectedPrinterMac = prefs.getString(AppConstants.keySelectedPrinterMac);
    selectedPrinterName = prefs.getString(AppConstants.keySelectedPrinterName);
    fontScale = prefs.getDouble(AppConstants.keyFontScale) ?? AppConstants.defaultFontScale;
    loaded = true;
    notifyListeners();
  }

  Future<void> setBusinessInfo({required String name, required String address, required String phone}) async {
    final prefs = await SharedPreferences.getInstance();
    businessName = name.trim().isEmpty ? AppConstants.businessName : name.trim();
    businessAddress = address.trim().isEmpty ? AppConstants.businessAddress : address.trim();
    businessPhone = phone.trim().isEmpty ? AppConstants.businessPhone : phone.trim();
    await prefs.setString(AppConstants.keyBusinessName, businessName);
    await prefs.setString(AppConstants.keyBusinessAddress, businessAddress);
    await prefs.setString(AppConstants.keyBusinessPhone, businessPhone);
    notifyListeners();
  }

  Future<void> setAutoPrint(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    autoPrint = value;
    await prefs.setBool(AppConstants.keyAutoPrint, value);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    soundEnabled = value;
    await prefs.setBool(AppConstants.keySoundEnabled, value);
    notifyListeners();
  }

  Future<void> setPrinter({String? mac, String? name}) async {
    final prefs = await SharedPreferences.getInstance();
    selectedPrinterMac = mac;
    selectedPrinterName = name;
    if (mac == null) {
      await prefs.remove(AppConstants.keySelectedPrinterMac);
    } else {
      await prefs.setString(AppConstants.keySelectedPrinterMac, mac);
    }
    if (name == null) {
      await prefs.remove(AppConstants.keySelectedPrinterName);
    } else {
      await prefs.setString(AppConstants.keySelectedPrinterName, name);
    }
    notifyListeners();
  }

  Future<void> setFontScale(double value) async {
    final v = value.clamp(0.85, 1.25);
    final prefs = await SharedPreferences.getInstance();
    fontScale = v;
    await prefs.setDouble(AppConstants.keyFontScale, v);
    notifyListeners();
  }
}
