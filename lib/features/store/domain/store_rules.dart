import 'package:intl/intl.dart';

/// Centralized demo rules and formatting helpers for the Agri-Store and Checkout.
abstract final class StoreRules {
  StoreRules._();

  static const bool isDemoStore = true;

  /// Flat demo delivery fee in PKR when subtotal is below [freeDeliveryThresholdPkr].
  static const int demoDeliveryFeePkr = 150;

  /// Subtotal threshold in PKR at or above which demo delivery is free.
  static const int freeDeliveryThresholdPkr = 5000;

  static const int maxQuantityPerItem = 10;
  static const int minAddressLength = 5;

  static final NumberFormat _numberFormatter = NumberFormat('#,##0', 'en_US');

  /// Computes the demo delivery fee in PKR for a given [subtotalPkr].
  static int deliveryFeeForSubtotal(int subtotalPkr) {
    if (subtotalPkr <= 0) return 0;
    if (subtotalPkr >= freeDeliveryThresholdPkr) return 0;
    return demoDeliveryFeePkr;
  }

  /// Remaining PKR needed to unlock free delivery (0 when already free or empty).
  static int freeDeliveryRemainingFor(int subtotalPkr) {
    if (subtotalPkr <= 0) return 0;
    if (subtotalPkr >= freeDeliveryThresholdPkr) return 0;
    return freeDeliveryThresholdPkr - subtotalPkr;
  }

  /// Formats an integer PKR amount with thousands separators and Western digits.
  static String formatNumber(int amount) {
    return _numberFormatter.format(amount);
  }

  /// Formats an integer PKR amount with an explicit currency label (e.g. `Rs. 1,250`).
  static String formatPkr(int amount, {String currencyLabel = 'Rs.'}) {
    return '$currencyLabel ${formatNumber(amount)}';
  }
}
