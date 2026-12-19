import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/printer_provider.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final printer = context.read<PrinterProvider>();
      final settings = context.read<SettingsProvider>();
      printer.refreshConnectionStatus(settings);
      printer.loadPairedDevices();
    });
  }

  @override
  Widget build(BuildContext context) {
    final printer = context.watch<PrinterProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Bluetooth'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: printer.isBusy ? null : () => printer.loadPairedDevices(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Status Printer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatusDot(state: printer.connectionState),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          printer.statusMessage ?? 'Belum ada status.',
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _infoRow('Printer tersimpan', settings.selectedPrinterName ?? '-'),
                  _infoRow('MAC Address', settings.selectedPrinterMac ?? '-'),
                  _infoRow('Ukuran kertas', settings.paperSize),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: printer.isBusy ? null : () => printer.loadPairedDevices(),
                        icon: const Icon(Icons.search),
                        label: const Text('Cari Printer'),
                      ),
                      OutlinedButton.icon(
                        onPressed: printer.isBusy
                            ? null
                            : () async {
                                final ok = await printer.printTest(settings);
                                if (!context.mounted) return;
                                showAppSnack(context, ok ? 'Tes cetak berhasil.' : (printer.statusMessage ?? 'Tes cetak gagal.'), error: !ok);
                              },
                        icon: const Icon(Icons.print),
                        label: const Text('Tes Cetak'),
                      ),
                      OutlinedButton.icon(
                        onPressed: printer.isBusy
                            ? null
                            : () async {
                                await printer.disconnect(settings, clearSaved: false);
                                if (context.mounted) showAppSnack(context, 'Koneksi printer diputus.');
                              },
                        icon: const Icon(Icons.link_off),
                        label: const Text('Putuskan'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: Text('Perangkat Terpasang', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              if (printer.isBusy) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: printer.devices.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada perangkat. Pastikan Bluetooth aktif dan printer sudah dipasangkan (pair) lewat pengaturan Android, lalu tekan "Cari Printer".',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: printer.devices.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final d = printer.devices[i];
                      final selected = settings.selectedPrinterMac == d.macAdress;
                      final connected = printer.connectedMac == d.macAdress && printer.connectionState == PrinterConnectionState.connected;
                      return ListTile(
                        leading: Icon(
                          connected ? Icons.print : Icons.bluetooth,
                          color: connected ? Colors.greenAccent : AppColors.gold,
                        ),
                        title: Text(d.name.isEmpty ? '(Tanpa nama)' : d.name),
                        subtitle: Text(d.macAdress),
                        trailing: connected
                            ? const Chip(label: Text('Terhubung'))
                            : FilledButton.tonal(
                                onPressed: printer.isBusy
                                    ? null
                                    : () async {
                                        final ok = await printer.connect(d, settings);
                                        if (!context.mounted) return;
                                        showAppSnack(context, ok ? 'Printer terhubung.' : (printer.statusMessage ?? 'Gagal terhubung.'), error: !ok);
                                      },
                                child: Text(selected ? 'Hubungkan' : 'Pilih'),
                              ),
                        onTap: printer.isBusy
                            ? null
                            : () async {
                                final ok = await printer.connect(d, settings);
                                if (!context.mounted) return;
                                showAppSnack(context, ok ? 'Printer terhubung.' : (printer.statusMessage ?? 'Gagal terhubung.'), error: !ok);
                              },
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Catatan: hanya printer thermal Bluetooth yang mendukung ESC/POS yang kompatibel. Jika cetak gagal, pastikan printer menyala, kertas tersedia, dan sudah dipasangkan di Android.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 130, child: Text(label, style: const TextStyle(color: AppColors.textMuted))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final PrinterConnectionState state;
  const _StatusDot({required this.state});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (state) {
      case PrinterConnectionState.connected:
        color = Colors.greenAccent;
        break;
      case PrinterConnectionState.connecting:
        color = Colors.orangeAccent;
        break;
      case PrinterConnectionState.disconnected:
        color = Colors.redAccent;
        break;
    }
    return Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}
