import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/l10n/l10n_ext.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/crop_type.dart';
import '../../domain/farm_profile.dart';
import '../../domain/pakistan_cities.dart';

/// Shared labels & formatting helpers for farm profile creation and editing.
abstract final class FarmProfileFormHelper {
  static String formatAcres(double acres) {
    return acres == acres.roundToDouble()
        ? acres.toInt().toString()
        : acres.toStringAsFixed(1);
  }

  static String cropLabel(CropType crop, AppLocalizations l10n) {
    return switch (crop) {
      CropType.wheat => l10n.cropWheat,
      CropType.rice => l10n.cropRice,
      CropType.cotton => l10n.cropCotton,
      CropType.sugarcane => l10n.cropSugarcane,
      CropType.maize => l10n.cropMaize,
    };
  }
}

/// Shared reusable form fields for farmer name, city, land acres, and crops.
class FarmProfileFormFields extends StatelessWidget {
  const FarmProfileFormFields({
    super.key,
    required this.nameController,
    required this.landController,
    required this.selectedCityId,
    required this.selectedCrops,
    required this.activeLanguage,
    required this.nameError,
    required this.cityError,
    required this.landError,
    required this.cropsError,
    required this.onNameChanged,
    required this.onCityChanged,
    required this.onStepLand,
    required this.onLandTextChanged,
    required this.onToggleCrop,
    this.enabled = true,
  });

  final TextEditingController nameController;
  final TextEditingController landController;
  final String? selectedCityId;
  final Set<String> selectedCrops;
  final AppLanguage activeLanguage;
  final String? nameError;
  final String? cityError;
  final String? landError;
  final String? cropsError;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String?> onCityChanged;
  final ValueChanged<double> onStepLand;
  final ValueChanged<String> onLandTextChanged;
  final ValueChanged<String> onToggleCrop;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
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
          controller: nameController,
          enabled: enabled,
          maxLength: FarmProfile.maxNameLength,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.person_outline_rounded),
            hintText: l10n.fullNameHint,
            counterText: '',
            errorText: nameError,
          ),
          onChanged: onNameChanged,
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
          initialValue: selectedCityId,
          isExpanded: true,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.location_city_outlined),
            errorText: cityError,
          ),
          hint: Text(l10n.cityHint),
          items: PakistanCities.all
              .map(
                (city) => DropdownMenuItem<String>(
                  value: city.id,
                  child: Text(city.localizedName(activeLanguage)),
                ),
              )
              .toList(growable: false),
          onChanged: enabled ? onCityChanged : null,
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
                onPressed: enabled
                    ? () => onStepLand(-FarmProfile.landAcresStep)
                    : null,
                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                child: const Icon(Icons.remove_rounded),
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const ValueKey('land_acres_field'),
                  controller: landController,
                  enabled: enabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  onChanged: onLandTextChanged,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.spaceSm),
            SizedBox(
              width: 56,
              height: AppTokens.buttonMinHeight,
              child: OutlinedButton(
                key: const ValueKey('land_plus_btn'),
                onPressed: enabled
                    ? () => onStepLand(FarmProfile.landAcresStep)
                    : null,
                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                child: const Icon(Icons.add_rounded),
              ),
            ),
          ],
        ),
        if (landError != null) ...[
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            landError!,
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
          children: CropType.values
              .map((crop) {
                final selected = selectedCrops.contains(crop.id);
                return FilterChip(
                  key: ValueKey('farm_crop_chip_${crop.id}'),
                  label: Text(FarmProfileFormHelper.cropLabel(crop, l10n)),
                  selected: selected,
                  onSelected: enabled ? (_) => onToggleCrop(crop.id) : null,
                );
              })
              .toList(growable: false),
        ),
        if (cropsError != null) ...[
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            cropsError!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.warningText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
