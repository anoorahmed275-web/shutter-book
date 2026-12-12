import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/category.dart';
import '../theme/app_colors.dart';
import 'hive_boxes.dart';

Box<Category> get _box => Hive.box<Category>(HiveBoxes.categories);

/// Event categories + colours, stored on-device in Hive. The default
/// categories are seeded on first launch (see `initHive`).
class CategoryNotifier extends StateNotifier<List<Category>> {
  CategoryNotifier() : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  void _refresh() => state = _box.values.toList();

  /// Whether another category already uses [name] (case-insensitive).
  bool nameTaken(String name, {String? exceptId}) {
    final n = name.trim().toLowerCase();
    return _box.values
        .any((c) => c.id != exceptId && c.name.trim().toLowerCase() == n);
  }

  Category add({required String name, required Color color}) {
    final category = Category(
      id: const Uuid().v4(),
      name: name.trim(),
      colorValue: color.toARGB32(),
    );
    _box.put(category.id, category);
    return category;
  }

  void update(Category category, {String? name, Color? color}) {
    if (name != null) category.name = name.trim();
    if (color != null) category.colorValue = color.toARGB32();
    category.save();
  }

  void remove(Category category) {
    category.delete();
  }

  /// Colour for a category name — falls back to the default palette if the
  /// name isn't a configured category (e.g. legacy orders).
  Color colorFor(String name) {
    for (final c in state) {
      if (c.name.toLowerCase() == name.toLowerCase()) return c.color;
    }
    return AppColors.forCategoryFallback(name);
  }

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final categoryProvider =
    StateNotifierProvider<CategoryNotifier, List<Category>>(
        (ref) => CategoryNotifier());

/// Convenience: just the category names, used to build selection chips/filters.
final categoryNamesProvider = Provider<List<String>>((ref) {
  return ref.watch(categoryProvider).map((c) => c.name).toList();
});
