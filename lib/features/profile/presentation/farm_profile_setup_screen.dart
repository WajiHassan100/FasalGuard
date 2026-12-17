import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/crop_type.dart';
import '../domain/farm_profile.dart';
import '../domain/pakistan_cities.dart';
import 'farm_profile_provider.dart';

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
    _landController.text = _formatAcres(_landAcres);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _landController.dispose();
    super.dispose();
  }

  String _formatAcres(double acres) {
    return acres == acres.roundToDouble()
        ? acres.toInt().toString()
        : acres.toStringAsFixed(1);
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
      _landController.text = _formatAcres(clamped);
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

  String _cropLabel(CropType crop, AppLocalizations l10n) {
    return switch (crop) {
      CropType.wheat => l10n.cropWheat,
      CropType.rice => l10n.cropRice,
      CropType.cotton => l10n.cropCotton,
      CropType.sugarcane => l10n.cropSugarcane,
      CropType.maize => l10n.cropMaize,
    };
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
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.fullNameLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.soilBrown,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      TextField(
                        key: const ValueKey('farm_name_field'),
                        controller: _nameController,
                        maxLength: FarmProfile.maxNameLength,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          hintText: l10n.fullNameHint,
                          counterText: '',
                          errorText: _nameTouched && !_isNameValid
                              ? l10n.fullNameError
                              : null,
                        ),
                        onChanged: (_) => setState(() {
                          _nameTouched = true;
                        }),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        l10n.cityLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.soilBrown,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      DropdownButtonFormField<String>(
                        key: const ValueKey('farm_city_dropdown'),
                        initialValue: _selectedCityId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                        hint: Text(l10n.cityHint),
                        items: PakistanCities.all
                            .map(
                              (city) => DropdownMenuItem<String>(
                                value: city.id,
                                child: Text(
                                  city.localizedName(activeLanguage),
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          setState(() => _selectedCityId = value);
                        },
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      Row(
                        children: [
                          const Icon(
                            Icons.landscape_outlined,
                            size: 20,
                            color: AppColors.soilBrown,
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          Expanded(
                            child: Text(
                              l10n.landSizeLabel,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: AppColors.soilBrown,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      Row(
                        children: [
                          SizedBox(
                            width: 56,
                            height: AppTokens.buttonMinHeight,
                            child: OutlinedButton(
                              key: const ValueKey('land_minus_btn'),
                              onPressed: () =>
                                  _stepLand(-FarmProfile.landAcresStep),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
                              child: const Icon(Icons.remove_rounded),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          Expanded(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: TextField(
                                key: const ValueKey('land_acres_field'),
                                controller: _landController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                textAlign: TextAlign.center,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d{0,2}'),
                                  ),
                                ],
                                onChanged: (value) {
                                  final parsed = double.tryParse(value);
                                  setState(() {
                                    _landTouched = true;
                                    if (parsed != null) {
                                      _landAcres = parsed;
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          SizedBox(
                            width: 56,
                            height: AppTokens.buttonMinHeight,
                            child: OutlinedButton(
                              key: const ValueKey('land_plus_btn'),
                              onPressed: () =>
                                  _stepLand(FarmProfile.landAcresStep),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
                              child: const Icon(Icons.add_rounded),
                            ),
                          ),
                        ],
                      ),
                      if (_landTouched && !_isLandValid) ...[
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          l10n.landSizeError,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.warningText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTokens.spaceMd),
                      Text(
                        l10n.cropsLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.soilBrown,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm),
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceSm,
                        children: CropType.values.map((crop) {
                          final selected = _selectedCrops.contains(crop.id);
                          return FilterChip(
                            label: Text(_cropLabel(crop, l10n)),
                            selected: selected,
                            onSelected: (_) => _toggleCrop(crop.id),
                          );
                        }).toList(growable: false),
                      ),
                    ],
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
