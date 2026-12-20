import 'package:flutter/foundation.dart';

import 'order.dart';

/// Immutable merchant wallet account metadata for manual wallet transfers.
@immutable
class PaymentAccountInfo {
  const PaymentAccountInfo({
    required this.method,
    required this.providerLabel,
    required this.accountTitle,
    required this.accountNumber,
    required this.assetBaseName,
    required this.bundledAssetPath,
  });

  final PaymentMethod method;
  final String providerLabel;
  final String accountTitle;
  final String accountNumber;
  final String assetBaseName;
  final String bundledAssetPath;
}

/// Official FasalGuard payment accounts and WhatsApp verification destination.
abstract final class PaymentAccounts {
  PaymentAccounts._();

  static const String whatsAppLocalNumber = '03169000344';
  static const String whatsAppDisplay = '0316-9000344';
  static const String whatsAppWaMeDigits = '923169000344';

  static const PaymentAccountInfo jazzCash = PaymentAccountInfo(
    method: PaymentMethod.jazzCash,
    providerLabel: 'JazzCash',
    accountTitle: 'Waji ul Hassan',
    accountNumber: '03325361032',
    assetBaseName: 'jazzcash',
    bundledAssetPath: 'assets/images/payments/jazzcash.png',
  );

  static const PaymentAccountInfo easyPaisa = PaymentAccountInfo(
    method: PaymentMethod.easyPaisa,
    providerLabel: 'EasyPaisa',
    accountTitle: 'Ijaz Hussain',
    accountNumber: '03494758708',
    assetBaseName: 'easypaisa',
    bundledAssetPath: 'assets/images/payments/easypaisa.jpg',
  );

  static PaymentAccountInfo? forMethod(PaymentMethod method) {
    return switch (method) {
      PaymentMethod.jazzCash => jazzCash,
      PaymentMethod.easyPaisa => easyPaisa,
      PaymentMethod.cashOnDelivery => null,
    };
  }

  /// Builds a WhatsApp deep-link carrying the order ID and payment details.
  static Uri buildWhatsAppPaymentUri({
    required Order order,
    required String cityName,
  }) {
    final account = forMethod(order.paymentMethod);
    final lines = <String>[
      'Assalam o Alaikum! Sending payment screenshot for FasalGuard order.',
      'Order ID: ${order.id}',
      'Amount: Rs. ${order.total}',
      if (account != null) ...[
        'Method: ${account.providerLabel}',
        'Account: ${account.accountTitle} (${account.accountNumber})',
      ],
      if (cityName.trim().isNotEmpty) 'City: ${cityName.trim()}',
    ];
    return Uri.https(
      'wa.me',
      '/$whatsAppWaMeDigits',
      <String, String>{'text': lines.join('\n')},
    );
  }

  /// Builds a WhatsApp deep-link for Pro subscription payment screenshot review.
  static Uri buildProWhatsAppUri({
    required String requestId,
    required PaymentMethod method,
    required int amountPkr,
    String? cityName,
  }) {
    final account = forMethod(method);
    final lines = <String>[
      'Assalam o Alaikum! Sending payment screenshot for FasalGuard Pro Plan.',
      'Request ID: $requestId',
      'Plan: FasalGuard Pro (1 Month)',
      'Amount: Rs. $amountPkr',
      if (account != null) ...[
        'Method: ${account.providerLabel}',
        'Account: ${account.accountTitle} (${account.accountNumber})',
      ],
      if (cityName != null && cityName.trim().isNotEmpty)
        'City: ${cityName.trim()}',
    ];
    return Uri.https(
      'wa.me',
      '/$whatsAppWaMeDigits',
      <String, String>{'text': lines.join('\n')},
    );
  }
}
