import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/cashier/screens/cashier_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/products/screens/products_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/transactions/screens/transactions_screen.dart';

class BangFadlaPosApp extends StatelessWidget {
  const BangFadlaPosApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(fontScale: settings.fontScale),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final _pages = const [
    DashboardScreen(),
    CashierScreen(),
    ProductsScreen(),
    TransactionsScreen(),
    SettingsScreen(),
  ];

  static const _destinations = [
    _NavDest('Dashboard', Icons.dashboard_rounded),
    _NavDest('Kasir', Icons.point_of_sale_rounded),
    _NavDest('Produk', Icons.restaurant_menu_rounded),
    _NavDest('Riwayat', Icons.receipt_long_rounded),
    _NavDest('Pengaturan', Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        AppConstants.logoAsset,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.storefront, color: AppColors.gold, size: 40),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Bang Fadla', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700, fontSize: 12)),
                    const Text('POS', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                  ],
                ),
              ),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label)),
              ],
            ),
          if (wide) const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: IndexedStack(index: _index, children: _pages),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final d in _destinations)
                  NavigationDestination(icon: Icon(d.icon), label: d.label),
              ],
            ),
    );
  }
}

class _NavDest {
  final String label;
  final IconData icon;
  const _NavDest(this.label, this.icon);
}
