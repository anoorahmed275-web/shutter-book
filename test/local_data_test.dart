// On-device data tests: backup export/parse round-trip and local auth flows,
// against a real Hive store in a temporary directory.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:pvg_app/models/category.dart';
import 'package:pvg_app/models/customer.dart';
import 'package:pvg_app/models/feedback_entry.dart';
import 'package:pvg_app/models/order.dart';
import 'package:pvg_app/models/payment.dart';
import 'package:pvg_app/models/user.dart';
import 'package:pvg_app/providers/auth_provider.dart';
import 'package:pvg_app/providers/hive_boxes.dart';
import 'package:pvg_app/providers/order_provider.dart';
import 'package:pvg_app/services/backup_service.dart';
import 'package:pvg_app/services/otp_service.dart';

/// Records the codes instead of emailing them.
class FakeOtpService extends OtpService {
  final Map<String, String> sent = {};
  final Map<String, String> _codes = {};

  @override
  Future<void> send(
      {required String email,
      required String purpose,
      required int length}) async {
    final code = '9' * length;
    sent['$purpose|${email.toLowerCase()}'] = code;
    _codes['$purpose|${email.toLowerCase()}'] = code;
  }

  @override
  bool verify(
      {required String email, required String purpose, required String code}) {
    final key = '$purpose|${email.toLowerCase()}';
    if (_codes[key] != code) return false;
    _codes.remove(key);
    return true;
  }
}

