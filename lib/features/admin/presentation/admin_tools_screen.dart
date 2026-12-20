import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../crop_doctor/presentation/crop_doctor_providers.dart';
import '../../diseases/domain/disease.dart';
import '../../diseases/domain/treatment.dart';
import '../../mandi/domain/mandi_rate.dart';
import '../../mandi/presentation/mandi_formatters.dart';
import '../../mandi/presentation/widgets/mandi_honesty_widgets.dart';
import '../../profile/domain/crop_type.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../weather/domain/karachi_time.dart';
import '../domain/admin_repository.dart';
import '../domain/mandi_bulk_paste_parser.dart';
import 'admin_providers.dart';
import 'widgets/admin_demo_controls_section.dart';
import 'widgets/admin_payment_approvals_section.dart';

/// Owner-only management console for live mandi prices, demo history backfill,
/// Firestore catalog seeding, and expert treatment verification.
class AdminToolsScreen extends ConsumerStatefulWidget {
  const AdminToolsScreen({super.key});

  @override
  ConsumerState<AdminToolsScreen> createState() => _AdminToolsScreenState();
}

class _AdminToolsScreenState extends ConsumerState<AdminToolsScreen> {
  static const String _allCropsToken = '__all__';

  late String _mandiCityId;
  late String _backfillCityId;
  String? _backfillCropId;
  late DateTime _selectedDate;
  bool _overwriteCatalog = false;
  bool _busy = false;
  bool _loadingHints = false;
  String? _feedbackMessage;
  bool _feedbackIsError = false;

  late final TextEditingController _sourceNoteController;
  late final TextEditingController _pasteTextController;
  late final TextEditingController _pasteSourceNoteController;
  late final Map<String, TextEditingController> _priceControllers;
  Map<String, MandiRate?> _lastPricesByCrop = const {};
  String? _progressMessage;
  bool _preparingBackfillAll = false;
  String? _backfillInlineStatus;
  bool _backfillInlineIsError = false;
  MandiPriceSource _pasteSource = MandiPriceSource.amisImport;
  bool _pasteOverwriteExisting = false;
  MandiBulkPasteParseResult? _pasteParseResult;
  MandiExistingSnapshot? _pasteSnapshot;
  MandiBulkPastePreview? _pastePreview;

  @override
  void initState() {
    super.initState();
    final defaultCity =
        ref.read(farmProfileProvider)?.cityId ?? PakistanCities.all.first.id;
    _mandiCityId = defaultCity;
    _backfillCityId = defaultCity;
    _selectedDate = KarachiTime.karachiDay(DateTime.now());
    _sourceNoteController = TextEditingController(text: 'Admin entry');
    _pasteTextController = TextEditingController();
    _pasteSourceNoteController = TextEditingController();
    _priceControllers = <String, TextEditingController>{
      for (final crop in CropType.values) crop.id: TextEditingController(),
    };
    Future.microtask(_loadLastPrices);
  }

