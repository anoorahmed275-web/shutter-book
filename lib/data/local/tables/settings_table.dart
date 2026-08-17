import 'package:drift/drift.dart';

/// Device-local key/value settings — NO sync columns, by explicit product
/// decision (theme and language are per-device and never synced; see the
/// Phase 1 audit's §5e inspection of the old Hive `settings_box`).
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
