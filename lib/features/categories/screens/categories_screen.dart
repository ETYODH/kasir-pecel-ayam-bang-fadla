import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../providers/category_provider.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<CategoryProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
      body: prov.loading
          ? const Center(child: CircularProgressIndicator())
          : prov.categories.isEmpty
              ? const EmptyState(icon: Icons.category_outlined, title: 'Belum ada kategori', subtitle: 'Tambah kategori untuk mengelompokkan produk.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: prov.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final c = prov.categories[i];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0x33FFD700),
                          child: Icon(Icons.category, color: AppColors.gold),
                        ),
                        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _openForm(context, id: c.id, initial: c.name)),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => _confirmDelete(context, c.id!, c.name),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Future<void> _openForm(BuildContext context, {int? id, String? initial}) async {
    final ctrl = TextEditingController(text: initial ?? '');
    final formKey = GlobalKey<FormState>();
    final isEdit = id != null;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit Kategori' : 'Tambah Kategori'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nama kategori'),
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final prov = context.read<CategoryProvider>();
                if (isEdit) {
                  await prov.update(id, ctrl.text);
                } else {
                  await prov.add(ctrl.text);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) showAppSnack(context, 'Kategori disimpan.');
              } catch (e) {
                if (context.mounted) showAppSnack(context, 'Gagal: $e', error: true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, int id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: Text('Hapus kategori "$name"? Kategori yang masih dipakai produk tidak bisa dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<CategoryProvider>().remove(id);
                if (context.mounted) showAppSnack(context, 'Kategori dihapus.');
              } catch (e) {
                if (context.mounted) showAppSnack(context, e.toString().replaceFirst('Exception: ', ''), error: true);
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
