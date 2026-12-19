import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../crop_doctor/domain/crop_status.dart';
import '../../../crop_doctor/domain/scan_record.dart';
import '../../../diseases/domain/disease.dart';
import '../../../profile/domain/crop_type.dart';
import '../../../scheduler/domain/spray_task.dart';
import '../../../scheduler/presentation/scheduler_formatters.dart';
import '../../../weather/domain/karachi_time.dart';

/// Code-drawn stylized crop emblem per bundled crop ID (`crops.json`).
class CropIllustration extends StatelessWidget {
  const CropIllustration({
    super.key,
    required this.cropId,
    this.size = 46,
  });

  final String cropId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final type = CropType.fromId(cropId);
    final bgColor = switch (type) {
      CropType.wheat || CropType.maize => AppColors.accentSoft,
      CropType.rice || CropType.sugarcane => AppColors.primarySoft,
      CropType.cotton => AppColors.soilSoft,
      null => AppColors.primarySoft,
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: CustomPaint(
          painter: _CropIllustrationPainter(type: type),
        ),
      ),
    );
  }
}

class _CropIllustrationPainter extends CustomPainter {
  const _CropIllustrationPainter({required this.type});

  final CropType? type;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (type) {
      case CropType.wheat:
        _paintWheat(canvas, w, h);
      case CropType.rice:
        _paintRice(canvas, w, h);
      case CropType.cotton:
        _paintCotton(canvas, w, h);
      case CropType.sugarcane:
        _paintSugarcane(canvas, w, h);
      case CropType.maize:
        _paintMaize(canvas, w, h);
      case null:
        _paintSprout(canvas, w, h);
    }
  }

  void _paintWheat(Canvas canvas, double w, double h) {
    final stem = Paint()
      ..color = AppColors.soilBrown
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.5, h * 0.88), Offset(w * 0.5, h * 0.24), stem);

    final grain = Paint()..color = AppColors.accent;
    for (var i = 0; i < 4; i++) {
      final y = h * (0.64 - i * 0.11);
      canvas.save();
      canvas.translate(w * 0.37, y);
      canvas.rotate(-0.55);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * 0.15, height: h * 0.08),
        grain,
      );
      canvas.restore();

      canvas.save();
      canvas.translate(w * 0.63, y);
      canvas.rotate(0.55);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * 0.15, height: h * 0.08),
        grain,
      );
      canvas.restore();
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.21),
        width: w * 0.12,
        height: h * 0.15,
      ),
      grain,
    );
  }

  void _paintRice(Canvas canvas, double w, double h) {
    final stalk = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final panicle = Path()
      ..moveTo(w * 0.35, h * 0.86)
      ..quadraticBezierTo(w * 0.36, h * 0.30, w * 0.72, h * 0.42);
    canvas.drawPath(panicle, stalk);

    final grain = Paint()..color = AppColors.accent;
    final dots = [
      Offset(w * 0.48, h * 0.36),
      Offset(w * 0.57, h * 0.38),
      Offset(w * 0.65, h * 0.44),
      Offset(w * 0.53, h * 0.47),
      Offset(w * 0.62, h * 0.54),
      Offset(w * 0.71, h * 0.52),
    ];
    for (final d in dots) {
      canvas.drawOval(
        Rect.fromCenter(center: d, width: w * 0.12, height: h * 0.07),
        grain,
      );
    }
  }

  void _paintCotton(Canvas canvas, double w, double h) {
    final stem = Paint()
      ..color = AppColors.soilBrown
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.5, h * 0.88), Offset(w * 0.5, h * 0.58), stem);

    final calyx = Paint()..color = AppColors.primary;
    final sepal = Path()
      ..moveTo(w * 0.32, h * 0.60)
      ..lineTo(w * 0.5, h * 0.72)
      ..lineTo(w * 0.68, h * 0.60)
      ..close();
    canvas.drawPath(sepal, calyx);

    final puffBorder = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final puffFill = Paint()..color = Colors.white;

    for (final c in [
      Offset(w * 0.38, h * 0.47),
      Offset(w * 0.62, h * 0.47),
      Offset(w * 0.5, h * 0.34),
      Offset(w * 0.5, h * 0.51),
    ]) {
      canvas.drawCircle(c, w * 0.14, puffFill);
      canvas.drawCircle(c, w * 0.14, puffBorder);
    }
  }

  void _paintSugarcane(Canvas canvas, double w, double h) {
    final cane = Paint()
      ..color = AppColors.primaryLight
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.46, h * 0.88), Offset(w * 0.46, h * 0.24), cane);

    final node = Paint()
      ..color = AppColors.primaryDark
      ..strokeWidth = 1.6;
    for (var i = 0; i < 3; i++) {
      final y = h * (0.38 + i * 0.17);
      canvas.drawLine(Offset(w * 0.38, y), Offset(w * 0.54, y), node);
    }

    final leaf = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.48, h * 0.38)
        ..quadraticBezierTo(w * 0.72, h * 0.22, w * 0.80, h * 0.36),
      leaf,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.44, h * 0.54)
        ..quadraticBezierTo(w * 0.24, h * 0.38, w * 0.18, h * 0.50),
      leaf,
    );
  }

  void _paintMaize(Canvas canvas, double w, double h) {
    final cob = Paint()..color = AppColors.accent;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.45),
        width: w * 0.26,
        height: h * 0.50,
      ),
      cob,
    );

    final kernelDot = Paint()..color = AppColors.soilBrown.withValues(alpha: 0.35);
    for (var row = 0; row < 3; row++) {
      final y = h * (0.32 + row * 0.12);
      canvas.drawCircle(Offset(w * 0.46, y), 1.4, kernelDot);
      canvas.drawCircle(Offset(w * 0.54, y), 1.4, kernelDot);
    }

    final husk = Paint()..color = AppColors.primary;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.84)
        ..quadraticBezierTo(w * 0.24, h * 0.68, w * 0.32, h * 0.38)
        ..quadraticBezierTo(w * 0.42, h * 0.58, w * 0.5, h * 0.84)
        ..close(),
      husk,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.84)
        ..quadraticBezierTo(w * 0.76, h * 0.68, w * 0.68, h * 0.38)
        ..quadraticBezierTo(w * 0.58, h * 0.58, w * 0.5, h * 0.84)
        ..close(),
      husk,
    );
  }

  void _paintSprout(Canvas canvas, double w, double h) {
    final stem = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.5, h * 0.82), Offset(w * 0.5, h * 0.42), stem);
    final leaf = Paint()..color = AppColors.primaryLight;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.36, h * 0.42),
        width: w * 0.28,
        height: h * 0.16,
      ),
      leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.64, h * 0.38),
        width: w * 0.28,
        height: h * 0.16,
      ),
      leaf,
    );
  }

  @override
  bool shouldRepaint(covariant _CropIllustrationPainter oldDelegate) =>
      oldDelegate.type != type;
}

