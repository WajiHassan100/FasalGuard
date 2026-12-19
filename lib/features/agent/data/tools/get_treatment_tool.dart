import '../../../../core/data/data_unavailable.dart';
import '../../../../core/data/demo_data_policy.dart';
import '../../../diseases/domain/disease_repository.dart';
import '../../../diseases/domain/treatment_repository.dart';
import '../../../profile/domain/farm_profile.dart';
import '../../../scheduler/domain/dosage_planner.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool returning curated demo treatment & dosage rules for a disease.
///
/// Always carries `verified: false` and demo safety/source notes so the model
/// reminds the farmer to confirm dosages with an agricultural expert.
class GetTreatmentTool extends AgentTool {
  GetTreatmentTool({
    required this.diseaseRepository,
    required this.treatmentRepository,
    required this.readFarmProfile,
  });

  final DiseaseRepository diseaseRepository;
  final TreatmentRepository treatmentRepository;
  final FarmProfile? Function() readFarmProfile;

  @override
  String get name => 'get_treatment';

  @override
  String get description =>
      'Gets curated unverified demo treatment details, dosage per acre, farm-total calculation, safety rules, and management advice for a disease ID.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'diseaseId': AgentParamSchema.string(
          description:
              'Catalog disease ID (e.g. wheat_leaf_rust, rice_blast, cotton_leaf_curl_virus, maize_fall_armyworm).',
        ),
      };

  @override
  List<String> get requiredParameters => const <String>['diseaseId'];

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String diseaseId;
    try {
      diseaseId = AgentToolArgs.requireString(args, 'diseaseId');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    try {
      final disease = await diseaseRepository.getById(diseaseId);
      final treatment = await treatmentRepository.getForDisease(disease.id);

      final profileAcres = readFarmProfile()?.landAcres;
      final effectiveAcres =
          (profileAcres != null && profileAcres > 0) ? profileAcres : 1.0;
      final dosagePlan =
          DosagePlanner.fromTreatment(treatment, acres: effectiveAcres);

      return ToolResult.success(
        data: <String, Object?>{
          'diseaseId': disease.id,
          'diseaseName': context.resolveLocalized(disease.names),
          'cropId': disease.cropId,
          'hasChemicalControl': disease.hasChemicalControl,
          'activeIngredient': treatment.activeIngredient,
          'medicineProductIds': treatment.medicineProductIds,
          'dosagePerAcre': treatment.dosagePerAcre == null
              ? null
              : <String, Object?>{
                  'amount': treatment.dosagePerAcre!.amount,
                  'unit': treatment.dosagePerAcre!.unit,
                },
          'farmTotalDosage': !dosagePlan.hasChemicalDosage
              ? null
              : <String, Object?>{
                  'acres': dosagePlan.acres,
                  'acresFromProfile': profileAcres != null,
                  'totalAmount': dosagePlan.totalMedicineAmount,
                  'unit': dosagePlan.medicineUnit,
                  'totalWaterLitres': dosagePlan.totalWaterLitres,
                },
          'waterPerAcreLitres': treatment.waterPerAcreLitres,
          'applicationIntervalDays': treatment.applicationIntervalDays,
          'maxApplications': treatment.maxApplications,
          'preHarvestIntervalDays': treatment.preHarvestIntervalDays,
          'bestSprayConditions':
              context.resolveLocalized(treatment.bestSprayConditions),
          'safetyNotes': context.resolveLocalized(treatment.safetyNotes),
          'culturalAdvice': context.resolveLocalized(treatment.culturalAdvice),
          'verified': treatment.verified,
          'verifiedBy': ?treatment.verifiedBy,
          if (treatment.verified && treatment.verifiedAt != null)
            'verifiedAt': AgentToolArgs.formatKarachiDate(treatment.verifiedAt!),
          'isDemo': treatment.isDemo,
          'sourceNote':
              treatment.sourceNote == DemoDataPolicy.defaultDosageSourceNote
                  ? 'Confirm dosage with an agricultural expert before real use.'
                  : treatment.sourceNote,
        },
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'diseaseId': disease.id},
        ),
      );
    } on DataUnavailable {
      return ToolResult.failure(
        errorCode: 'unknownDisease',
        errorMessageForModel:
            'No curated disease or treatment record found for "$diseaseId". Do not invent a treatment or dosage.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'diseaseId': diseaseId},
        ),
      );
    }
  }
}
