import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_fmt.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();
    final txProv = context.watch<TransactionProvider>();
    final s = dash.summary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              dash.refresh();
              txProv.load();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await dash.refresh();
          await txProv.load();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ringkasan ${DateFmt.date(dash.selectedDate)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: dash.selectedDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) dash.setDate(picked);
                  },
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('Pilih Tanggal'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (dash.loading) const LinearProgressIndicator(),
            if (dash.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(dash.error!, style: const TextStyle(color: Colors.redAccent)),
              ),
            LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= 700;
              final cards = [
                _StatCard(title: 'Pendapatan Hari Ini', value: Currency.format(s.revenue), icon: Icons.payments_rounded, color: AppColors.gold),
                _StatCard(title: 'Transaksi Hari Ini', value: '${s.transactionCount}', icon: Icons.receipt_long_rounded, color: Colors.lightBlueAccent),
                _StatCard(title: 'Produk Terjual', value: '${s.itemsSold}', icon: Icons.shopping_bag_rounded, color: Colors.orangeAccent),
                _StatCard(title: 'Total Tunai', value: Currency.format(s.cashTotal), icon: Icons.money_rounded, color: Colors.greenAccent),
                _StatCard(title: 'Total QRIS', value: Currency.format(s.qrisTotal), icon: Icons.qr_code_2_rounded, color: Colors.purpleAccent),
              ];
              if (wide) {
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: cards.map((c) => SizedBox(width: (MediaQuery.sizeOf(context).width - 64 - 24) / 3, child: c)).toList(),
                );
              }
              return Column(
                children: [
                  for (int i = 0; i < cards.length; i++) ...[
                    cards[i],
                    if (i != cards.length - 1) const SizedBox(height: 10),
                  ],
                ],
              );
            }),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text('Transaksi Terbaru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Text('${s.recent.length} data', style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 8),
            if (s.recent.isEmpty && !dash.loading)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.inbox_outlined, color: AppColors.textMuted, size: 40),
                    SizedBox(height: 8),
                    Text('Belum ada transaksi pada tanggal ini.', style: TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              )
            else
              ...s.recent.map((t) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: t.paymentMethod == 'Tunai'
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.purple.withValues(alpha: 0.2),
                        child: Icon(
                          t.paymentMethod == 'Tunai' ? Icons.money : Icons.qr_code_2,
                          color: t.paymentMethod == 'Tunai' ? Colors.greenAccent : Colors.purpleAccent,
                        ),
                      ),
                      title: Text(t.transactionNumber, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text('${DateFmt.time(t.createdAt)} • ${t.paymentMethod}'),
                      trailing: Text(Currency.format(t.total), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
