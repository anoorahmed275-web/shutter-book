import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/category.dart';
import '../../providers/category_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_empty_state.dart';

/// Whether [c] is a custom colour (not one of the preset [_palette] swatches).
bool _isCustomColor(Color c) =>
    !_palette.any((p) => p.toARGB32() == c.toARGB32());

/// RGB slider dialog for choosing a custom category colour. Returns the picked
/// colour, or null if cancelled.
Future<Color?> _showCustomColorPicker(BuildContext context, Color initial) {
  Color temp = initial;
  return showDialog<Color>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Custom colour'),
      content: StatefulBuilder(
        builder: (dialogContext, setSlider) {
          Widget channel(String label, double value, Color tint,
              ValueChanged<double> set) {
            return Row(
              children: [
                SizedBox(width: 16, child: Text(label)),
                Expanded(
                  child: Slider(
                    value: value,
                    max: 255,
                    activeColor: tint,
                    onChanged: (v) => setSlider(() => set(v)),
                  ),
                ),
                SizedBox(
                  width: 30,
                  child: Text('${value.round()}', textAlign: TextAlign.right),
                ),
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: temp,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.black12),
                ),
              ),
              const SizedBox(height: 8),
              channel('R', temp.r * 255, Colors.red,
                  (v) => temp = temp.withValues(red: v / 255)),
              channel('G', temp.g * 255, Colors.green,
                  (v) => temp = temp.withValues(green: v / 255)),
              channel('B', temp.b * 255, Colors.blue,
                  (v) => temp = temp.withValues(blue: v / 255)),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(temp),
          child: const Text('Select'),
        ),
      ],
    ),
  );
}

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
                      decoration: BoxDecoration(
                          color: cat.color, shape: BoxShape.circle),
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
    String? nameError;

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
                decoration: InputDecoration(
                    labelText: 'Category name', errorText: nameError),
              ),
              const SizedBox(height: 20),
              const Text('Colour'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in _palette)
                    GestureDetector(
                      onTap: () => setSheet(() => selected = c),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: c.toARGB32() == selected.toARGB32()
                                ? AppColors.textPrimary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: c.toARGB32() == selected.toARGB32()
                            ? const Icon(Icons.check,
                                color: AppColors.white, size: 20)
                            : null,
                      ),
                    ),
                  // Custom colour picker.
                  GestureDetector(
                    onTap: () async {
                      final picked =
                          await _showCustomColorPicker(ctx, selected);
                      if (picked != null) setSheet(() => selected = picked);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(colors: [
                          Colors.red,
                          Colors.yellow,
                          Colors.green,
                          Colors.cyan,
                          Colors.blue,
                          Colors.purple,
                          Colors.red,
                        ]),
                        border: Border.all(
                          color: _isCustomColor(selected)
                              ? AppColors.textPrimary
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: Icon(
                        _isCustomColor(selected) ? Icons.check : Icons.colorize,
                        color: AppColors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Save',
                onPressed: () {
                  final name = nameController.text.trim();
                  final notifier = ref.read(categoryProvider.notifier);
                  if (name.isEmpty) {
                    setSheet(() => nameError = 'Enter a category name');
                    return;
                  }
                  if (notifier.nameTaken(name, exceptId: existing?.id)) {
                    setSheet(() => nameError = 'This category already exists');
                    return;
                  }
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
