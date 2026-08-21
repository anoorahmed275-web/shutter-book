import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'category.g.dart';

/// A configurable event category (Wedding, Reception, …) with its own colour.
/// Managed under Settings → Category Configuration and reused everywhere
/// (New Booking, Calendar, Orders, Customers, filters) so event types are
/// never hardcoded across the app.
@HiveType(typeId: 4)
class Category extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  /// ARGB colour value (Color.value equivalent) stored as an int.
  @HiveField(2)
  int colorValue;

  Category({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  Color get color => Color(colorValue);
}
