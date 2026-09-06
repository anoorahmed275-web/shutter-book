import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/category.dart';
import '../services/api_client.dart';
import '../theme/app_colors.dart';
import 'hive_boxes.dart';

Box<Category> get _box => Hive.box<Category>(HiveBoxes.categories);

/// Event categories + colours, backed by the PVGApp API with a Hive mirror.
/// The backend seeds the default categories per owner at registration, so
/// [refresh] loads those; the config screen's edits push through to the API.
class CategoryNotifier extends StateNotifier<List<Category>> {
  CategoryNotifier(this._api) : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  final ApiClient _api;

  void _refresh() => state = _box.values.toList();

  Future<void> refresh() async {
    try {
      final rows = await _api.listAll('/categories/');
      final items = rows
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList();
      await _box.clear();
      for (final c in items) {
        await _box.put(c.id, c);
      }
    } catch (e) {
      debugPrint('category refresh failed: $e');
    }
  }

  Category add({required String name, required Color color}) {
    final category = Category(
      id: const Uuid().v4(),
      name: name.trim(),
      colorValue: color.toARGB32(),
    );
    _box.put(category.id, category);
    unawaited(_safe(() => _api.post('/categories/', data: category.toJson())));
    return category;
  }

  void update(Category category, {String? name, Color? color}) {
    if (name != null) category.name = name.trim();
    if (color != null) category.colorValue = color.toARGB32();
    category.save();
    unawaited(_safe(
        () => _api.patch('/categories/${category.id}/', data: category.toJson())));
  }

  void remove(Category category) {
    final id = category.id;
    category.delete();
    unawaited(_safe(() => _api.delete('/categories/$id/')));
  }

  /// Colour for a category name — falls back to the default palette if the
  /// name isn't a configured category (e.g. legacy orders).
  Color colorFor(String name) {
    for (final c in state) {
      if (c.name.toLowerCase() == name.toLowerCase()) return c.color;
    }
    return AppColors.forCategoryFallback(name);
  }

  Future<void> _safe(Future<void> Function() op) async {
    try {
      await op();
    } catch (e) {
      debugPrint('category push failed: $e');
    }
  }

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final categoryProvider =
    StateNotifierProvider<CategoryNotifier, List<Category>>(
        (ref) => CategoryNotifier(ref.watch(apiClientProvider)));

/// Convenience: just the category names, used to build selection chips/filters.
final categoryNamesProvider = Provider<List<String>>((ref) {
  return ref.watch(categoryProvider).map((c) => c.name).toList();
});
