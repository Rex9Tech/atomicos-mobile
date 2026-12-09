import 'package:atomicos_mobile/helpers/credits.helper.dart';
import 'package:atomicos_mobile/modules/payment/models/product.model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatCredits', () {
    test('omits trailing decimals for whole integers', () {
      expect(formatCredits(0), '0');
      expect(formatCredits(-0.0), '0');
      expect(formatCredits(9), '9');
      expect(formatCredits(480), '480');
      expect(formatCredits(5760), '5,760');
    });

    test('caps single-digit values under 10 to 4 decimal places without trailing zeros', () {
      expect(formatCredits(9.4998), '9.4998');
      expect(formatCredits(9.41264), '9.4126');
      expect(formatCredits(0.0042), '0.0042');
      expect(formatCredits(9.5000), '9.5');
      expect(formatCredits(-0.5255), '-0.5255');
    });

    test('caps two-digit values 10 to <100 to 3 decimal places without trailing zeros', () {
      expect(formatCredits(12.3456), '12.346');
      expect(formatCredits(99.9994), '99.999');
    });

    test('caps values 100 and above to 2 decimal places without trailing zeros', () {
      expect(formatCredits(100.4567), '100.46');
      expect(formatCredits(1250.5), '1,250.5');
      expect(formatCredits(100.004), '100');
    });
  });

  group('ProductModel credits and meeting estimates', () {
    test('calculates monthly and yearly estimated meeting minutes', () {
      final monthly = ProductModel(
        id: 'p_month',
        name: 'Monthly',
        description: 'Monthly plan',
        price: '\$25.00',
        unitAmount: 2500,
        credits: 480,
        currency: 'usd',
        interval: 'month',
        periodLabel: 'month',
        recurring: true,
        active: true,
      );

      expect(monthly.hasCredits, isTrue);
      expect(monthly.formattedCredits, '480');
      expect(monthly.estimatedMeetingMinutes, 4800);
      expect(monthly.formattedMeetingDuration, '4,800 min (80 hrs)');

      final yearly = ProductModel(
        id: 'p_year',
        name: 'Yearly',
        description: 'Yearly plan',
        price: '\$240.00',
        unitAmount: 24000,
        credits: 5760,
        currency: 'usd',
        interval: 'year',
        periodLabel: 'year',
        recurring: true,
        active: true,
      );

      expect(yearly.formattedCredits, '5,760');
      expect(yearly.estimatedMeetingMinutes, 57600);
      expect(yearly.formattedMeetingDuration, '57,600 min (960 hrs)');
    });
  });
}
