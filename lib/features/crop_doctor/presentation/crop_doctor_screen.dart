import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../diseases/domain/disease.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../profile/presentation/plan_providers.dart';
import '../domain/diagnosis_model.dart';
import '../domain/image_picker_service.dart';
import '../domain/scan_quota.dart';
import '../domain/scan_record.dart';
import 'crop_doctor_providers.dart';
import 'diagnosis_flow_controller.dart';

/// Screen 6: Crop Doctor capture screen with quota bar, crop selector, framing
/// guide, privacy consent sheet, and recent local scan history.
class CropDoctorScreen extends ConsumerStatefulWidget {
  const CropDoctorScreen({super.key});

  @override
  ConsumerState<CropDoctorScreen> createState() => _CropDoctorScreenState();
}

class _CropDoctorScreenState extends ConsumerState<CropDoctorScreen> {
  String? _selectedCropId;
  bool _isPicking = false;
  bool _permissionDenied = false;
  bool _hasPickError = false;

  List<String> _availableCrops() {
    final profile = ref.read(farmProfileProvider);
    if (profile != null && profile.crops.isNotEmpty) {
      return profile.crops;
    }
    return CropType.values.map((c) => c.id).toList(growable: false);
  }

  String _resolvedCropId(List<String> available) {
    if (_selectedCropId != null && available.contains(_selectedCropId)) {
      return _selectedCropId!;
    }
    return available.first;
  }

  Future<void> _onPickPressed({required bool fromCamera}) async {
    if (_isPicking) return;
    final quota = ref.read(scanQuotaProvider);
    if (!quota.canScan) return;

    final consentAccepted = ref.read(aiPhotoConsentProvider);
    if (!consentAccepted) {
      final confirmed = await _showConsentBottomSheet();
      if (!mounted || confirmed != true) return;
      await ref.read(aiPhotoConsentProvider.notifier).accept();
    }

    if (!mounted) return;
    await _pickAndStartScan(fromCamera: fromCamera);
  }

