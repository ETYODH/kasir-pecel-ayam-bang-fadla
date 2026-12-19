import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_fmt.dart';
import '../../../shared/widgets/empty_state.dart';
import '../providers/transaction_provider.dart';
import 'transaction_detail_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TransactionProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: prov.load),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Cari nomor transaksi...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          prov.setQuery('');
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (v) {
                prov.setQuery(v);
                setState(() {});
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: prov.paymentMethodFilter == null,
                  onSelected: (_) => prov.setPaymentMethod(null),
                ),
                ChoiceChip(
                  label: const Text('Tunai'),
                  selected: prov.paymentMethodFilter == AppConstants.paymentCash,
                  onSelected: (_) => prov.setPaymentMethod(AppConstants.paymentCash),
                ),
                ChoiceChip(
                  label: const Text('QRIS'),
                  selected: prov.paymentMethodFilter == AppConstants.paymentQris,
                  onSelected: (_) => prov.setPaymentMethod(AppConstants.paymentQris),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: prov.filterDate ?? DateTime.now(),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) prov.setFilterDate(picked);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(prov.filterDate == null ? 'Filter Tanggal' : DateFmt.date(prov.filterDate!)),
                ),
                if (prov.filterDate != null)
                  IconButton(
                    tooltip: 'Hapus filter tanggal',
                    onPressed: () => prov.setFilterDate(null),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: prov.loading
                ? const Center(child: CircularProgressIndicator())
                : prov.error != null
                    ? Center(child: Text(prov.error!, style: const TextStyle(color: Colors.redAccent)))
                    : prov.transactions.isEmpty
                        ? const EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'Belum ada transaksi',
                            subtitle: 'Transaksi yang disimpan akan muncul di sini.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: prov.transactions.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              final t = prov.transactions[i];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  leading: CircleAvatar(
                                    backgroundColor: t.paymentMethod == 'Tunai'
                                        ? Colors.green.withValues(alpha: 0.2)
                                        : Colors.purple.withValues(alpha: 0.2),
                                    child: Icon(
                                      t.paymentMethod == 'Tunai' ? Icons.payments : Icons.qr_code_2,
                                      color: t.paymentMethod == 'Tunai' ? Colors.greenAccent : Colors.purpleAccent,
                                    ),
                                  ),
                                  title: Text(t.transactionNumber, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                  subtitle: Text('${DateFmt.date(t.createdAt)} ${DateFmt.time(t.createdAt)} • ${t.paymentMethod}'),
                                  trailing: Text(Currency.format(t.total), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800)),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => TransactionDetailScreen(transactionId: t.id!)),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
