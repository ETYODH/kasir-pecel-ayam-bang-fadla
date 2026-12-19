import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../categories/providers/category_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../products/providers/product_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../providers/cart_provider.dart';
import 'payment_screen.dart';

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  final _searchCtrl = TextEditingController();
  int? _selectedCategoryId; // null = all

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productProv = context.watch<ProductProvider>();
    final categoryProv = context.watch<CategoryProvider>();
    final cart = context.watch<CartProvider>();
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    final products = productProv.products.where((p) {
      if (!p.isActive) return false;
      if (_selectedCategoryId != null && p.categoryId != _selectedCategoryId) return false;
      final q = _searchCtrl.text.trim().toLowerCase();
      if (q.isNotEmpty && !p.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList();

    final menuPane = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                tooltip: 'Refresh produk',
                onPressed: () {
                  productProv.load();
                  categoryProv.load();
                },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: _selectedCategoryId == null,
                  onSelected: (_) => setState(() => _selectedCategoryId = null),
                ),
              ),
              ...categoryProv.categories.map((c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.name),
                      selected: _selectedCategoryId == c.id,
                      onSelected: (_) => setState(() => _selectedCategoryId = c.id),
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: productProv.loading
              ? const Center(child: CircularProgressIndicator())
              : products.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off,
                      title: 'Produk tidak ditemukan',
                      subtitle: 'Coba kata kunci lain atau ubah kategori.',
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: wide ? 3 : 2,
                        childAspectRatio: wide ? 0.95 : 0.82,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: products.length,
                      itemBuilder: (context, i) {
                        final p = products[i];
                        return _ProductTile(
                          name: p.name,
                          price: p.price,
                          imagePath: p.imagePath,
                          category: p.categoryName ?? '',
                          onTap: () {
                            context.read<CartProvider>().addProduct(p);
                            showAppSnack(context, '${p.name} ditambahkan');
                          },
                        );
                      },
                    ),
        ),
      ],
    );

    final cartPane = _CartPane(
      onCheckout: cart.isEmpty
          ? null
          : () async {
              final result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const PaymentScreen()),
              );
              if (result == true && context.mounted) {
                // Refresh dashboard/transactions after successful payment.
                context.read<DashboardProvider>().refresh();
                context.read<TransactionProvider>().load();
              }
            },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          if (!wide)
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  tooltip: 'Keranjang',
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: () => _openCartSheet(context),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    right: 6,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(10)),
                      child: Text('${cart.itemCount}', style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
              ],
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              children: [
                Expanded(flex: 3, child: menuPane),
                const VerticalDivider(width: 1),
                Expanded(flex: 2, child: cartPane),
              ],
            )
          : menuPane,
      bottomNavigationBar: wide
          ? null
          : cart.isEmpty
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
                      onPressed: () => _openCartSheet(context),
                      icon: const Icon(Icons.shopping_cart_checkout),
                      label: Text('Lihat Keranjang (${cart.itemCount}) • ${Currency.format(cart.total)}'),
                    ),
                  ),
                ),
    );
  }

  void _openCartSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, controller) => _CartPane(
          scrollController: controller,
          onCheckout: context.read<CartProvider>().isEmpty
              ? null
              : () async {
                  Navigator.pop(context);
                  final result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const PaymentScreen()),
                  );
                  if (result == true && context.mounted) {
                    context.read<DashboardProvider>().refresh();
                    context.read<TransactionProvider>().load();
                  }
                },
        ),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final String name;
  final int price;
  final String? imagePath;
  final String category;
  final VoidCallback onTap;
  const _ProductTile({required this.name, required this.price, required this.imagePath, required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AppImage(path: imagePath, borderRadius: const BorderRadius.vertical(top: Radius.circular(14))),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                      child: Text(category, style: const TextStyle(fontSize: 10, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: Text(Currency.format(price), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800))),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.add, color: Colors.white, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartPane extends StatelessWidget {
  final VoidCallback? onCheckout;
  final ScrollController? scrollController;
  const _CartPane({this.onCheckout, this.scrollController});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart, color: AppColors.gold),
              const SizedBox(width: 8),
              const Expanded(child: Text('Keranjang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              if (!cart.isEmpty)
                TextButton.icon(
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  label: const Text('Kosongkan', style: TextStyle(color: Colors.redAccent)),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: cart.isEmpty
              ? const EmptyState(icon: Icons.shopping_cart_outlined, title: 'Keranjang kosong', subtitle: 'Pilih produk untuk mulai transaksi.')
              : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final line = cart.items[i];
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          AppImage(path: line.product.imagePath, width: 52, height: 52),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.product.name, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(Currency.format(line.product.price), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                                const SizedBox(height: 4),
                                Text(Currency.format(line.subtotal), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _QtyBtn(icon: Icons.remove, onTap: () => cart.decrement(line.product.id!)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              ),
                              _QtyBtn(icon: Icons.add, onTap: () => cart.increment(line.product.id!)),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                    Text(Currency.format(cart.total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.gold)),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: onCheckout,
                    icon: const Icon(Icons.payments_rounded),
                    label: const Text('Proses Pembayaran'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _confirmClear(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua item di keranjang akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              context.read<CartProvider>().clear();
              Navigator.pop(ctx);
            },
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Ink(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 18, color: AppColors.gold),
      ),
    );
  }
}
