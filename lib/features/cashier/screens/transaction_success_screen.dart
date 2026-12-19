import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_fmt.dart';
import '../../../core/utils/snackbar.dart';
import '../../../data/models/transaction.dart';
import '../../printer/providers/printer_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/screens/transaction_detail_screen.dart';

class TransactionSuccessScreen extends StatefulWidget {
  final TransactionWithItems data;
  final bool autoPrintTried;
  final bool autoPrintOk;
  const TransactionSuccessScreen({
    super.key,
    required this.data,
    this.autoPrintTried = false,
    this.autoPrintOk = false,
  });

  @override
  State<TransactionSuccessScreen> createState() => _TransactionSuccessScreenState();
}

class _TransactionSuccessScreenState extends State<TransactionSuccessScreen> {
  bool _printing = false;

  Future<void> _print() async {
    setState(() => _printing = true);
    final printer = context.read<PrinterProvider>();
    final settings = context.read<SettingsProvider>();
    final ok = await printer.printTransaction(data: widget.data, settings: settings);
    if (!mounted) return;
    setState(() => _printing = false);
    showAppSnack(context, ok ? 'Struk berhasil dicetak.' : (printer.statusMessage ?? 'Gagal mencetak struk.'), error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.data.transaction;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi Berhasil'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 16),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle, color: Colors.greenAccent, size: 56),
              ),
              const SizedBox(height: 16),
              const Text('Pembayaran Berhasil', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(t.transactionNumber, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _row('Tanggal', '${DateFmt.date(t.createdAt)} ${DateFmt.time(t.createdAt)}'),
                      const Divider(height: 20),
                      _row('Metode', t.paymentMethod),
                      const Divider(height: 20),
                      _row('Total', Currency.format(t.total), valueStyle: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 18)),
                      if (t.paymentMethod == 'Tunai') ...[
                        const Divider(height: 20),
                        _row('Uang Diterima', Currency.format(t.amountPaid ?? 0)),
                        const Divider(height: 20),
                        _row('Kembalian', Currency.format(t.changeAmount ?? 0)),
                      ],
                    ],
                  ),
                ),
              ),
              if (widget.autoPrintTried) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (widget.autoPrintOk ? Colors.green : Colors.orange).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: (widget.autoPrintOk ? Colors.green : Colors.orange).withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(widget.autoPrintOk ? Icons.print : Icons.print_disabled, color: widget.autoPrintOk ? Colors.greenAccent : Colors.orangeAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.autoPrintOk ? 'Struk otomatis berhasil dicetak.' : 'Cetak otomatis gagal. Anda bisa cetak manual dari tombol di bawah.',
                          style: TextStyle(color: widget.autoPrintOk ? Colors.greenAccent : Colors.orangeAccent),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: Colors.black,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _printing ? null : _print,
                  icon: _printing
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                      : const Icon(Icons.print),
                  label: Text(_printing ? 'Mencetak...' : 'Cetak Struk'),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => TransactionDetailScreen(transactionId: t.id!)));
                },
                icon: const Icon(Icons.receipt_long),
                label: const Text('Lihat Detail Transaksi'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Kembali ke Kasir'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {TextStyle? valueStyle}) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.textMuted))),
        Text(value, style: valueStyle ?? const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
