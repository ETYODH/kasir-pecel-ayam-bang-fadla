import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../printer/providers/printer_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../providers/cart_provider.dart';
import 'transaction_success_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = AppConstants.paymentCash;
  final _cashCtrl = TextEditingController();
  bool _processing = false;

  int get _total => context.read<CartProvider>().total;

  int get _amountPaid {
    final v = _cashCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(v) ?? 0;
  }

  int get _change => _amountPaid - _total;

  @override
  void dispose() {
    _cashCtrl.dispose();
    super.dispose();
  }

  void _setQuickAmount(int amount) {
    _cashCtrl.text = amount.toString();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final total = cart.total;

    if (total <= 0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pembayaran')),
        body: const Center(child: Text('Keranjang kosong.')),
      );
    }

    final quickAmounts = <int>{
      total,
      _roundUp(total, 5000),
      _roundUp(total, 10000),
      _roundUp(total, 50000),
      100000,
    }.where((e) => e >= total).toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Pembayaran', style: TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 6),
                  Text(Currency.format(total), style: const TextStyle(color: AppColors.gold, fontSize: 30, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text('${cart.itemCount} item', style: const TextStyle(color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MethodCard(
                  label: 'Tunai',
                  icon: Icons.payments_rounded,
                  selected: _method == AppConstants.paymentCash,
                  onTap: () => setState(() => _method = AppConstants.paymentCash),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MethodCard(
                  label: 'QRIS',
                  icon: Icons.qr_code_2_rounded,
                  selected: _method == AppConstants.paymentQris,
                  onTap: () => setState(() => _method = AppConstants.paymentQris),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_method == AppConstants.paymentCash) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Uang Diterima', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _cashCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        prefixText: 'Rp ',
                        hintText: 'Masukkan nominal',
                      ),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final amt in quickAmounts)
                          ActionChip(
                            label: Text(Currency.format(amt)),
                            onPressed: () => _setQuickAmount(amt),
                          ),
                        ActionChip(
                          label: const Text('Uang Pas'),
                          onPressed: () => _setQuickAmount(total),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Expanded(child: Text('Kembalian', style: TextStyle(fontWeight: FontWeight.w600))),
                          Text(
                            _cashCtrl.text.isEmpty ? '-' : Currency.format(_change < 0 ? 0 : _change),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: _change < 0 ? Colors.redAccent : AppColors.gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_cashCtrl.text.isNotEmpty && _change < 0)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Uang diterima kurang dari total pembayaran.', style: TextStyle(color: Colors.redAccent)),
                      ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.qr_code_2, color: AppColors.gold),
                        SizedBox(width: 8),
                        Text('Pembayaran QRIS', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.qr_code_scanner, size: 72, color: AppColors.textMuted),
                          const SizedBox(height: 10),
                          Text(Currency.format(total), style: const TextStyle(color: AppColors.gold, fontSize: 24, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 8),
                          const Text(
                            'Minta pelanggan scan QRIS yang tersedia, lalu cek pembayaran masuk sebelum konfirmasi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: Colors.amber, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Konfirmasi QRIS dilakukan manual oleh kasir. Aplikasi tidak memverifikasi pembayaran secara otomatis.',
                              style: TextStyle(color: Colors.amber, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: Colors.black,
                minimumSize: const Size.fromHeight(54),
              ),
              onPressed: _processing ? null : _processPayment,
              icon: _processing
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.check_circle_outline),
              label: Text(_processing ? 'Memproses...' : (_method == AppConstants.paymentCash ? 'Bayar & Simpan' : 'Konfirmasi QRIS & Simpan')),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Pastikan nominal sudah benar sebelum menyimpan transaksi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment() async {
    final cart = context.read<CartProvider>();
    final txProv = context.read<TransactionProvider>();
    final settings = context.read<SettingsProvider>();
    final printer = context.read<PrinterProvider>();
    final dash = context.read<DashboardProvider>();

    if (cart.isEmpty) {
      showAppSnack(context, 'Keranjang kosong.', error: true);
      return;
    }

    if (_method == AppConstants.paymentCash) {
      if (_cashCtrl.text.trim().isEmpty) {
        showAppSnack(context, 'Masukkan nominal uang diterima.', error: true);
        return;
      }
      if (_amountPaid < _total) {
        showAppSnack(context, 'Uang diterima kurang dari total.', error: true);
        return;
      }
    }

    setState(() => _processing = true);
    try {
      final result = await txProv.create(
        items: cart.toTransactionItems(),
        total: cart.total,
        paymentMethod: _method,
        amountPaid: _method == AppConstants.paymentCash ? _amountPaid : cart.total,
        changeAmount: _method == AppConstants.paymentCash ? _change : 0,
      );

      // Clear cart after successful save.
      cart.clear();
      await dash.refresh();

      if (!mounted) return;

      // Auto-print if enabled (best-effort, don't fail the transaction).
      bool autoPrintTried = false;
      bool autoPrintOk = false;
      if (settings.autoPrint) {
        autoPrintTried = true;
        autoPrintOk = await printer.printTransaction(data: result, settings: settings);
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TransactionSuccessScreen(
            data: result,
            autoPrintTried: autoPrintTried,
            autoPrintOk: autoPrintOk,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, 'Gagal menyimpan transaksi: $e', error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  int _roundUp(int value, int step) {
    if (value % step == 0) return value;
    return ((value ~/ step) + 1) * step;
  }
}

class _MethodCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _MethodCard({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withValues(alpha: 0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.gold : AppColors.border, width: selected ? 2 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.gold : AppColors.textMuted, size: 32),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? AppColors.gold : AppColors.text)),
          ],
        ),
      ),
    );
  }
}
