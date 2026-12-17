import '../../../../core/data/data_unavailable.dart';
import '../../../crops/domain/crop_repository.dart';
import '../../../profile/domain/farm_profile.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool returning only non-PII farm fields (`city`, `acres`, `crops`).
///
/// Never exposes farmer name, phone number, UID, address, or order history.
class GetFarmProfileTool extends AgentTool {
  GetFarmProfileTool({
    required this.readFarmProfile,
    required this.cropRepository,
  });

  final FarmProfile? Function() readFarmProfile;
  final CropRepository cropRepository;

  @override
  String get name => 'get_farm_profile';

  @override
  String get description =>
      'Returns the farmer\'s saved city, land size in acres, and active crop IDs/names. Contains no personal identity details.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{};

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    const stepSummary = AgentStepSummary(toolName: 'get_farm_profile');

    final profile = readFarmProfile();
    if (profile == null) {
      return ToolResult.failure(
        errorCode: 'farmProfileMissing',
        errorMessageForModel:
            'Farm profile is not configured yet. Ask the farmer which city and crop they want advice for.',
        stepSummary: stepSummary,
      );
    }

    final city = PakistanCities.findById(profile.cityId);
    if (city == null) {
      return ToolResult.failure(
        errorCode: 'unknownCity',
        errorMessageForModel:
            'Saved farm city ID could not be resolved. Ask the farmer to confirm their city.',
        stepSummary: stepSummary,
      );
    }

    final cropDetails = <Map<String, Object?>>[];
    try {
      final allCrops = await cropRepository.getAll();
      final cropMap = {for (final crop in allCrops) crop.id: crop};
      for (final cropId in profile.crops) {
        final crop = cropMap[cropId];
        cropDetails.add(<String, Object?>{
          'id': cropId,
          'name': crop != null ? context.resolveLocalized(crop.names) : cropId,
        });
      }
    } on DataUnavailable {
      for (final cropId in profile.crops) {
        cropDetails.add(<String, Object?>{'id': cropId, 'name': cropId});
      }
    }

    return ToolResult.success(
      data: <String, Object?>{
        'cityId': city.id,
        'cityName': context.resolveCityName(city),
        'acres': profile.landAcres,
        'crops': cropDetails,
      },
      stepSummary: AgentStepSummary(
        toolName: name,
        params: <String, String>{'cityId': city.id},
      ),
    );
  }
}
