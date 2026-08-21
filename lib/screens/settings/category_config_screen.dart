import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/category.dart';
import '../../providers/category_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_empty_state.dart';

/// Palette offered when picking a category colour.
const _palette = <Color>[
  AppColors.primary,
  AppColors.primaryDark,
  AppColors.info,
  AppColors.success,
  AppColors.warning,
  AppColors.danger,
  Color(0xFF9C5FC9),
  Color(0xFFE0879C),
  Color(0xFF3B7EA6),
  Color(0xFF7A7466),
];

class CategoryConfigScreen extends ConsumerWidget {
  const CategoryConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Category Configuration')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEditor(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: categories.isEmpty
          ? const AppEmptyState(
              icon: Icons.category_outlined,
              title: 'No categories',
              message: 'Add your first event category.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final cat = categories[i];
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 28,
                      height: 28,
                      decoration:
                          BoxDecoration(color: cat.color, shape: BoxShape.circle),
                    ),
                    title: Text(cat.name),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () =>
                              _showEditor(context, ref, existing: cat),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 20, color: AppColors.danger),
                          onPressed: () => _confirmDelete(context, ref, cat),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, Category cat) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${cat.name}"?'),
        content: const Text(
            'Existing orders keep their tags, but this category will no longer be selectable.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              ref.read(categoryProvider.notifier).remove(cat);
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditor(BuildContext context, WidgetRef ref, {Category? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    Color selected = existing?.color ?? _palette.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(existing == null ? 'Add Category' : 'Edit Category',
                  style: Theme.of(ctx).textTheme.headlineSmall),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Category name'),
              ),
              const SizedBox(height: 20),
              const Text('Colour'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _palette.map((c) {
                  final isSelected = c.toARGB32() == selected.toARGB32();
                  return GestureDetector(
                    onTap: () => setSheet(() => selected = c),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.textPrimary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              color: AppColors.white, size: 20)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Save',
                onPressed: () {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  final notifier = ref.read(categoryProvider.notifier);
                  if (existing == null) {
                    notifier.add(name: name, color: selected);
                  } else {
                    notifier.update(existing, name: name, color: selected);
                  }
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
