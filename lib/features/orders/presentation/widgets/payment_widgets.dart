import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../store/presentation/widgets/product_visual_tile.dart';
import '../../domain/order.dart';
import '../../domain/payment_accounts.dart';

const List<String> _kPaymentLogoExtensions = <String>[
  '.png',
  '.webp',
  '.jpg',
];

/// Pure helper resolving a bundled logo under `assets/images/payments/` if present.
String? resolvePaymentLogoAssetPath(
  PaymentMethod method,
  Iterable<String> assetKeys,
) {
  final baseName = PaymentAccounts.forMethod(method)?.assetBaseName;
  if (baseName == null) return null;
  final set = assetKeys is Set<String> ? assetKeys : assetKeys.toSet();
  for (final ext in _kPaymentLogoExtensions) {
    final candidate = 'assets/images/payments/$baseName$ext';
    if (set.contains(candidate)) return candidate;
  }
  return null;
}

/// Displays a real bundled EasyPaisa / JazzCash image asset when placed under
/// `assets/images/payments/`, falling back cleanly to crisp brand emblems.
class PaymentMethodLogo extends StatefulWidget {
  const PaymentMethodLogo({
    super.key,
    required this.method,
    this.size = 44,
    this.overrideAssetKeys,
  });

  final PaymentMethod method;
  final double size;
  final Set<String>? overrideAssetKeys;

  @override
  State<PaymentMethodLogo> createState() => _PaymentMethodLogoState();
}

class _PaymentMethodLogoState extends State<PaymentMethodLogo> {
  Set<String>? _assetKeys;

  @override
  void initState() {
    super.initState();
    _assetKeys =
        widget.overrideAssetKeys ?? ProductAssetManifestCache.peekCachedKeys();
    if (_assetKeys == null && widget.method.requiresManualVerification) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadManifest();
      });
    }
  }

  Future<void> _loadManifest() async {
    if (!mounted) return;
    final keys = await ProductAssetManifestCache.loadAssetKeys(
      DefaultAssetBundle.of(context),
    );
    if (!mounted) return;
    setState(() => _assetKeys = keys);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final radius = BorderRadius.circular(12);

    if (widget.method == PaymentMethod.cashOnDelivery) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: radius,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
        ),
        child: const Icon(
          Icons.payments_outlined,
          color: AppColors.primaryDark,
          size: 24,
        ),
      );
    }

    final assetKeys = widget.overrideAssetKeys ?? _assetKeys;
    final assetPath = assetKeys == null
        ? null
        : resolvePaymentLogoAssetPath(widget.method, assetKeys);

    if (assetPath != null) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: radius,
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _FallbackBrandEmblem(
              method: widget.method,
              size: size,
            ),
          ),
        ),
      );
    }

    return _FallbackBrandEmblem(method: widget.method, size: size);
  }
}

class _FallbackBrandEmblem extends StatelessWidget {
  const _FallbackBrandEmblem({
    required this.method,
    required this.size,
  });

  final PaymentMethod method;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isJazzCash = method == PaymentMethod.jazzCash;
    final bgColor = isJazzCash ? AppColors.warningRed : AppColors.primary;
    final badgeAccent = isJazzCash ? AppColors.accent : AppColors.primarySoft;
    final code = isJazzCash ? 'JC' : 'ep';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: badgeAccent, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        code,
        textDirection: TextDirection.ltr,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
      ),
    );
  }
}

/// Renders the selected mobile-wallet merchant title, copyable account number,
/// and WhatsApp screenshot verification instructions.
class PaymentAccountInstructionsCard extends StatelessWidget {
  const PaymentAccountInstructionsCard({
    super.key,
    required this.account,
    this.amountPkr,
    this.copyButtonKey,
  });

  final PaymentAccountInfo account;
  final int? amountPkr;
  final Key? copyButtonKey;

  Future<void> _copyAccountNumber(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: account.accountNumber));
    if (!context.mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.paymentAccountCopied(account.accountNumber)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isJazzCash = account.method == PaymentMethod.jazzCash;

    return AppCard(
      variant: AppCardVariant.tinted,
      backgroundColor: isJazzCash
          ? AppColors.accentSoft.withValues(alpha: 0.7)
          : AppColors.primarySoft.withValues(alpha: 0.7),
      borderColor: isJazzCash
          ? AppColors.accent.withValues(alpha: 0.55)
          : AppColors.primary.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PaymentMethodLogo(method: account.method, size: 44),
              const SizedBox(width: AppTokens.spaceSm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.providerLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.paymentSendToAccountHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          _DetailRow(
            label: l10n.paymentAccountTitleLabel,
            value: account.accountTitle,
          ),
          const SizedBox(height: AppTokens.spaceXs + 2),
          Row(
            children: [
              Expanded(
                child: _DetailRow(
                  label: l10n.paymentAccountNumberLabel,
                  value: account.accountNumber,
                  forceLtr: true,
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              OutlinedButton.icon(
                key: copyButtonKey,
                onPressed: () => _copyAccountNumber(context),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(l10n.paymentCopyNumberButton),
              ),
            ],
          ),
          if (amountPkr != null) ...[
            const SizedBox(height: AppTokens.spaceXs + 2),
            _DetailRow(
              label: l10n.cartTotal,
              value: 'Rs. $amountPkr',
              forceLtr: true,
            ),
          ],
          const SizedBox(height: AppTokens.spaceSm),
          StatusBanner(
            tone: StatusBannerTone.info,
            icon: Icons.chat_outlined,
            message: l10n.paymentWhatsAppInstruction(
              PaymentAccounts.whatsAppDisplay,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.forceLtr = false,
  });

  final String label;
  final String value;
  final bool forceLtr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          textDirection: forceLtr ? TextDirection.ltr : null,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