void main() {
  late Directory dir;

  setUpAll(() {
    Hive.registerAdapter(UserAdapter());
    Hive.registerAdapter(CustomerAdapter());
    Hive.registerAdapter(PipelineStatusAdapter());
    Hive.registerAdapter(EventItemAdapter());
    Hive.registerAdapter(OrderAdapter());
    Hive.registerAdapter(PaymentTypeAdapter());
    Hive.registerAdapter(PaymentAdapter());
    Hive.registerAdapter(CategoryAdapter());
    Hive.registerAdapter(FeedbackEntryAdapter());
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pvg_test');
    Hive.init(dir.path);
    await Hive.openBox<User>(HiveBoxes.users);
    await Hive.openBox<Customer>(HiveBoxes.customers);
    await Hive.openBox<Order>(HiveBoxes.orders);
    await Hive.openBox<Payment>(HiveBoxes.payments);
    await Hive.openBox<Category>(HiveBoxes.categories);
    await Hive.openBox<FeedbackEntry>(HiveBoxes.feedback);
    await Hive.openBox(HiveBoxes.settings);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  group('Backup', () {
    test('export → parse round-trips every record and preference', () async {
      await Hive.box<User>(HiveBoxes.users).put(
          'u1',
          User(
              id: 'u1',
              name: 'Owner',
              email: 'a@b.com',
              phone: '999',
              passwordHash: hashPassword('pw'),
              businessName: 'Studio'));
      await Hive.box<Customer>(HiveBoxes.customers)
          .put('c1', Customer(id: 'c1', name: 'Ravi', phone: '111'));
      await Hive.box<Order>(HiveBoxes.orders).putAll({
        'o1': Order(
          id: 'o1',
          orderCode: 'PVG20260001',
          customerId: 'c1',
          eventTypes: const ['Wedding'],
          eventDate: DateTime.utc(2026, 12, 20),
          totalAmount: 50000,
          advanceAmount: 10000,
          services: const ['Photography'],
          events: [
            EventItem(
                date: DateTime.utc(2026, 12, 20),
                types: ['Wedding'],
                venue: 'Hall')
          ],
        ),
        'o2': Order(
          id: 'o2',
          orderCode: 'PVG20260002',
          customerId: 'c1',
          eventTypes: const ['Reception'],
          totalAmount: 1000,
          advanceAmount: 0,
          deletedAt: DateTime.utc(2026, 12, 1),
        ),
      });
      await Hive.box<Payment>(HiveBoxes.payments).put(
          'p1',
          Payment(
              id: 'p1',
              orderId: 'o1',
              amount: 5000,
              type: PaymentType.balance,
              method: 'UPI',
              note: 'gpay'));
      await Hive.box<Category>(HiveBoxes.categories).put(
          'k1', Category(id: 'k1', name: 'Wedding', colorValue: 0xFF112233));
      await Hive.box(HiveBoxes.settings).putAll({
        'isDark': true,
        'notifyEnabled': false,
        'dismissedReminders': ['upcoming-o1'],
        'activeUserId': 'u1',
      });

      // Through real JSON text, exactly as written to the file.
      final text = utf8.decode(BackupService.exportBytes());
      final b = BackupService.parse(Uint8List.fromList(utf8.encode(text)));

      expect(b.activeUserId, 'u1');
      expect(verifyPassword('pw', b.users.single.passwordHash), isTrue);
      expect(b.users.single.businessName, 'Studio');
      expect(b.customers.single.name, 'Ravi');
      expect(b.orders, hasLength(2));
      final o1 = b.orders.firstWhere((o) => o.id == 'o1');
      expect(o1.orderCode, 'PVG20260001');
      expect(o1.events!.single.venue, 'Hall');
      final o2 = b.orders.firstWhere((o) => o.id == 'o2');
      expect(o2.deletedAt, DateTime.utc(2026, 12, 1)); // Recycle Bin kept
      expect(b.payments.single.method, 'UPI');
      expect(b.payments.single.note, 'gpay');
      expect(b.categories.single.colorValue, 0xFF112233);
      expect(b.preferences['isDark'], true);
      expect(b.preferences['notifyEnabled'], false);
      expect(b.preferences['dismissedReminders'], ['upcoming-o1']);
    });

    test('rejects files that are not PVG backups', () {
      Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));
      expect(() => BackupService.parse(bytes('not json')),
          throwsA(isA<BackupException>()));
      expect(() => BackupService.parse(bytes('{"hello":1}')),
          throwsA(isA<BackupException>()));
      expect(
          () => BackupService.parse(bytes(
              '{"format":"pvg-app-backup","version":1,"orders":[{"id":1}]}')),
          throwsA(isA<BackupException>()));
      expect(
          () => BackupService.parse(
              bytes('{"format":"pvg-app-backup","version":99}')),
          throwsA(isA<BackupException>()));
    });
  });

  group('Local auth', () {
    test('register needs OTP, then login by email or phone', () async {
      final otp = FakeOtpService();
      final c = ProviderContainer(
          overrides: [otpServiceProvider.overrideWithValue(otp)]);
      addTearDown(c.dispose);
      final auth = c.read(authRepositoryProvider);

      // Invalid details are refused before any code is sent.
      expect(
          () => auth.register(
              name: 'X', email: 'bademail', phone: '9876543210', password: 'secret12'),
          throwsA(isA<AuthException>()));
      expect(
          () => auth.register(
              name: 'X', email: 'x@y.com', phone: 'abc', password: 'secret12'),
          throwsA(isA<AuthException>()));
      expect(
          () => auth.register(
              name: 'X', email: 'x@y.com', phone: '9876543210', password: 'a'),
          throwsA(isA<AuthException>()));

      await auth.register(
          name: 'Owner',
          email: 'Me@Studio.com',
          phone: '98765 43210',
          password: 'secret12');
      // Not saved until verified.
      expect(Hive.box<User>(HiveBoxes.users).isEmpty, isTrue);
      expect(() => auth.verifyOtp('me@studio.com', '0000', 'register'),
          throwsA(isA<AuthException>()));
      await auth.verifyOtp('me@studio.com', '9999', 'register');

      expect((await auth.login('me@studio.com', 'secret12')).name, 'Owner');
      expect((await auth.login('+91 9876543210', 'secret12')).name, 'Owner');
      expect(() => auth.login('9876543210', 'wrong'),
          throwsA(isA<AuthException>()));

      // Duplicate email / phone are refused.
      expect(
          () => auth.register(
              name: 'X',
              email: 'me@studio.com',
              phone: '9123456789',
              password: 'secret12'),
          throwsA(isA<AuthException>()));
      expect(
          () => auth.register(
              name: 'X',
              email: 'new@studio.com',
              phone: '9876543210',
              password: 'secret12'),
          throwsA(isA<AuthException>()));
    });

    test('password reset with the emailed reset code', () async {
      final otp = FakeOtpService();
      final c = ProviderContainer(
          overrides: [otpServiceProvider.overrideWithValue(otp)]);
      addTearDown(c.dispose);
      final auth = c.read(authRepositoryProvider);
      await auth.register(
          name: 'O', email: 'o@s.com', phone: '9000000001', password: 'oldpass12');
      await auth.verifyOtp('o@s.com', '9999', 'register');

      // Unknown email is refused at the first step.
      expect(() => auth.forgotPassword('nobody@x.com'),
          throwsA(isA<AuthException>()));

      await auth.forgotPassword('o@s.com');
      expect(otp.sent['reset|o@s.com'], '999999');
      // Not allowed before the code is verified.
      expect(() => auth.resetPassword('o@s.com', 'newpass12'),
          throwsA(isA<AuthException>()));
      expect(() => auth.verifyOtp('o@s.com', '123456', 'reset'),
          throwsA(isA<AuthException>()));
      await auth.verifyOtp('o@s.com', '999999', 'reset');
      await auth.resetPassword('o@s.com', 'newpass12');
      await auth.login('o@s.com', 'newpass12');
      expect(() => auth.login('o@s.com', 'oldpass12'),
          throwsA(isA<AuthException>()));
    });

    test('legacy unsalted hashes still log in and are upgraded', () async {
      final legacy =
          '2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b';
      await Hive.box<User>(HiveBoxes.users).put(
          'old',
          User(
              id: 'old',
              name: 'Old',
              email: 'old@s.com',
              phone: '9000000002',
              passwordHash: legacy)); // sha256('secret')
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(authRepositoryProvider).login('old@s.com', 'secret');
      final stored = Hive.box<User>(HiveBoxes.users).get('old')!.passwordHash;
      expect(stored.startsWith('pbkdf2\$'), isTrue);
      expect(verifyPassword('secret', stored), isTrue);
    });
  });

  test('booking codes continue past the highest used sequence', () async {
    final year = DateTime.now().year;
    await Hive.box<Order>(HiveBoxes.orders).putAll({
      'a': Order(
          id: 'a',
          orderCode: 'PVG${year}0001',
          customerId: 'c',
          eventTypes: const [],
          totalAmount: 0,
          advanceAmount: 0),
      'b': Order(
          id: 'b',
          orderCode: 'PVG${year}0005',
          customerId: 'c',
          eventTypes: const [],
          totalAmount: 0,
          advanceAmount: 0),
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(orderProvider.notifier).nextOrderCode(), 'PVG${year}0006');
  });
}
