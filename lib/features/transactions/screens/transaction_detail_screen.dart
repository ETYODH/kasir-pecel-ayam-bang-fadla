import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_fmt.dart';
import '../../../core/utils/snackbar.dart';
import '../../../data/models/transaction.dart';
import '../../printer/providers/printer_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/transaction_provider.dart';

class TransactionDetailScreen extends StatefulWidget {
  final int transactionId;
  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  TransactionWithItems? _data;
  bool _loading = true;
  String? _error;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<TransactionProvider>().getDetail(widget.transactionId);
      setState(() => _data = data);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _print() async {
    final data = _data;
    if (data == null) return;
    setState(() => _printing = true);
    final ok = await context.read<PrinterProvider>().printTransaction(
          data: data,
          settings: context.read<SettingsProvider>(),
        );
    if (!mounted) return;
    setState(() => _printing = false);
    final msg = ok ? 'Struk berhasil dicetak.' : (context.read<PrinterProvider>().statusMessage ?? 'Gagal mencetak.');
    showAppSnack(context, msg, error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          IconButton(onPressed: _printing ? null : _print, icon: const Icon(Icons.print)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.redAccent)))
              : _data == null
                  ? const Center(child: Text('Transaksi tidak ditemukan.'))
                  : _buildContent(_data!),
      bottomNavigationBar: _data == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                  label: Text(_printing ? 'Mencetak...' : 'Cetak Ulang Struk'),
                ),
              ),
            ),
    );
  }

  Widget _buildContent(TransactionWithItems data) {
    final t = data.transaction;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Informasi Transaksi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _row('No. Transaksi', t.transactionNumber),
                _row('Tanggal', DateFmt.date(t.createdAt)),
                _row('Waktu', DateFmt.time(t.createdAt)),
                _row('Metode Pembayaran', t.paymentMethod),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Item Dibeli', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ...data.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text('${item.quantity} x ${Currency.format(item.price)}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(Currency.format(item.subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    )),
                const Divider(height: 20),
                _row('Total', Currency.format(t.total), valueStyle: const TextStyle(color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.w900)),
                if (t.paymentMethod == 'Tunai') ...[
                  const SizedBox(height: 8),
                  _row('Uang Diterima', Currency.format(t.amountPaid ?? 0)),
                  _row('Kembalian', Currency.format(t.changeAmount ?? 0)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {TextStyle? valueStyle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.textMuted))),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: valueStyle ?? const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
