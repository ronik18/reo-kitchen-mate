import 'package:flutter_test/flutter_test.dart';
import 'package:kitchen_mate/prediction.dart';
void main() {
  test('no invented estimate with sparse history', () {
    expect(predictStock(quantity: 5, observations: [], now: DateTime(2026)).daysRemaining, isNull);
  });
  test('zero recorded quantity is actionable', () {
    expect(predictStock(quantity: 0, observations: [], now: DateTime(2026)).mightRunOut, isTrue);
  });
  test('measured decline predicts remaining days', () {
    final d = DateTime(2026, 1, 1);
    final p = predictStock(quantity: 1, observations: [(at:d,quantity:3),(at:d.add(const Duration(days:1)),quantity:2),(at:d.add(const Duration(days:2)),quantity:1)], now:d.add(const Duration(days:2)));
    expect(p.daysRemaining, 1);
  });
}
