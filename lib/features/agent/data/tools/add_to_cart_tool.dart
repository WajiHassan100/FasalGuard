import '../../../../core/data/data_unavailable.dart';
import '../../../cart/domain/cart_action_result.dart';
import '../../../cart/domain/cart_item.dart';
import '../../../cart/domain/cart_service.dart';
import '../../../diseases/domain/disease_repository.dart';
import '../../../store/domain/product.dart';
import '../../../store/domain/product_repository.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Side-effect tool adding a recommended Agri-Store product to the farmer's
/// cart flagged for manual approval (never places an order).
class AddToCartTool extends AgentTool {
  AddToCartTool({
    required this.cartService,
    required this.readCartItems,
    required this.productRepository,
    required this.diseaseRepository,
  });

  final CartService cartService;
  final List<CartItem> Function() readCartItems;
  final ProductRepository productRepository;
  final DiseaseRepository diseaseRepository;

  @override
  String get name => 'add_to_cart';

  @override
  String get description =>
      'Adds a recommended catalog product to the farmer\'s Agri-Store cart for review and manual approval. Never places an order or charges anything.';

  @override
  bool get sideEffect => true;

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'productId': AgentParamSchema.string(
          description: 'Catalog product ID returned by list_products or get_treatment.',
        ),
        'quantity': AgentParamSchema.integer(
          description: 'Quantity to add (1 to 10 packs).',
          minimum: 1,
          maximum: 10,
        ),
        'reason': AgentParamSchema.string(
          description: 'Short explanation shown in the cart why this medicine was suggested.',
        ),
        'diseaseId': AgentParamSchema.string(
          description: 'Optional catalog disease ID associated with this recommendation.',
        ),
      };

  @override
  List<String> get requiredParameters =>
      const <String>['productId', 'quantity', 'reason'];

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String productId;
    final int quantity;
    final String reason;
    final String? diseaseId;

    try {
      productId = AgentToolArgs.requireString(args, 'productId');
      quantity = AgentToolArgs.requireInt(args, 'quantity');
      reason = AgentToolArgs.requireString(args, 'reason');
      diseaseId = AgentToolArgs.optionalString(args, 'diseaseId');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name, sideEffect: true),
      );
    }

    if (quantity < 1 || quantity > 10) {
      return ToolResult.failure(
        errorCode: 'invalidQuantity',
        errorMessageForModel: 'Quantity must be between 1 and 10.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'productId': productId},
        ),
      );
    }

    final Product product;
    try {
      product = await productRepository.getById(productId);
    } on DataUnavailable {
      return ToolResult.failure(
        errorCode: 'notFound',
        errorMessageForModel:
            'Product "$productId" was not found in the catalog. Use list_products to find valid product IDs.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'productId': productId},
        ),
      );
    }

    if (diseaseId != null) {
      try {
        await diseaseRepository.getById(diseaseId);
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'unknownDisease',
          errorMessageForModel: 'Unknown diseaseId "$diseaseId".',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'productId': productId},
          ),
        );
      }
    }

    final requestedDiseaseKey = diseaseId?.trim() ?? '';
    for (final existing in readCartItems()) {
      if (existing.productId == product.id &&
          existing.source == CartItemSource.agent &&
          (existing.diseaseId ?? '') == requestedDiseaseKey) {
        final productName = context.resolveLocalized(product.names);
        return ToolResult.success(
          data: <String, Object?>{
            'status': 'alreadyInCart',
            'productId': product.id,
            'productName': productName,
            'quantityInCart': existing.quantity,
            'pricePkr': product.pricePkr,
            'isDemo': true,
            'note':
                'Recommended item is already queued in the farmer\'s cart for review.',
          },
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{
              'productId': product.id,
              'quantity': '${existing.quantity}',
            },
          ),
        );
      }
    }

    final result = await cartService.addRecommendedForApproval(
      product.id,
      quantity,
      reason,
      diseaseId,
    );

    final productName = context.resolveLocalized(product.names);
    switch (result.status) {
      case CartActionStatus.added:
      case CartActionStatus.updated:
        return ToolResult.success(
          data: <String, Object?>{
            'status': result.status.name,
            'productId': product.id,
            'productName': productName,
            'quantityInCart': result.quantity,
            'pricePkr': product.pricePkr,
            'isDemo': true,
            'note':
                'Added to the farmer\'s cart for review only; no order has been placed.',
          },
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{
              'productId': product.id,
              'quantity': '${result.quantity}',
            },
          ),
        );
      case CartActionStatus.maxReached:
        if (result.cappedAtMax) {
          return ToolResult.success(
            data: <String, Object?>{
              'status': 'cappedAtMax',
              'productId': product.id,
              'productName': productName,
              'quantityInCart': result.quantity,
              'pricePkr': product.pricePkr,
              'isDemo': true,
              'note':
                  'Cart quantity reached the maximum of 10 packs; queued for farmer review only.',
            },
            stepSummary: AgentStepSummary(
              toolName: name,
              sideEffect: true,
              params: <String, String>{
                'productId': product.id,
                'quantity': '${result.quantity}',
              },
            ),
          );
        }
        return ToolResult.failure(
          errorCode: 'maxReached',
          errorMessageForModel:
              'Cart already contains the maximum limit of 10 packs for "$productName".',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'productId': product.id},
          ),
        );
      case CartActionStatus.outOfStock:
        return ToolResult.failure(
          errorCode: 'outOfStock',
          errorMessageForModel:
              'Product "$productName" (${product.id}) is currently out of stock. Use list_products to suggest an in-stock alternative.',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'productId': product.id},
          ),
        );
      case CartActionStatus.productUnavailable:
        return ToolResult.failure(
          errorCode: 'notFound',
          errorMessageForModel: 'Product "$productId" is unavailable.',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'productId': productId},
          ),
        );
      case CartActionStatus.invalidQuantity:
        return ToolResult.failure(
          errorCode: 'invalidQuantity',
          errorMessageForModel: 'Quantity must be between 1 and 10.',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'productId': product.id},
          ),
        );
      case CartActionStatus.removed:
      case CartActionStatus.restored:
        return ToolResult.failure(
          errorCode: 'unexpectedCartStatus',
          errorMessageForModel: 'Unexpected cart state while adding item.',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'productId': product.id},
          ),
        );
    }
  }
}