/// Horizontal strip of cards for the farmer's active crops with scan or spray status,
/// or a friendly empty "Add your crops" card that opens existing profile editing.
class MyCropsStrip extends StatelessWidget {
  const MyCropsStrip({
    super.key,
    required this.cropIds,
    this.cropStatuses = const <String, CropStatus>{},
    this.diseasesById = const <String, Disease>{},
    this.sprayTasks = const <SprayTask>[],
    this.activeLanguage = AppLanguage.english,
    this.onCropTap,
    this.onAddCropsTap,
  });

  final List<String> cropIds;
  final Map<String, CropStatus> cropStatuses;
  final Map<String, Disease> diseasesById;
  final List<SprayTask> sprayTasks;
  final AppLanguage activeLanguage;
  final void Function(String cropId, ScanRecord? latestScan)? onCropTap;
  final VoidCallback? onAddCropsTap;

  String _cropLabel(String cropId, AppLocalizations l10n) {
    final type = CropType.fromId(cropId);
    return switch (type) {
      CropType.wheat => l10n.cropWheat,
      CropType.rice => l10n.cropRice,
      CropType.cotton => l10n.cropCotton,
      CropType.sugarcane => l10n.cropSugarcane,
      CropType.maize => l10n.cropMaize,
      null => cropId,
    };
  }

