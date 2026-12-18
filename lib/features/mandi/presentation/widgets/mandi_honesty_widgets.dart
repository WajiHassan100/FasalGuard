import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/data_origin.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../domain/mandi_rate.dart';

/// Shared display helpers and widgets communicating Mandi origin, source, and staleness.
abstract final class MandiSourceDisplay {
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy');

  /// Formats [date] in Asia/Karachi calendar date with Western digits.
  static String shortDate(DateTime date) {
    return _shortDateFormat.format(KarachiTime.karachiDay(date));
  }

  /// Localized human label for a [MandiPriceSource].
  static String sourceLabel(AppLocalizations l10n, MandiPriceSource source) {
    return switch (source) {
      MandiPriceSource.adminManual => l10n.mandiSourceAdminManual,
      MandiPriceSource.demoGenerator => l10n.mandiSourceDemoGenerator,
      MandiPriceSource.amisImport => l10n.mandiSourceAmisImport,
    };
  }
}

/// Renders the shared [DataOriginBadge], optional demo strip when demo data is shown,
/// and the > 3-day stale warning banner when [currentRate] is stale.
class MandiHonestyHeader extends StatelessWidget {
  const MandiHonestyHeader({
    super.key,
    required this.origin,
    this.currentRate,
  });

  final DataOrigin origin;
  final MandiRate? currentRate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showDemoStrip = (currentRate?.isDemo == true) ||
        origin.type == DataOriginType.bundledFallback;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: DataOriginBadge(
            key: const ValueKey('mandi_data_origin_badge'),
            origin: origin,
          ),
        ),
        if (showDemoStrip) ...[
          const SizedBox(height: AppTokens.spaceXs + 2),
          DemoDataLabel(label: l10n.mandiDemoStrip),
        ],
        if (currentRate != null && currentRate!.isStale) ...[
          const SizedBox(height: AppTokens.spaceSm),
          StatusBanner(
            key: const ValueKey('mandi_stale_banner'),
            tone: StatusBannerTone.warning,
            icon: Icons.schedule_rounded,
            message: l10n.mandiStaleWarningBanner(
              MandiSourceDisplay.shortDate(currentRate!.asOf),
            ),
          ),
        ],
      ],
    );
  }
}

/// Concise source & recorded-date attribution line for a [MandiRate].
class MandiSourceLine extends StatelessWidget {
  const MandiSourceLine({
    super.key,
    required this.rate,
  });

  final MandiRate rate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sourceBase = MandiSourceDisplay.sourceLabel(l10n, rate.source);
    final customNote = rate.sourceNote?.trim();
    final sourceText = (customNote != null &&
            customNote.isNotEmpty &&
            customNote.toLowerCase() != sourceBase.toLowerCase() &&
            customNote.toLowerCase() != 'demo_generator')
        ? '$sourceBase ($customNote)'
        : sourceBase;
    final dateText = MandiSourceDisplay.shortDate(rate.asOf);

    final text = rate.isStale
        ? '${l10n.mandiLastRecordedDate(dateText)} • ${l10n.mandiSourceLine(sourceText, dateText)}'
        : l10n.mandiSourceLine(sourceText, dateText);

    return Text(
      text,
      key: const ValueKey('mandi_source_line'),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: rate.isStale
                ? AppColors.warningText
                : AppColors.textSecondary,
            fontWeight: rate.isStale ? FontWeight.w700 : FontWeight.w500,
          ),
    );
  }
}
