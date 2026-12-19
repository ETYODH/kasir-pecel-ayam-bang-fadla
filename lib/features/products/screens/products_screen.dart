import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/snackbar.dart';
import '../../../data/models/product.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../categories/providers/category_provider.dart';
import '../../categories/screens/categories_screen.dart';
import '../providers/product_provider.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productProv = context.watch<ProductProvider>();
    final categoryProv = context.watch<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produk'),
        actions: [
          IconButton(
            tooltip: 'Kelola Kategori',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            icon: const Icon(Icons.category_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              productProv.load();
              categoryProv.load();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                          productProv.setSearch('');
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (v) {
                productProv.setSearch(v);
                setState(() {});
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    value: productProv.filterCategoryId,
                    decoration: const InputDecoration(labelText: 'Kategori', isDense: true),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Semua Kategori')),
                      ...categoryProv.categories.where((c)=>c.id!=null).map((c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name))),
                    ],
                    onChanged: (v) => productProv.setCategory(v),
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('Tampilkan nonaktif'),
                  selected: productProv.showInactive,
                  onSelected: (v) => productProv.setShowInactive(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: productProv.loading
                ? const Center(child: CircularProgressIndicator())
                : productProv.products.isEmpty
                    ? const EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'Belum ada produk',
                        subtitle: 'Tambahkan produk untuk mulai berjualan.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: productProv.products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final p = productProv.products[i];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(10),
                              leading: AppImage(path: p.imagePath, width: 56, height: 56),
                              title: Row(
                                children: [
                                  Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                                  if (!p.isActive)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                                      child: const Text('Nonaktif', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                    ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('${p.categoryName ?? '-'} • ${Currency.format(p.price)}'),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) async {
                                  if (v == 'edit') {
                                    _openForm(context, product: p);
                                  } else if (v == 'toggle') {
                                    await context.read<ProductProvider>().toggleActive(p);
                                    if (context.mounted) {
                                      showAppSnack(context, p.isActive ? 'Produk dinonaktifkan' : 'Produk diaktifkan');
                                    }
                                  } else if (v == 'delete') {
                                    _confirmDelete(context, p);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(value: 'toggle', child: Text(p.isActive ? 'Nonaktifkan' : 'Aktifkan')),
                                  const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                                ],
                              ),
                              onTap: () => _openForm(context, product: p),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {Product? product}) async {
    final categoryProv = context.read<CategoryProvider>();
    if (categoryProv.categories.isEmpty) {
      showAppSnack(context, 'Buat kategori dulu sebelum menambah produk.', error: true);
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _ProductForm(product: product),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text(
          'Produk "${product.name}" akan dihapus. Jika sudah pernah dipakai di transaksi, produk akan dinonaktifkan agar riwayat tetap aman.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<ProductProvider>().delete(product.id!);
              if (context.mounted) showAppSnack(context, 'Produk dihapus/dinonaktifkan.');
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}

class _ProductForm extends StatefulWidget {
  final Product? product;
  const _ProductForm({this.product});

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  int? _categoryId;
  String? _imagePath;
  bool _isActive = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _priceCtrl = TextEditingController(text: p?.price.toString() ?? '');
    _categoryId = p?.categoryId;
    _imagePath = p?.imagePath;
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1200);
    if (picked == null) return;
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'product_images'));
    if (!await imagesDir.exists()) await imagesDir.create(recursive: true);
    final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
    final fileName = 'prod_${DateTime.now().millisecondsSinceEpoch}$ext';
    final saved = await File(picked.path).copy(p.join(imagesDir.path, fileName));
    setState(() => _imagePath = saved.path);
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;
    _categoryId ??= categories.isNotEmpty ? categories.first.id : null;
    final isEdit = widget.product != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(isEdit ? 'Edit Produk' : 'Tambah Produk', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    AppImage(path: _imagePath, width: 120, height: 120, borderRadius: BorderRadius.circular(16)),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, size: 18, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(child: Text('Tap untuk pilih foto', style: TextStyle(color: AppColors.textMuted, fontSize: 12))),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Produk *'),
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama produk wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceCtrl,
              decoration: const InputDecoration(labelText: 'Harga *', prefixText: 'Rp '),
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
                if (n == null || n <= 0) return 'Harga harus lebih dari 0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: const InputDecoration(labelText: 'Kategori *'),
              items: categories.where((c)=>c.id!=null).map((c) => DropdownMenuItem<int>(value: c.id!, child: Text(c.name))).toList(),
              onChanged: (v) => setState(() => _categoryId = v),
              validator: (v) => v == null ? 'Pilih kategori' : null,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Produk aktif'),
              subtitle: const Text('Produk nonaktif tidak muncul di kasir'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(50)),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final price = int.parse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
      final product = Product(
        id: widget.product?.id,
        categoryId: _categoryId!,
        name: _nameCtrl.text.trim(),
        price: price,
        imagePath: _imagePath,
        isActive: _isActive,
        createdAt: widget.product?.createdAt ?? now,
        updatedAt: now,
      );
      final prov = context.read<ProductProvider>();
      if (widget.product == null) {
        await prov.add(product);
      } else {
        await prov.update(product);
      }
      if (mounted) {
        Navigator.pop(context);
        showAppSnack(context, 'Produk berhasil disimpan.');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, 'Gagal menyimpan produk: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
