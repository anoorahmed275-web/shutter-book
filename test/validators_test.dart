import 'package:flutter_test/flutter_test.dart';
import 'package:pvg_app/utils/validators.dart';

void main() {
  test('email', () {
    expect(Validators.email('noor@studio.com'), isNull);
    expect(Validators.email('bademail'), isNotNull);
    expect(Validators.email('noor@test'), isNotNull);
    expect(Validators.email(''), 'This field is required');
  });

  test('phone', () {
    expect(Validators.phone('9876543210'), isNull);
    expect(Validators.phone('+91 98765-43210'), isNull);
    expect(Validators.phone('12'), isNotNull);
    expect(Validators.phone('abc'), isNotNull);
    expect(Validators.phone('98765abc10'), isNotNull);
  });

  test('password', () {
    expect(Validators.password('secret12'), isNull);
    expect(Validators.password('secret1'), isNotNull);
    expect(Validators.password('a'), isNotNull);
  });

  test('samePhone ignores formatting and country code', () {
    expect(Validators.samePhone('+91 98765 43210', '9876543210'), isTrue);
    expect(Validators.samePhone('9876543210', '9123456789'), isFalse);
  });
}