  SprayTask? _nextSprayFor(String cropId) {
    SprayTask? best;
    for (final task in sprayTasks) {
      if (task.cropId != cropId) continue;
      if (task.status == SprayTaskStatus.completed ||
          task.status == SprayTaskStatus.cancelled) {
        continue;
      }
      if (best == null || task.scheduledDate.isBefore(best.scheduledDate)) {
        best = task;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (cropIds.isEmpty) {
      return AppCard.outlined(
        key: const ValueKey('home_empty_crops_card'),
        backgroundColor: AppColors.surfaceWarm,
        borderColor: AppColors.border,
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        onTap: onAddCropsTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const IconBadge(
                  icon: Icons.eco_rounded,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primarySoft,
                  size: IconBadgeSize.lg,
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeAddCropsTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.homeAddCropsSubtitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (onAddCropsTap != null) ...[
              const SizedBox(height: AppTokens.spaceMd),
              SecondaryButton(
                key: const ValueKey('home_add_crops_cta'),
                label: l10n.homeAddCropsCta,
                icon: Icons.add_rounded,
                onPressed: onAddCropsTap,
              ),
            ],
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cropIds.length; i++) ...[
              Builder(
                builder: (context) {
                  final cropId = cropIds[i];
                  final label = _cropLabel(cropId, l10n);
                  final status = cropStatuses[cropId];
                  final latestScan = status?.latestScan;
                  final nextSpray = _nextSprayFor(cropId);
                  final (
                    badgeBg,
                    badgeBorder,
                    badgeFg,
                    badgeIcon,
                    badgeText,
                  ) = _statusBadgeStyle(
                    status: status,
                    nextSpray: nextSpray,
                    l10n: l10n,
                  );

                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 162,
                      maxWidth: 220,
                    ),
                    child: AppCard.tinted(
                      key: ValueKey('home_crop_card_$cropId'),
                      backgroundColor: AppColors.surfaceWarm,
                      borderColor: AppColors.border,
                      elevation: AppElevationLevel.none,
                      padding: const EdgeInsets.all(AppTokens.spaceMd),
                      onTap: onCropTap == null
                          ? null
                          : () => onCropTap!(cropId, latestScan),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CropIllustration(cropId: cropId, size: 48),
                          const SizedBox(height: AppTokens.spaceSmMd),
                          Text(
                            label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceSm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(
                                AppTokens.pillRadius,
                              ),
                              border: Border.all(color: badgeBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  badgeIcon,
                                  size: 15,
                                  color: badgeFg,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    badgeText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontSize: 13,
                                      color: badgeFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (i < cropIds.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      ),
    );
  }

  (Color, Color, Color, IconData, String) _statusBadgeStyle({
    required CropStatus? status,
    required SprayTask? nextSpray,
    required AppLocalizations l10n,
  }) {
    if (status != null && status.state != CropHealthState.none) {
      switch (status.state) {
        case CropHealthState.none:
          break;
        case CropHealthState.healthy:
          return (
            AppColors.primarySoft,
            AppColors.primary.withValues(alpha: 0.4),
            AppColors.primaryDark,
            Icons.check_circle_rounded,
            l10n.homeCropStatusHealthy,
          );
        case CropHealthState.needsAttention:
          final diseaseId = status.latestScan?.diseaseId;
          final diseaseName =
              diseaseId != null && diseasesById.containsKey(diseaseId)
                  ? diseasesById[diseaseId]!.names.resolve(activeLanguage)
                  : l10n.cropDoctorOutcomeDiseased;
          return (
            AppColors.warningSoft,
            AppColors.warningRed.withValues(alpha: 0.45),
            AppColors.warningText,
            Icons.warning_amber_rounded,
            l10n.homeCropStatusNeedsAttention(diseaseName),
          );
        case CropHealthState.unsure:
          return (
            AppColors.accentSoft,
            AppColors.accent.withValues(alpha: 0.65),
            AppColors.soilBrown,
            Icons.help_outline_rounded,
            l10n.cropDoctorOutcomeNotSure,
          );
      }
    }

    if (nextSpray != null) {
      final dateLabel = SchedulerFormatters.shortDateWithWeekday(
        KarachiTime.karachiDay(nextSpray.scheduledDate),
        activeLanguage,
        l10n,
      );
      return (
        AppColors.primarySoft,
        AppColors.primary.withValues(alpha: 0.35),
        AppColors.primaryDark,
        Icons.event_available_rounded,
        l10n.homeCropStatusNextSpray(dateLabel),
      );
    }

    return (
      AppColors.surfaceTint,
      AppColors.border,
      AppColors.textSecondary,
      Icons.document_scanner_outlined,
      l10n.noScansYet,
    );
  }
}