  Future<bool?> _showConsentBottomSheet() {
    final l10n = context.l10n;
    return showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.cardRadius),
        ),
      ),
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.privacy_tip_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm + 4),
                    Expanded(
                      child: Text(
                        l10n.cropDoctorConsentTitle,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Text(
                  l10n.cropDoctorConsentBody,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                PrimaryButton(
                  key: const ValueKey('crop_doctor_consent_accept'),
                  label: l10n.cropDoctorConsentAccept,
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () => Navigator.of(sheetCtx).pop(true),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                SecondaryButton(
                  key: const ValueKey('crop_doctor_consent_cancel'),
                  label: l10n.cropDoctorConsentCancel,
                  onPressed: () => Navigator.of(sheetCtx).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndStartScan({required bool fromCamera}) async {
    setState(() {
      _isPicking = true;
      _permissionDenied = false;
      _hasPickError = false;
    });

    final outcome = await ref
        .read(imagePickerServiceProvider)
        .pickLeafPhoto(fromCamera: fromCamera);

    if (!mounted) return;
    setState(() => _isPicking = false);

    switch (outcome) {
      case PickImageSuccess(:final bytes, :final mimeType, :final fileExtension):
        final available = _availableCrops();
        final cropId = _resolvedCropId(available);
        final scanId = ref.read(diagnosisFlowControllerProvider.notifier).startScan(
          bytes: bytes,
          mimeType: mimeType,
          fileExtension: fileExtension,
          cropId: cropId,
        );
        context.push(AppRoutes.cropDoctorResultPath(scanId));
      case PickImageCancelled():
        break;
      case PickImagePermissionDenied():
        setState(() => _permissionDenied = true);
      case PickImageFailure():
        setState(() => _hasPickError = true);
    }
  }

  Future<void> _confirmAndDeleteScan(ScanRecord scan) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.cropDoctorDeleteConfirmTitle),
        content: Text(l10n.cropDoctorDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.warningText),
            child: Text(l10n.cropDoctorDeleteScan),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await ref.read(scanRecordsProvider.notifier).deleteRecord(scan.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = ref.watch(localeControllerProvider);
    final theme = Theme.of(context);
    final quota = ref.watch(scanQuotaProvider);
    final effectivePlan = ref.watch(effectiveUserPlanProvider);
    final profile = ref.watch(farmProfileProvider);
    final availableCrops = (profile != null && profile.crops.isNotEmpty)
        ? profile.crops
        : CropType.values.map((c) => c.id).toList(growable: false);
    final selectedCropId = _resolvedCropId(availableCrops);
    final scansAsync = ref.watch(scanRecordsProvider);
    final diseasesById = ref.watch(cropDoctorDiseaseMapProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.shell(title: l10n.cropDoctorFullTitle),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            AppTokens.spaceMd,
            100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _QuotaBannerCard(
                quota: quota,
                isDemoPro: effectivePlan.isDemoProActive,
                onGoPro: () => context.go(AppRoutes.profile),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text(
                l10n.cropDoctorSelectCropLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: [
                  for (final cropId in availableCrops)
                    ChoiceChip(
                      selected: cropId == selectedCropId,
                      showCheckmark: true,
                      label: Text(
                        MandiFormatters.fallbackCropName(cropId, l10n, lang),
                      ),
                      onSelected: (_) {
                        setState(() => _selectedCropId = cropId);
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              _LeafViewfinderCard(
                hint: l10n.cropDoctorViewfinderHint,
                tips: l10n.cropDoctorPhotoTips,
                flashNote: l10n.cropDoctorCameraFlashNote,
              ),
              if (_permissionDenied) ...[
                const SizedBox(height: AppTokens.spaceMd),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  message:
                      '${l10n.cropDoctorPermissionDeniedTitle}\n${l10n.cropDoctorPermissionDeniedBody}',
                ),
              ],
              if (_hasPickError) ...[
                const SizedBox(height: AppTokens.spaceMd),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  message: l10n.cropDoctorPickError,
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              PrimaryButton(
                key: const ValueKey('crop_doctor_take_photo'),
                label: l10n.cropDoctorTakePhoto,
                icon: Icons.camera_alt_rounded,
                isLoading: _isPicking,
                onPressed: quota.canScan && !_isPicking
                    ? () => _onPickPressed(fromCamera: true)
                    : null,
              ),
              const SizedBox(height: AppTokens.spaceSm + 4),
              SecondaryButton(
                key: const ValueKey('crop_doctor_choose_gallery'),
                label: l10n.cropDoctorChooseGallery,
                icon: Icons.photo_library_outlined,
                onPressed: quota.canScan && !_isPicking
                    ? () => _onPickPressed(fromCamera: false)
                    : null,
              ),
              const SizedBox(height: AppTokens.spaceLg),
              SectionHeader(title: l10n.cropDoctorRecentScansTitle),
              const SizedBox(height: AppTokens.spaceSm),
              scansAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppTokens.spaceMd),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, _) => AppCard(
                  child: Text(
                    l10n.cropDoctorRecentEmpty,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                data: (scans) {
                  if (scans.isEmpty) {
                    return AppCard(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: AppColors.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.history_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm + 4),
                          Expanded(
                            child: Text(
                              l10n.cropDoctorRecentEmpty,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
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
                          for (var i = 0; i < scans.length; i++) ...[
                            _RecentScanCard(
                              scan: scans[i],
                              disease: scans[i].diseaseId != null
                                  ? diseasesById[scans[i].diseaseId]
                                  : null,
                              activeLanguage: lang,
                              onTap: () => context.push(
                                AppRoutes.cropDoctorResultPath(scans[i].id),
                              ),
                              onDelete: () => _confirmAndDeleteScan(scans[i]),
                            ),
                            if (i < scans.length - 1)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuotaBannerCard extends StatelessWidget {
  const _QuotaBannerCard({
    required this.quota,
    required this.isDemoPro,
    required this.onGoPro,
  });

  final ScanQuotaStatus quota;
  final bool isDemoPro;
  final VoidCallback onGoPro;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (quota.isUnlimited) {
      return StatusBanner(
        tone: isDemoPro ? StatusBannerTone.caution : StatusBannerTone.good,
        icon: Icons.workspace_premium_rounded,
        message: isDemoPro
            ? l10n.cropDoctorDemoProUnlimited
            : l10n.cropDoctorProUnlimited,
      );
    }

    if (!quota.canScan) {
      return StatusBanner(
        tone: StatusBannerTone.warning,
        icon: Icons.lock_clock_rounded,
        message:
            '${l10n.cropDoctorQuotaExhaustedTitle}\n${l10n.cropDoctorQuotaExhaustedBody(quota.monthlyLimit)}',
        trailing: TextButton(
          key: const ValueKey('crop_doctor_go_pro_cta'),
          onPressed: onGoPro,
          child: Text(l10n.cropDoctorGoPro),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm + 4,
      ),
      borderColor: AppColors.primary.withValues(alpha: 0.25),
      backgroundColor: AppColors.primarySoft,
      child: Row(
        children: [
          const Icon(
            Icons.biotech_rounded,
            size: 22,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppTokens.spaceSm + 2),
          Expanded(
            child: Text(
              l10n.cropDoctorFreeScansLeft(quota.remaining, quota.monthlyLimit),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceSm),
          FilledButton.tonal(
            key: const ValueKey('crop_doctor_go_pro_cta'),
            onPressed: onGoPro,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accentSoft,
              foregroundColor: AppColors.soilBrown,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.chipRadius),
                side: const BorderSide(color: AppColors.accent),
              ),
            ),
            child: Text(
              l10n.cropDoctorGoPro,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeafViewfinderCard extends StatelessWidget {
  const _LeafViewfinderCard({
    required this.hint,
    required this.tips,
    required this.flashNote,
  });

  final String hint;
  final String tips;
  final String flashNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.weatherClearGradient,
        ),
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        boxShadow: AppTokens.cardShadow,
      ),
      child: CustomPaint(
        painter: _ViewfinderBracketsPainter(
          bracketColor: AppColors.accent,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceLg,
            vertical: AppTokens.spaceLg,
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.eco_rounded,
                  size: 38,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                tips,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceSm + 4,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.flash_auto_rounded,
                      size: 15,
                      color: AppColors.accentSoft,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        flashNote,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewfinderBracketsPainter extends CustomPainter {
  const _ViewfinderBracketsPainter({required this.bracketColor});

  final Color bracketColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = bracketColor.withValues(alpha: 0.85)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const inset = 14.0;
    const arm = 22.0;

    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + arm)
        ..lineTo(left, top)
        ..lineTo(left + arm, top),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(right - arm, top)
        ..lineTo(right, top)
        ..lineTo(right, top + arm),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - arm)
        ..lineTo(left, bottom)
        ..lineTo(left + arm, bottom),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(right - arm, bottom)
        ..lineTo(right, bottom)
        ..lineTo(right, bottom - arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ViewfinderBracketsPainter oldDelegate) =>
      oldDelegate.bracketColor != bracketColor;
}

class _RecentScanCard extends StatelessWidget {
  const _RecentScanCard({
    required this.scan,
    required this.disease,
    required this.activeLanguage,
    required this.onTap,
    required this.onDelete,
  });

  final ScanRecord scan;
  final Disease? disease;
  final AppLanguage activeLanguage;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final (titleText, level) = switch (scan.outcome) {
      DiagnosisOutcome.healthy => (
        l10n.cropDoctorOutcomeHealthy,
        StatusLevel.healthy,
      ),
      DiagnosisOutcome.notSure => (
        l10n.cropDoctorOutcomeNotSure,
        StatusLevel.attention,
      ),
      DiagnosisOutcome.diseased => (
        disease?.names.resolve(activeLanguage) ?? l10n.cropDoctorOutcomeDiseased,
        StatusLevel.warning,
      ),
    };

    final cropName = MandiFormatters.fallbackCropName(
      scan.cropId,
      l10n,
      activeLanguage,
    );

    return SizedBox(
      width: 196,
      child: AppCard(
        padding: const EdgeInsets.all(AppTokens.spaceSm + 4),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 92,
                    width: double.infinity,
                    child: _ScanPhotoPreview(photoPath: scan.photoPath),
                  ),
                ),
                PositionedDirectional(
                  top: 4,
                  end: 4,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: const CircleBorder(),
                    child: IconButton(
                      key: ValueKey('crop_doctor_delete_scan_${scan.id}'),
                      onPressed: onDelete,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      tooltip: l10n.cropDoctorDeleteScan,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              cropName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              titleText,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            const SizedBox(height: AppTokens.spaceXs + 2),
            StatusChip(
              level: level,
              label: MandiFormatters.formatDateTimeShort(scan.createdAt),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanPhotoPreview extends StatelessWidget {
  const _ScanPhotoPreview({required this.photoPath});

  final String photoPath;

  @override
  Widget build(BuildContext context) {
    final file = photoPath.isNotEmpty ? File(photoPath) : null;
    if (file != null && file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_rounded,
        size: 32,
        color: AppColors.primary,
      ),
    );
  }
}
