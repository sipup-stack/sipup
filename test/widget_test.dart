// Unit tests for SipUp business rules (cart fees, subscription maths,
// formatting, validation). Run with `flutter test`.
//
// The old default "counter" test was removed: it referenced a counter app
// that never existed in SipUp and always failed.

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';

void main() {
  group('RupeeFormat', () {
    test('uses Indian digit grouping', () {
      expect(40.rupee, '₹40');
      expect(4350.rupee, '₹4,350');
      expect(125000.rupee, '₹1,25,000');
    });
  });

  group('Validators', () {
    test('mobile must be 10 digits starting 6-9', () {
      expect(Validators.mobile('9876543210'), isNull);
      expect(Validators.mobile('12345'), isNotNull);
      expect(Validators.mobile('1234567890'), isNotNull);
    });

    test('vehicle number accepts standard and BH formats', () {
      expect(Validators.vehicleNumber('CG04 AB 1234'), isNull);
      expect(Validators.vehicleNumber('22BH1234AA'), isNull);
      expect(Validators.vehicleNumber('1234'), isNotNull);
    });

    test('GSTIN is optional but validated when given', () {
      expect(Validators.optionalGstin(''), isNull);
      expect(Validators.optionalGstin('22AAAAA0000A1Z5'), isNull);
      expect(Validators.optionalGstin('ABC'), isNotNull);
    });
  });

  group('Subscription maths', () {
    test('3 months alternate days = 45 deliveries', () {
      expect(DeliveryFrequency.alternateDays.deliveriesIn(3), 45);
      expect(DeliveryFrequency.daily.deliveriesIn(3), 90);
      expect(DeliveryFrequency.weekly.deliveriesIn(3), 12);
    });
  });

  group('CartController', () {
    const bottle = Product(id: 'b', brand: 'Kinley', sizeMl: 1000, price: 20);
    late CartController cart;

    setUp(() {
      Get.testMode = true;
      cart = CartController();
    });

    test('charges distance fee below free-delivery threshold', () {
      cart.add(bottle);
      expect(cart.itemTotal, 20);
      expect(cart.deliveryFee, AppConstants.deliveryFeeUpTo1Km);
      expect(cart.toPay, 20 + AppConstants.deliveryFeeUpTo1Km);
    });

    test('free delivery at or above threshold', () {
      cart.addAll(bottle, 5); // ₹100
      expect(cart.deliveryFee, 0);
      expect(cart.amountForFreeDelivery, 0);
    });

    test('remove decrements and finally drops the line', () {
      cart.addAll(bottle, 2);
      cart.remove(bottle);
      expect(cart.quantityOf(bottle), 1);
      cart.remove(bottle);
      expect(cart.isEmpty, isTrue);
    });
  });
}
