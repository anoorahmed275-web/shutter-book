import 'package:drift/native.dart';
import 'package:shutterbook/data/local/app_database.dart';

/// Fresh in-memory drift database for a single test. Every test that needs
/// one should call this rather than sharing state across tests.
AppDatabase openTestDatabase() => AppDatabase(NativeDatabase.memory());