  @override
  void dispose() {
    _sourceNoteController.dispose();
    _pasteTextController.dispose();
    _pasteSourceNoteController.dispose();
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setBackfillStatus(String message, {bool isError = false}) {
    if (mounted) {
      setState(() {
        _backfillInlineStatus = message;
        _backfillInlineIsError = isError;
      });
    }
    _setFeedback(message, isError: isError);
  }

  void _setFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _feedbackMessage = message;
      _feedbackIsError = isError;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.warningRed : AppColors.primaryDark,
        ),
      );
  }

  Future<void> _loadLastPrices() async {
    final repo = ref.read(adminRepositoryProvider);
    if (repo == null || !mounted) return;
    final isAdmin = ref.read(isAdminProvider).asData?.value ?? false;
    if (!isAdmin) return;

    setState(() => _loadingHints = true);
    try {
      final latest = await repo.fetchLatestPricesForCity(_mandiCityId);
      if (!mounted) return;
      setState(() => _lastPricesByCrop = latest);
    } catch (_) {
      // Non-fatal: hints fall back to "No previous entry".
    } finally {
      if (mounted) setState(() => _loadingHints = false);
    }
  }

  Future<void> _pickMandiDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.utc(2024, 1, 1),
      lastDate: KarachiTime.karachiDay(DateTime.now()),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = DateTime.utc(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _handleSaveDailyPrices(AdminRepository repo) async {
    if (_busy) return;
    final l10n = context.l10n;
    final entries = <AdminMandiEntryInput>[];

    for (final crop in CropType.values) {
      final raw = _priceControllers[crop.id]!.text.trim();
      if (raw.isEmpty) continue;
      final parsed = int.tryParse(raw);
      if (parsed == null || parsed < 1 || parsed > 1000000) {
        _setFeedback(l10n.adminMandiInvalidPriceError, isError: true);
        return;
      }
      entries.add(AdminMandiEntryInput(cropId: crop.id, pricePerMaund: parsed));
    }

    if (entries.isEmpty) {
      _setFeedback(l10n.adminMandiNoPricesEntered, isError: true);
      return;
    }

    final jumpLines = <String>[];
    for (final entry in entries) {
      final prev = _lastPricesByCrop[entry.cropId]?.pricePerMaund;
      if (prev == null || prev <= 0) continue;
      final ratio = (entry.pricePerMaund - prev).abs() / prev;
      if (ratio > 0.30) {
        final pct = (ratio * 100).round();
        jumpLines.add(
          '• ${entry.cropId}: Rs. ${entry.pricePerMaund} (last Rs. $prev, $pct% diff)',
        );
      }
    }

    if (jumpLines.isNotEmpty) {
      final confirmed = await _showLargeJumpDialog(jumpLines.join('\n'));
      if (confirmed != true || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      final count = await repo.saveDailyMandiPrices(
        date: _selectedDate,
        cityId: _mandiCityId,
        entries: entries,
        sourceNote: _sourceNoteController.text.trim(),
      );
      await refreshAfterAdminWrite(ref, mandi: true);
      await _loadLastPrices();
      _setFeedback(l10n.adminMandiSavedMessage(count));
    } catch (e) {
      _setFeedback(l10n.adminOfflineOrPermissionError('$e'), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleBackfill(AdminRepository repo) async {
    if (_busy) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('admin_backfill_confirm_dialog'),
        title: Text(l10n.adminBackfillConfirmTitle),
        content: Text(l10n.adminBackfillConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          FilledButton(
            key: const ValueKey('admin_confirm_backfill'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.adminConfirmProceed),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _backfillInlineStatus = null;
    });
    try {
      final result = await repo.backfillDemoHistory(
        cityId: _backfillCityId,
        cropId: _backfillCropId,
      );
      await refreshAfterAdminWrite(ref, mandi: true);
      await _loadLastPrices();
      _setBackfillStatus(
        l10n.adminBackfillDoneMessage(result.written, result.skipped),
      );
    } catch (e) {
      _setBackfillStatus(
        l10n.adminOfflineOrPermissionError('$e'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _showLargeJumpDialog(String summary) {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('admin_large_jump_dialog'),
        title: Text(l10n.adminMandiLargeJumpTitle),
        content: Text(l10n.adminMandiLargeJumpBody(summary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          FilledButton(
            key: const ValueKey('admin_confirm_jump_save'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.adminConfirmProceed),
          ),
        ],
      ),
    );
  }

  Future<void> _handleBackfillAll(AdminRepository repo) async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _preparingBackfillAll = true;
      _progressMessage = null;
      _backfillInlineStatus = null;
    });

    final BackfillAllPlan plan;
    try {
      plan = await repo.prepareBackfillAllPlan();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _preparingBackfillAll = false;
        });
        _setBackfillStatus(
          l10n.adminOfflineOrPermissionError('$e'),
          isError: true,
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _busy = false;
      _preparingBackfillAll = false;
    });

    if (plan.toCreate == 0) {
      _setBackfillStatus(
        l10n.adminBackfillAllNothingToWrite(
          plan.skippedExisting,
          plan.totalPairs,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('admin_backfill_all_confirm_dialog'),
        title: Text(l10n.adminBackfillAllConfirmTitle),
        content: Text(
          l10n.adminBackfillAllConfirmBody(
            plan.totalPairs,
            plan.realAnchoredPairs,
            plan.toCreate,
            plan.skippedExisting,
            plan.batchCount,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cropDoctorConsentCancel),
          ),
          FilledButton(
            key: const ValueKey('admin_confirm_backfill_all'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.adminConfirmProceed),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _progressMessage = l10n.adminBackfillAllProgress(0, plan.batchCount, 0);
    });
    try {
      final result = await repo.executeBackfillAllPlan(
        plan,
        onProgress: (completed, total, written) {
          if (!mounted) return;
          setState(() {
            _progressMessage =
                l10n.adminBackfillAllProgress(completed, total, written);
          });
        },
      );
      await refreshAfterAdminWrite(ref, mandi: true);
      await _loadLastPrices();
      if (result.hasFailure) {
        _setBackfillStatus(
          l10n.adminBackfillAllPartialMessage(
            result.failedBatchIndex ?? 1,
            result.totalBatches,
            result.written,
            result.skipped,
            result.remaining,
            result.errorMessage ?? '-',
          ),
          isError: true,
        );
      } else {
        _setBackfillStatus(
          l10n.adminBackfillAllDoneMessage(
            result.written,
            result.skipped,
            result.totalBatches,
          ),
        );
      }
    } catch (e) {
      _setBackfillStatus(
        l10n.adminOfflineOrPermissionError('$e'),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progressMessage = null;
        });
      }
    }
  }

  Future<void> _handleCopyPasteTemplate() async {
    final l10n = context.l10n;
    await Clipboard.setData(
      const ClipboardData(text: MandiBulkPasteParser.sampleTemplate),
    );
    if (!mounted) return;
    _setFeedback(l10n.adminPasteTemplateCopied);
  }

  void _rebuildPastePreview() {
    final parsed = _pasteParseResult;
    final snapshot = _pasteSnapshot;
    if (parsed == null || snapshot == null) return;
    _pastePreview = MandiBulkPasteParser.buildPreview(
      parseResult: parsed,
      existingDocIds: snapshot.existingDocIds,
      existingEntriesByPair: snapshot.entriesByPair,
      overwriteExisting: _pasteOverwriteExisting,
    );
  }

  Future<void> _handlePreviewPaste(AdminRepository repo) async {
    if (_busy) return;
    final l10n = context.l10n;
    final note = _pasteSourceNoteController.text.trim();
    if (note.isEmpty || note.length > 200) {
      _setFeedback(l10n.adminPasteSourceNoteRequired, isError: true);
      return;
    }
    final raw = _pasteTextController.text.trim();
    if (raw.isEmpty) {
      _setFeedback(l10n.adminPasteEmptyError, isError: true);
      return;
    }

    final parsed = MandiBulkPasteParser.parse(raw, now: DateTime.now());
    setState(() => _busy = true);
    try {
      final snapshot = await repo.fetchMandiExistingSnapshot();
      if (!mounted) return;
      setState(() {
        _pasteParseResult = parsed;
        _pasteSnapshot = snapshot;
        _rebuildPastePreview();
      });
    } catch (e) {
      _setFeedback(l10n.adminOfflineOrPermissionError('$e'), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleImportPaste(AdminRepository repo) async {
    if (_busy) return;
    final l10n = context.l10n;
    final note = _pasteSourceNoteController.text.trim();
    if (note.isEmpty || note.length > 200) {
      _setFeedback(l10n.adminPasteSourceNoteRequired, isError: true);
      return;
    }
    final preview = _pastePreview;
    final snapshot = _pasteSnapshot;
    if (preview == null || snapshot == null || preview.totalWriteCount == 0) {
      return;
    }

    if (preview.largeJumpRows.isNotEmpty) {
      final lines = [
        for (final item in preview.largeJumpRows.take(10))
          '• Line ${item.row.lineNumber}: ${item.row.cropId}/${item.row.cityId} (${item.row.date}) Rs. ${item.row.pricePerMaund} (prev Rs. ${item.previousPrice}, ${item.jumpPercent?.round()}% diff)',
        if (preview.largeJumpRows.length > 10)
          '• ...and ${preview.largeJumpRows.length - 10} more',
      ];
      final confirmed = await _showLargeJumpDialog(lines.join('\n'));
      if (confirmed != true || !mounted) return;
    }

    final totalBatches =
        (preview.totalWriteCount + 499) ~/ 500;
    setState(() {
      _busy = true;
      _progressMessage = l10n.adminBackfillAllProgress(0, totalBatches, 0);
    });
    try {
      final result = await repo.importPastedMandiPrices(
        rows: preview.parseResult.validRows,
        source: _pasteSource,
        sourceNote: note,
        overwriteExisting: _pasteOverwriteExisting,
        existingDocIds: snapshot.existingDocIds,
        onProgress: (completed, total, written) {
          if (!mounted) return;
          setState(() {
            _progressMessage =
                l10n.adminBackfillAllProgress(completed, total, written);
          });
        },
      );
      await refreshAfterAdminWrite(ref, mandi: true);
      await _loadLastPrices();
      final baseMsg = l10n.adminPasteDoneMessage(
        result.created,
        result.overwritten,
        result.skipped,
        result.failed,
      );
      if (result.hasFailure) {
        _setFeedback(
          '$baseMsg ${l10n.adminPasteFailedSuffix(result.errorMessage ?? '-')}',
          isError: true,
        );
      } else {
        setState(() {
          _pasteParseResult = null;
          _pasteSnapshot = null;
          _pastePreview = null;
          _pasteTextController.clear();
        });
        _setFeedback(baseMsg);
      }
    } catch (e) {
      _setFeedback(l10n.adminOfflineOrPermissionError('$e'), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progressMessage = null;
        });
      }
    }
  }

  Future<void> _handleSeedCatalog(AdminRepository repo) async {
    if (_busy) return;
    final l10n = context.l10n;
    if (_overwriteCatalog) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          key: const ValueKey('admin_seed_overwrite_dialog'),
          title: Text(l10n.adminSeedConfirmOverwriteTitle),
          content: Text(l10n.adminSeedConfirmOverwriteBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cropDoctorConsentCancel),
            ),
            FilledButton(
              key: const ValueKey('admin_confirm_seed_overwrite'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.adminConfirmProceed),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      final res = await repo.seedCatalogFromBundle(
        overwriteExisting: _overwriteCatalog,
      );
      await refreshAfterAdminWrite(ref, catalog: true);
      _setFeedback(
        l10n.adminSeedSummary(
          res.created,
          res.overwritten,
          res.skipped,
          res.failed,
        ),
      );
    } catch (e) {
      _setFeedback(l10n.adminOfflineOrPermissionError('$e'), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleVerifyTreatment(
    AdminRepository repo,
    Treatment treatment,
  ) async {
    if (_busy) return;
    final l10n = context.l10n;
    final verifierName = await showDialog<String>(
      context: context,
      builder: (_) => const _VerifierNameDialog(),
    );
    if (verifierName == null || verifierName.isEmpty || !mounted) return;

    setState(() => _busy = true);
    try {
      await repo.verifyTreatment(
        diseaseId: treatment.diseaseId,
        verifiedBy: verifierName,
      );
      await refreshAfterAdminWrite(ref, catalog: true);
      _setFeedback(l10n.adminVerifyDoneMessage);
    } catch (e) {
      _setFeedback(l10n.adminOfflineOrPermissionError('$e'), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleUnverifyTreatment(
    AdminRepository repo,
    Treatment treatment,
  ) async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await repo.unverifyTreatment(diseaseId: treatment.diseaseId);
      await refreshAfterAdminWrite(ref, catalog: true);
      _setFeedback(l10n.adminVerifyDoneMessage);
    } catch (e) {
      _setFeedback(l10n.adminOfflineOrPermissionError('$e'), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    ref.listen<AsyncValue<bool>>(isAdminProvider, (_, next) {
      if (next.asData?.value == true &&
          _lastPricesByCrop.isEmpty &&
          !_loadingHints) {
        _loadLastPrices();
      }
    });
    final isAdminAsync = ref.watch(isAdminProvider);
    final repo = ref.watch(adminRepositoryProvider);
    final treatmentsAsync = ref.watch(catalogTreatmentsProvider);
    final diseasesById = ref.watch(cropDoctorDiseaseMapProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: FasalAppBar.light(title: l10n.adminToolsTitle),
      body: isAdminAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: EmptyStateCard(
            key: const ValueKey('admin_access_denied'),
            icon: Icons.lock_outline_rounded,
            title: l10n.adminAccessDeniedTitle,
            subtitle: l10n.adminAccessDeniedBody,
          ),
        ),
        data: (isAdmin) {
          if (!isAdmin || repo == null) {
            return Padding(
              padding: const EdgeInsets.all(AppTokens.spaceMd),
              child: EmptyStateCard(
                key: const ValueKey('admin_access_denied'),
                icon: Icons.lock_outline_rounded,
                title: l10n.adminAccessDeniedTitle,
                subtitle: l10n.adminAccessDeniedBody,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceMd,
              AppTokens.spaceMd,
              AppTokens.spaceXl,
            ),
            children: [
              StatusBanner(
                tone: StatusBannerTone.caution,
                icon: Icons.admin_panel_settings_outlined,
                message: l10n.adminToolBadge,
              ),
              if (_progressMessage != null) ...[
                const SizedBox(height: AppTokens.spaceSm),
                StatusBanner(
                  key: const ValueKey('admin_progress_banner'),
                  tone: StatusBannerTone.info,
                  message: _progressMessage!,
                ),
                const SizedBox(height: AppTokens.spaceXs),
                const LinearProgressIndicator(),
              ],
              if (_feedbackMessage != null) ...[
                const SizedBox(height: AppTokens.spaceSm),
                StatusBanner(
                  key: const ValueKey('admin_feedback_banner'),
                  tone: _feedbackIsError
                      ? StatusBannerTone.warning
                      : StatusBannerTone.good,
                  message: _feedbackMessage!,
                ),
              ],
              const SizedBox(height: AppTokens.spaceLg),

              // Section 1: Order Payment Approvals (JazzCash / EasyPaisa)
              AdminPaymentApprovalsSection(
                onFeedback: _setFeedback,
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Section 2: Daily Mandi Prices
              SectionHeader(title: l10n.adminMandiSectionTitle),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminMandiSectionSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      key: const ValueKey('admin_mandi_city_dropdown'),
                      initialValue: _mandiCityId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.cityLabel,
                        prefixIcon: const Icon(Icons.location_city_rounded),
                      ),
                      items: [
                        for (final city in PakistanCities.all)
                          DropdownMenuItem<String>(
                            value: city.id,
                            child: Text(city.nameEn),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (val) {
                              if (val == null) return;
                              setState(() => _mandiCityId = val);
                              _loadLastPrices();
                            },
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    OutlinedButton.icon(
                      key: const ValueKey('admin_mandi_date_button'),
                      onPressed: _busy ? null : _pickMandiDate,
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text(
                        '${l10n.adminMandiDateLabel}: ${MandiSourceDisplay.shortDate(_selectedDate)}',
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    TextField(
                      key: const ValueKey('admin_source_note_input'),
                      controller: _sourceNoteController,
                      maxLength: 200,
                      enabled: !_busy,
                      decoration: InputDecoration(
                        labelText: l10n.adminMandiSourceNoteLabel,
                        prefixIcon: const Icon(Icons.edit_note_rounded),
                      ),
                    ),
                    if (_loadingHints) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: AppTokens.spaceSm),
                    ],
                    for (final crop in CropType.values) ...[
                      const SizedBox(height: AppTokens.spaceSm),
                      TextField(
                        key: ValueKey('admin_price_input_${crop.id}'),
                        controller: _priceControllers[crop.id],
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText:
                              '${MandiFormatters.fallbackCropName(crop.id, l10n, AppLanguage.english)} (PKR/maund)',
                          suffixText: 'PKR',
                          helperText: _lastPricesByCrop[crop.id] != null
                              ? l10n.adminMandiLastRecordedHint(
                                  MandiFormatters.formatPkr(
                                    l10n,
                                    _lastPricesByCrop[crop.id]!.pricePerMaund,
                                  ),
                                  MandiSourceDisplay.shortDate(
                                    _lastPricesByCrop[crop.id]!.asOf,
                                  ),
                                )
                              : l10n.adminMandiNoPreviousHint,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceMd),
                    PrimaryButton(
                      key: const ValueKey('admin_save_prices_button'),
                      isLoading: _busy,
                      icon: Icons.cloud_upload_outlined,
                      label: l10n.adminMandiSaveButton,
                      onPressed:
                          _busy ? null : () => _handleSaveDailyPrices(repo),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Section 2: Backfill Demo History
              SectionHeader(title: l10n.adminBackfillSectionTitle),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminBackfillSectionSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      key: const ValueKey('admin_backfill_city_dropdown'),
                      initialValue: _backfillCityId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.cityLabel,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                      items: [
                        for (final city in PakistanCities.all)
                          DropdownMenuItem<String>(
                            value: city.id,
                            child: Text(city.nameEn),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => _backfillCityId = val);
                              }
                            },
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('admin_backfill_crop_dropdown'),
                      initialValue: _backfillCropId ?? _allCropsToken,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.mandiCropLabel,
                        prefixIcon: const Icon(Icons.grass_rounded),
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: _allCropsToken,
                          child: Text(l10n.adminBackfillAllCrops),
                        ),
                        for (final crop in CropType.values)
                          DropdownMenuItem<String>(
                            value: crop.id,
                            child: Text(
                              MandiFormatters.fallbackCropName(
                                crop.id,
                                l10n,
                                AppLanguage.english,
                              ),
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (val) {
                              setState(() {
                                _backfillCropId =
                                    (val == null || val == _allCropsToken)
                                        ? null
                                        : val;
                              });
                            },
                    ),
                    if (_progressMessage != null) ...[
                      const SizedBox(height: AppTokens.spaceMd),
                      StatusBanner(
                        key: const ValueKey('admin_backfill_inline_progress'),
                        tone: StatusBannerTone.info,
                        message: _progressMessage!,
                      ),
                      const SizedBox(height: AppTokens.spaceXs),
                      const LinearProgressIndicator(),
                    ] else if (_backfillInlineStatus != null) ...[
                      const SizedBox(height: AppTokens.spaceMd),
                      StatusBanner(
                        key: const ValueKey('admin_backfill_inline_feedback'),
                        tone: _backfillInlineIsError
                            ? StatusBannerTone.warning
                            : StatusBannerTone.good,
                        message: _backfillInlineStatus!,
                      ),
                    ],
                    const SizedBox(height: AppTokens.spaceMd),
                    SecondaryButton(
                      key: const ValueKey('admin_backfill_button'),
                      icon: Icons.history_rounded,
                      label: l10n.adminBackfillButton,
                      onPressed: _busy ? null : () => _handleBackfill(repo),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    PrimaryButton(
                      key: const ValueKey('admin_backfill_all_button'),
                      isLoading:
                          _preparingBackfillAll || (_busy && _progressMessage != null),
                      icon: Icons.public_rounded,
                      label: l10n.adminBackfillAllButton,
                      onPressed: _busy ? null : () => _handleBackfillAll(repo),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Section 3: Import Prices (Paste)
              SectionHeader(title: l10n.adminPasteSectionTitle),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminPasteSectionSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              _AdminBulkPasteCard(
                pasteController: _pasteTextController,
                sourceNoteController: _pasteSourceNoteController,
                source: _pasteSource,
                overwriteExisting: _pasteOverwriteExisting,
                busy: _busy,
                preview: _pastePreview,
                onCopyTemplate: _handleCopyPasteTemplate,
                onSourceChanged: (val) => setState(() => _pasteSource = val),
                onOverwriteChanged: (val) => setState(() {
                  _pasteOverwriteExisting = val;
                  _rebuildPastePreview();
                }),
                onPreview: () => _handlePreviewPaste(repo),
                onImport: () => _handleImportPaste(repo),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Section 4: Seed Catalogue
              SectionHeader(title: l10n.adminSeedSectionTitle),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminSeedSectionSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      key: const ValueKey('admin_seed_overwrite_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.adminSeedOverwriteSwitch),
                      value: _overwriteCatalog,
                      onChanged: _busy
                          ? null
                          : (val) => setState(() => _overwriteCatalog = val),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    SecondaryButton(
                      key: const ValueKey('admin_seed_button'),
                      icon: Icons.dataset_outlined,
                      label: l10n.adminSeedButton,
                      onPressed: _busy ? null : () => _handleSeedCatalog(repo),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Section 4: Treatment Verification
              SectionHeader(title: l10n.adminVerifySectionTitle),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                l10n.adminVerifySectionSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              StatusBanner(
                tone: StatusBannerTone.warning,
                icon: Icons.health_and_safety_outlined,
                message: l10n.adminVerifyExpertWarning,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              treatmentsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorStateCard(
                  message: '$e',
                  retryLabel: l10n.retryLabel,
                  onRetry: () => ref.invalidate(catalogTreatmentsProvider),
                ),
                data: (treatments) => Column(
                  children: [
                    for (final treatment in treatments) ...[
                      _AdminTreatmentCard(
                        treatment: treatment,
                        disease: diseasesById[treatment.diseaseId],
                        busy: _busy,
                        onVerify: () => _handleVerifyTreatment(repo, treatment),
                        onUnverify: () =>
                            _handleUnverifyTreatment(repo, treatment),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),

              // Section 5: Admin-only Demo Controls (moved off farmer screens)
              AdminDemoControlsSection(onFeedback: _setFeedback),
            ],
          );
        },
      ),
    );
  }
}

class _AdminTreatmentCard extends StatelessWidget {
  const _AdminTreatmentCard({
    required this.treatment,
    required this.disease,
    required this.busy,
    required this.onVerify,
    required this.onUnverify,
  });

  final Treatment treatment;
  final Disease? disease;
  final bool busy;
  final VoidCallback onVerify;
  final VoidCallback onUnverify;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final diseaseTitle = disease?.names.en ?? treatment.diseaseId;
    final dosageSummary = treatment.dosagePerAcre != null
        ? '${treatment.activeIngredient ?? '-'} • ${treatment.dosagePerAcre!.amount} ${treatment.dosagePerAcre!.unit}/acre'
        : l10n.cropDoctorNoChemicalTitle;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            diseaseTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            dosageSummary,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          if (treatment.verified)
            StatusBanner(
              key: ValueKey('admin_treatment_status_${treatment.diseaseId}'),
              tone: StatusBannerTone.good,
              icon: Icons.verified_outlined,
              message: l10n.adminVerifyStatusVerified(
                treatment.verifiedBy ?? '-',
                TreatmentVerificationBanner.formatKarachiDate(
                  treatment.verifiedAt,
                ),
              ),
            )
          else
            StatusBanner(
              key: ValueKey('admin_treatment_status_${treatment.diseaseId}'),
              tone: StatusBannerTone.info,
              message: l10n.adminVerifyStatusUnverified,
            ),
          const SizedBox(height: AppTokens.spaceSm),
          if (treatment.verified)
            SecondaryButton(
              key: ValueKey('admin_unverify_btn_${treatment.diseaseId}'),
              icon: Icons.remove_circle_outline_rounded,
              label: l10n.adminUnverifyButton,
              onPressed: busy ? null : onUnverify,
            )
          else
            SecondaryButton(
              key: ValueKey('admin_verify_btn_${treatment.diseaseId}'),
              icon: Icons.verified_user_outlined,
              label: l10n.adminVerifyButton,
              onPressed: busy ? null : onVerify,
            ),
        ],
      ),
    );
  }
}

class _VerifierNameDialog extends StatefulWidget {
  const _VerifierNameDialog();

  @override
  State<_VerifierNameDialog> createState() => _VerifierNameDialogState();
}

class _VerifierNameDialogState extends State<_VerifierNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final valid = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      key: const ValueKey('admin_verify_dialog'),
      title: Text(l10n.adminVerifyDialogTitle),
      content: TextField(
        key: const ValueKey('admin_verifier_name_input'),
        controller: _controller,
        autofocus: true,
        maxLength: 120,
        decoration: InputDecoration(
          labelText: l10n.adminVerifyDialogNameLabel,
          hintText: l10n.adminVerifyDialogNameHint,
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(l10n.cropDoctorConsentCancel),
        ),
        FilledButton(
          key: const ValueKey('admin_verify_dialog_confirm'),
          onPressed: valid
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
          child: Text(l10n.adminVerifyDialogConfirm),
        ),
      ],
    );
  }
}

class _AdminBulkPasteCard extends StatelessWidget {
  const _AdminBulkPasteCard({
    required this.pasteController,
    required this.sourceNoteController,
    required this.source,
    required this.overwriteExisting,
    required this.busy,
    required this.preview,
    required this.onCopyTemplate,
    required this.onSourceChanged,
    required this.onOverwriteChanged,
    required this.onPreview,
    required this.onImport,
  });

  final TextEditingController pasteController;
  final TextEditingController sourceNoteController;
  final MandiPriceSource source;
  final bool overwriteExisting;
  final bool busy;
  final MandiBulkPastePreview? preview;
  final VoidCallback onCopyTemplate;
  final ValueChanged<MandiPriceSource> onSourceChanged;
  final ValueChanged<bool> onOverwriteChanged;
  final VoidCallback onPreview;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTokens.spaceSm),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppTokens.chipRadius),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MandiBulkPasteParser.sampleTemplate,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    key: const ValueKey('admin_paste_copy_template_btn'),
                    onPressed: busy ? null : onCopyTemplate,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: Text(l10n.adminPasteCopyTemplateButton),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          DropdownButtonFormField<MandiPriceSource>(
            key: const ValueKey('admin_paste_source_dropdown'),
            initialValue: source,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.adminPasteSourceLabel,
              prefixIcon: const Icon(Icons.source_outlined),
            ),
            items: [
              DropdownMenuItem<MandiPriceSource>(
                value: MandiPriceSource.amisImport,
                child: Text(l10n.mandiSourceAmisImport),
              ),
              DropdownMenuItem<MandiPriceSource>(
                value: MandiPriceSource.adminManual,
                child: Text(l10n.mandiSourceAdminManual),
              ),
            ],
            onChanged: busy
                ? null
                : (val) {
                    if (val != null) onSourceChanged(val);
                  },
          ),
          const SizedBox(height: AppTokens.spaceSm),
          TextField(
            key: const ValueKey('admin_paste_source_note_input'),
            controller: sourceNoteController,
            maxLength: 200,
            enabled: !busy,
            decoration: InputDecoration(
              labelText: l10n.adminPasteSourceNoteLabel,
              hintText: l10n.adminPasteSourceNoteHint,
              prefixIcon: const Icon(Icons.edit_note_rounded),
            ),
          ),
          SwitchListTile(
            key: const ValueKey('admin_paste_overwrite_switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.adminPasteOverwriteSwitch),
            value: overwriteExisting,
            onChanged: busy ? null : onOverwriteChanged,
          ),
          const SizedBox(height: AppTokens.spaceXs),
          TextField(
            key: const ValueKey('admin_paste_text_input'),
            controller: pasteController,
            minLines: 4,
            maxLines: 8,
            enabled: !busy,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: l10n.adminPasteInputLabel,
              hintText: l10n.adminPasteInputHint,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          SecondaryButton(
            key: const ValueKey('admin_paste_preview_button'),
            icon: Icons.fact_check_outlined,
            label: l10n.adminPastePreviewButton,
            onPressed: busy ? null : onPreview,
          ),
          if (preview != null) ...[
            const SizedBox(height: AppTokens.spaceMd),
            _PastePreviewPanel(preview: preview!),
            if (preview!.totalWriteCount > 0) ...[
              const SizedBox(height: AppTokens.spaceMd),
              PrimaryButton(
                key: const ValueKey('admin_paste_import_button'),
                isLoading: busy,
                icon: Icons.cloud_upload_outlined,
                label: l10n.adminPasteImportButton(preview!.totalWriteCount),
                onPressed: busy ? null : onImport,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PastePreviewPanel extends StatelessWidget {
  const _PastePreviewPanel({required this.preview});

  static const int _maxTableRows = 100;

  final MandiBulkPastePreview preview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final errors = preview.parseResult.errors;
    final shownRows = preview.rows.take(_maxTableRows).toList(growable: false);

    return Column(
      key: const ValueKey('admin_paste_preview_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusBanner(
          tone: errors.isNotEmpty
              ? StatusBannerTone.caution
              : StatusBannerTone.good,
          message: l10n.adminPasteSummaryLine(
            preview.toCreateCount,
            preview.toOverwriteCount,
            preview.skipExistingCount,
            preview.errorCount,
          ),
        ),
        if (errors.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceSm),
          Container(
            key: const ValueKey('admin_paste_errors_list'),
            padding: const EdgeInsets.all(AppTokens.spaceSm),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(AppTokens.chipRadius),
              border: Border.all(color: AppColors.warningRed),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final err in errors.take(25)) ...[
                  Text(
                    'Line ${err.lineNumber}: ${err.reason}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.warningText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                if (errors.length > 25)
                  Text(
                    '...and ${errors.length - 25} more error lines',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.warningText,
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (shownRows.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: AppTokens.spaceMd,
              headingRowHeight: 36,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 44,
              columns: const [
                DataColumn(label: Text('Line')),
                DataColumn(label: Text('Crop')),
                DataColumn(label: Text('City')),
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('PKR'), numeric: true),
                DataColumn(label: Text('Action')),
              ],
              rows: [
                for (final item in shownRows)
                  DataRow(
                    cells: [
                      DataCell(Text('${item.row.lineNumber}')),
                      DataCell(Text(item.row.cropId)),
                      DataCell(Text(item.row.cityId)),
                      DataCell(Text(item.row.date)),
                      DataCell(Text('${item.row.pricePerMaund}')),
                      DataCell(
                        Text(
                          _statusLabel(item),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: item.exceedsJumpThreshold
                                ? AppColors.warningText
                                : item.willSkipExisting
                                    ? AppColors.textMuted
                                    : AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (preview.rows.length > _maxTableRows)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.spaceXs),
              child: Text(
                '...and ${preview.rows.length - _maxTableRows} more valid rows',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ],
    );
  }

  String _statusLabel(MandiBulkPastePreviewRow item) {
    if (item.willSkipExisting) return 'Skip (exists)';
    final prefix = item.willOverwrite ? 'Overwrite' : 'New';
    if (item.exceedsJumpThreshold) {
      return '$prefix (+${item.jumpPercent!.round()}% jump)';
    }
    return prefix;
  }
}
