import 'dart:math' as math;

import '../../../../core/data/data_origin.dart';
import '../../../../core/data/data_unavailable.dart';
import '../../../crops/domain/crop_repository.dart';
import '../../../diseases/domain/disease_repository.dart';
import '../../../store/domain/product.dart';
import '../../../store/domain/product_repository.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool searching demo Agri-Store products without favoring sponsored items.
class ListProductsTool extends AgentTool {
  ListProductsTool({
    required this.productRepository,
    required this.cropRepository,
    required this.diseaseRepository,
    this.readCatalogOrigin,
  });

  static const int maxReturnedProducts = 8;

  final ProductRepository productRepository;
  final CropRepository cropRepository;
  final DiseaseRepository diseaseRepository;
  final DataOrigin Function()? readCatalogOrigin;

  @override
  String get name => 'list_products';

  @override
  String get description =>
      'Searches up to 8 Agri-Store products (pesticides, fungicides, insecticides, fertilizers, seeds) matching filters. Sponsored items are marked clearly and are never boosted ahead of organic matches.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'query': AgentParamSchema.string(
          description: 'Optional search text matching product name or active ingredient.',
        ),
        'category': AgentParamSchema.string(
          description: 'Optional category filter.',
          enumValues: <String>[
            'pesticide',
            'fungicide',
            'insecticide',
            'fertilizer',
            'seed',
          ],
        ),
        'cropId': AgentParamSchema.string(
          description: 'Optional crop ID: wheat, rice, cotton, sugarcane, or maize.',
          enumValues: <String>['wheat', 'rice', 'cotton', 'sugarcane', 'maize'],
        ),
        'diseaseId': AgentParamSchema.string(
          description: 'Optional catalog disease ID to match recommended treatments.',
        ),
        'sponsoredOnly': AgentParamSchema.boolean(
          description: 'When true, returns only sponsored/partner items.',
        ),
      };

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String? query;
    final String? categoryRaw;
    final String? cropId;
    final String? diseaseId;
    final bool sponsoredOnly;

    try {
      query = AgentToolArgs.optionalString(args, 'query');
      categoryRaw = AgentToolArgs.optionalString(args, 'category');
      cropId = AgentToolArgs.optionalString(args, 'cropId');
      diseaseId = AgentToolArgs.optionalString(args, 'diseaseId');
      sponsoredOnly = AgentToolArgs.optionalBool(args, 'sponsoredOnly') ?? false;
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    ProductCategory? category;
    if (categoryRaw != null) {
      try {
        category = ProductCategory.fromId(categoryRaw);
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'invalidCategory',
          errorMessageForModel:
              'Unknown product category "$categoryRaw". Allowed: pesticide, fungicide, insecticide, fertilizer, seed.',
          stepSummary: AgentStepSummary(toolName: name),
        );
      }
    }

    if (cropId != null) {
      try {
        await cropRepository.getById(cropId);
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'unknownCrop',
          errorMessageForModel: 'Unknown cropId "$cropId".',
          stepSummary: AgentStepSummary(toolName: name),
        );
      }
    }

    if (diseaseId != null) {
      try {
        await diseaseRepository.getById(diseaseId);
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'unknownDisease',
          errorMessageForModel: 'Unknown diseaseId "$diseaseId".',
          stepSummary: AgentStepSummary(toolName: name),
        );
      }
    }

    try {
      var products = await productRepository.getAll(
        category: category,
        cropId: cropId,
        sponsoredOnly: sponsoredOnly,
        query: query,
      );

      if (diseaseId != null) {
        products = products
            .where((p) => p.relatedDiseaseIds.contains(diseaseId))
            .toList(growable: false);
      }

      // Preserve repository order strictly so sponsored items never jump ahead.
      final count = math.min(maxReturnedProducts, products.length);
      final compactItems = <Map<String, Object?>>[];
      for (var i = 0; i < count; i++) {
        final p = products[i];
        compactItems.add(<String, Object?>{
          'id': p.id,
          'name': context.resolveLocalized(p.names),
          'category': p.category.id,
          'packSize': p.packSize,
          'unit': p.unit,
          'pricePkr': p.pricePkr,
          'inStock': p.inStock,
          'sponsored': p.sponsored,
          'isDemo': p.isDemo,
          if (p.sponsored && p.partnerLabel != null)
            'partnerLabel': context.resolveLocalized(p.partnerLabel!),
        });
      }

      final origin = readCatalogOrigin?.call() ?? const DataOrigin.bundled();

      return ToolResult.success(
        data: <String, Object?>{
          'totalMatches': products.length,
          'returnedCount': compactItems.length,
          'products': compactItems,
          'isDemo': products.any((p) => p.isDemo),
          'catalogOrigin': origin.type.name,
          if (origin.updatedAt != null)
            'catalogUpdatedAt': origin.updatedAt!.toUtc().toIso8601String(),
        },
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{
            'query': ?query,
            'category': ?categoryRaw,
            'cropId': ?cropId,
            'diseaseId': ?diseaseId,
          },
        ),
      );
    } on DataUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: 'storeUnavailable',
        errorMessageForModel:
            'Agri-Store catalog could not be loaded (${e.reason}). Do not invent products or prices.',
        stepSummary: AgentStepSummary(toolName: name),
      );
    }
  }
}
