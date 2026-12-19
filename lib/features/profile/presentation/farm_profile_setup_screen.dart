import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/farm_profile.dart';
import '../domain/pakistan_cities.dart';
import 'farm_profile_provider.dart';
import 'widgets/farm_profile_form_fields.dart';

/// Screen 4: Farm profile creation (and pre-filled profile editing).
class FarmProfileSetupScreen extends ConsumerStatefulWidget {
  const FarmProfileSetupScreen({super.key});

  @override
  ConsumerState<FarmProfileSetupScreen> createState() =>
      _FarmProfileSetupScreenState();
}

class _FarmProfileSetupScreenState
    extends ConsumerState<FarmProfileSetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _landController = TextEditingController();

  String? _selectedCityId;
  double _landAcres = 2.0;
  final Set<String> _selectedCrops = <String>{};
  DateTime? _existingCreatedAt;
  bool _nameTouched = false;
  bool _landTouched = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(farmProfileProvider);
    if (existing != null) {
      _nameController.text = existing.fullName;
      _selectedCityId = PakistanCities.findById(existing.cityId)?.id;
      _landAcres = existing.landAcres;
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

  bool get _isLandValid {
    final parsed = _parsedLandAcres;
    return parsed != null && FarmProfile.isValidLandAcres(parsed);
  }

  bool get _isFormValid =>
      _isNameValid &&
      _selectedCityId != null &&
      _isLandValid &&
      _selectedCrops.isNotEmpty;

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
      _nameTouched = true;
      _landTouched = true;
    });
    if (!_isFormValid || _isSaving) return;

    setState(() => _isSaving = true);
    final profile = FarmProfile(
      fullName: _nameController.text.trim(),
      cityId: _selectedCityId!,
      landAcres: _parsedLandAcres!,
      crops: _selectedCrops.toList(growable: false),
      createdAt: _existingCreatedAt ?? DateTime.now(),
    );

    await ref.read(farmProfileProvider.notifier).saveProfile(profile);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activeLanguage = ref.watch(localeControllerProvider);
    final isEditing = _existingCreatedAt != null;

    return PopScope(
      canPop: isEditing,
      child: Scaffold(
        appBar: FasalAppBar.light(
          title: l10n.farmSetupTitle,
          showBack: isEditing,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.farmSetupSubtitle,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                AppCard.elevated(
                  elevation: AppElevationLevel.medium,
                  child: FarmProfileFormFields(
                    nameController: _nameController,
                    landController: _landController,
                    selectedCityId: _selectedCityId,
                    selectedCrops: _selectedCrops,
                    activeLanguage: activeLanguage,
                    nameError: _nameTouched && !_isNameValid
                        ? l10n.fullNameError
                        : null,
                    cityError: null,
                    landError: _landTouched && !_isLandValid
                        ? l10n.landSizeError
                        : null,
                    cropsError: null,
                    onNameChanged: (_) => setState(() {
                      _nameTouched = true;
                    }),
                    onCityChanged: (value) {
                      setState(() => _selectedCityId = value);
                    },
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
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Material(
          color: AppColors.card,
          elevation: 8,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: AppColors.border.withValues(alpha: 0.65),
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceSm + 4,
              AppTokens.spaceLg,
              AppTokens.spaceMd,
            ),
            child: SafeArea(
              top: false,
              child: PrimaryButton(
                label: l10n.saveAndContinueLabel,
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: _isFormValid ? _onSave : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
