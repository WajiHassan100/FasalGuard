import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../features/diseases/domain/treatment.dart';
import '../../features/weather/domain/karachi_time.dart';
import 'demo_data_label.dart';
import 'status_banner.dart';

/// Shows expert verification attribution when a [Treatment] has been verified,
/// or falls back to [DemoDataLabel] with [unverifiedLabel].
class TreatmentVerificationBanner extends StatelessWidget {
  const TreatmentVerificationBanner({
    super.key,
    required this.treatment,
    required this.unverifiedLabel,
  });

  final Treatment treatment;
  final String unverifiedLabel;

  static final DateFormat _dateFormat = DateFormat('d MMM yyyy');

  /// Formats [instant] in Asia/Karachi calendar day for verified badges.
  static String formatKarachiDate(DateTime? instant) {
    if (instant == null) return '-';
    final day = KarachiTime.karachiDay(instant);
    return _dateFormat.format(day);
  }

  @override
  Widget build(BuildContext context) {
    if (treatment.verified) {
      final l10n = context.l10n;
      final verifier = (treatment.verifiedBy ?? '').trim();
      final displayName = verifier.isEmpty ? '-' : verifier;
      final dateText = formatKarachiDate(treatment.verifiedAt);
      return StatusBanner(
        key: const ValueKey('treatment_verified_banner'),
        tone: StatusBannerTone.good,
        icon: Icons.verified_outlined,
        message: l10n.treatmentVerifiedBy(displayName, dateText),
      );
    }

    return DemoDataLabel(label: unverifiedLabel);
  }
}
