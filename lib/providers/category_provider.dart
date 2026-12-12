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
  CategoryNotifier() : super(_sorted()) {
    _box.listenable().addListener(_refresh);
  }

  void _refresh() => state = _sorted();

  /// One fixed order everywhere (Settings, New Booking, filters): the default
  /// categories in [AppColors.defaultCategoryColors] order, then the owner's
  /// own categories by creation time, and "Other" always last.
  static List<Category> _sorted() {
    final defaults = AppColors.defaultCategoryColors.keys
        .map((n) => n.toLowerCase())
        .toList();
    final otherRank = defaults.indexOf('other');
    // Defaults before "Other" rank by position; custom ones sit just before
    // "Other"; "Other" itself is last.
    int rank(Category c) {
      final i = defaults.indexOf(c.name.trim().toLowerCase());
      if (i < 0) return otherRank;
      return i == otherRank ? defaults.length : i;
    }

    return _box.values.toList()
      ..sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        if (r != 0) return r;
        // Custom categories: by creation time; older builds' (no time) first.
        final ac = a.createdAt ?? -1, bc = b.createdAt ?? -1;
        if (ac != bc) return ac.compareTo(bc);
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
  }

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
      createdAt: DateTime.now().millisecondsSinceEpoch,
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
