import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar.dart';
import '../../printer/screens/printer_settings_screen.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _syncFromProvider(SettingsProvider s) {
    if (_loaded) return;
    _nameCtrl.text = s.businessName;
    _addressCtrl.text = s.businessAddress;
    _phoneCtrl.text = s.businessPhone;
    _loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    _syncFromProvider(settings);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.store, color: AppColors.gold),
                        SizedBox(width: 8),
                        Text('Informasi Usaha', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Usaha'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama usaha wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(labelText: 'Alamat'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      decoration: const InputDecoration(labelText: 'Nomor Kontak / WhatsApp'),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: () async {
                          if (!_formKey.currentState!.validate()) return;
                          await settings.setBusinessInfo(
                            name: _nameCtrl.text,
                            address: _addressCtrl.text,
                            phone: _phoneCtrl.text,
                          );
                          if (context.mounted) showAppSnack(context, 'Informasi usaha disimpan.');
                        },
                        icon: const Icon(Icons.save),
                        label: const Text('Simpan Info Usaha'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.print, color: AppColors.gold),
                  title: const Text('Printer Bluetooth', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(settings.selectedPrinterName == null
                      ? 'Belum ada printer dipilih'
                      : 'Terpilih: ${settings.selectedPrinterName}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrinterSettingsScreen())),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.print_outlined, color: AppColors.gold),
                  title: const Text('Cetak otomatis setelah pembayaran'),
                  subtitle: const Text('Jika printer terhubung, struk dicetak otomatis.'),
                  value: settings.autoPrint,
                  onChanged: (v) => settings.setAutoPrint(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_outlined, color: AppColors.gold),
                  title: const Text('Suara'),
                  subtitle: const Text('Pengaturan suara (opsional, default nonaktif).'),
                  value: settings.soundEnabled,
                  onChanged: (v) => settings.setSoundEnabled(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.receipt_long, color: AppColors.gold),
                  title: const Text('Ukuran struk'),
                  subtitle: Text(settings.paperSize),
                  trailing: const Chip(label: Text('58mm')),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      const Icon(Icons.text_fields, color: AppColors.gold),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Ukuran Font', style: TextStyle(fontWeight: FontWeight.w600)),
                            Text('Atur kenyamanan teks (%)', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                      TextButton(onPressed: () => settings.setFontScale(1.0), child: const Text('Reset')),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                  child: Slider(
                    value: settings.fontScale.clamp(0.85, 1.25),
                    min: 0.85,
                    max: 1.25,
                    divisions: 8,
                    label: '%',
                    onChanged: (v) => settings.setFontScale(v),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Kecil', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      Text('Normal', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      Text('Besar', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tentang Aplikasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text(AppConstants.appName, style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text(AppConstants.businessName, style: TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  const Text('Versi 1.0.0', style: TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  const Text('Aplikasi kasir offline. Data disimpan lokal di perangkat.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
