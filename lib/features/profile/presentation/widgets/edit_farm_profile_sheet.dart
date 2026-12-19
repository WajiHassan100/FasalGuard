import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../domain/farm_profile.dart';
import '../../domain/pakistan_cities.dart';
import '../farm_profile_provider.dart';
import 'farm_profile_form_fields.dart';

/// Opens the modal bottom sheet for editing the farmer's existing or missing
/// [FarmProfile] directly from the Profile tab.
Future<bool?> showEditFarmProfileSheet(
  BuildContext context, {
  FarmProfile? initialProfile,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.cardRadius),
      ),
    ),
    builder: (_) => EditFarmProfileSheet(initialProfile: initialProfile),
  );
}

class EditFarmProfileSheet extends ConsumerStatefulWidget {
  const EditFarmProfileSheet({super.key, this.initialProfile});

  final FarmProfile? initialProfile;

  @override
  ConsumerState<EditFarmProfileSheet> createState() =>
      _EditFarmProfileSheetState();
}

class _EditFarmProfileSheetState extends ConsumerState<EditFarmProfileSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _landController = TextEditingController();

  String? _selectedCityId;
  double _landAcres = 2.0;
  final Set<String> _selectedCrops = <String>{};
  DateTime? _existingCreatedAt;

  bool _submitted = false;
  bool _nameTouched = false;
  bool _landTouched = false;
  bool _isSaving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialProfile ?? ref.read(farmProfileProvider);
    if (existing != null) {
      _nameController.text = existing.fullName;
      _selectedCityId = PakistanCities.findById(existing.cityId)?.id;
      _landAcres = existing.landAcres > 0 ? existing.landAcres : 2.0;
      _selectedCrops.addAll(existing.crops);
      _existingCreatedAt = existing.createdAt;
    }
    _landController.text = FarmProfileFormHelper.formatAcres(_landAcres);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _landController.dispose();
    super.dispose();
  }

  double? get _parsedLandAcres => double.tryParse(_landController.text.trim());

  bool get _isNameValid => FarmProfile.isValidName(_nameController.text);

  bool get _isCityValid => PakistanCities.findById(_selectedCityId) != null;

  bool get _isLandValid {
    final parsed = _parsedLandAcres;
    return parsed != null && FarmProfile.isValidLandAcres(parsed);
  }

  bool get _isCropsValid => _selectedCrops.isNotEmpty;

  bool get _isFormValid =>
      _isNameValid && _isCityValid && _isLandValid && _isCropsValid;

  void _stepLand(double delta) {
    final base = _parsedLandAcres ?? _landAcres;
    final stepped = ((base + delta) * 2).round() / 2;
    final clamped = stepped.clamp(
      FarmProfile.minLandAcres,
      FarmProfile.maxLandAcres,
    );
    setState(() {
      _landTouched = true;
      _landAcres = clamped;
      _landController.text = FarmProfileFormHelper.formatAcres(clamped);
    });
  }

  void _toggleCrop(String cropId) {
    setState(() {
      if (_selectedCrops.contains(cropId)) {
        _selectedCrops.remove(cropId);
      } else {
        _selectedCrops.add(cropId);
      }
    });
  }

  Future<void> _onSave() async {
    setState(() {
      _submitted = true;
      _nameTouched = true;
      _landTouched = true;
      _saveError = null;
    });
    if (!_isFormValid || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final updated = FarmProfile(
        fullName: _nameController.text.trim(),
        cityId: _selectedCityId!,
        landAcres: _parsedLandAcres!,
        crops: _selectedCrops.toList(growable: false),
        createdAt: _existingCreatedAt ?? DateTime.now(),
      );
      await ref.read(farmProfileProvider.notifier).saveProfile(updated);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saveError = context.l10n.profileSaveError;
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeLanguage = ref.watch(localeControllerProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceSm,
                AppTokens.spaceXs,
                AppTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.profileEditSheetTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('profile_edit_close_button'),
                    constraints: const BoxConstraints(
                      minWidth: AppTokens.touchTargetMin,
                      minHeight: AppTokens.touchTargetMin,
                    ),
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceMd,
                  AppTokens.spaceXl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_saveError != null) ...[
                      StatusBanner(
                        key: const ValueKey('profile_save_error_banner'),
                        tone: StatusBannerTone.warning,
                        message: _saveError!,
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                    ],
                    FarmProfileFormFields(
                      nameController: _nameController,
                      landController: _landController,
                      selectedCityId: _selectedCityId,
                      selectedCrops: _selectedCrops,
                      activeLanguage: activeLanguage,
                      enabled: !_isSaving,
                      nameError: (_nameTouched || _submitted) && !_isNameValid
                          ? l10n.fullNameError
                          : null,
                      cityError: _submitted && !_isCityValid
                          ? l10n.profileCityRequiredError
                          : null,
                      landError: (_landTouched || _submitted) && !_isLandValid
                          ? l10n.landSizeError
                          : null,
                      cropsError: _submitted && !_isCropsValid
                          ? l10n.profileCropsRequiredError
                          : null,
                      onNameChanged: (_) => setState(() {
                        _nameTouched = true;
                      }),
                      onCityChanged: (val) =>
                          setState(() => _selectedCityId = val),
                      onStepLand: _stepLand,
                      onLandTextChanged: (value) {
                        final parsed = double.tryParse(value);
                        setState(() {
                          _landTouched = true;
                          if (parsed != null) {
                            _landAcres = parsed;
                          }
                        });
                      },
                      onToggleCrop: _toggleCrop,
                    ),
                    const SizedBox(height: AppTokens.spaceLg),
                    PrimaryButton(
                      key: const ValueKey('profile_edit_save_button'),
                      label: l10n.profileSaveChangesCta,
                      icon: Icons.check_rounded,
                      isLoading: _isSaving,
                      onPressed: _onSave,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
