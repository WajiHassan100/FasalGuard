import 'package:flutter/foundation.dart';

import '../../cart/domain/cart_item.dart';
import '../../diseases/domain/disease.dart';
import '../../diseases/domain/treatment.dart';
import '../../scheduler/domain/spray_task.dart';
import '../../weather/domain/karachi_time.dart';
import 'scan_record.dart';

/// Real-state verification output for a Crop Doctor treatment plan.
@immutable
class PlanVerificationResult {
  const PlanVerificationResult({
    required this.planStatus,
    required this.missingSteps,
    required this.sprayTask,
    required this.cartProductIds,
    this.sprayDoneByUser = false,
    this.cartDoneByUser = false,
  });

  final PlanStatus planStatus;
  final List<PlanMissingStep> missingSteps;
  final SprayTask? sprayTask;
  final List<String> cartProductIds;
  final bool sprayDoneByUser;
  final bool cartDoneByUser;

  bool get isComplete => missingSteps.isEmpty && planStatus == PlanStatus.complete;
}

/// Inspects persisted [SprayTask] and [CartItem] state to verify whether required
/// treatment steps actually completed instead of trusting LLM claims.
class PlanVerifier {
  const PlanVerifier();

  PlanVerificationResult verify({
    required Disease disease,
    required Treatment? treatment,
    required List<SprayTask> tasks,
    required List<CartItem> cartItems,
    required DateTime now,
    String? linkedSprayTaskId,
    List<String> linkedCartProductIds = const <String>[],
  }) {
    final missing = <PlanMissingStep>[];
    if (treatment == null) {
      missing.add(PlanMissingStep.treatmentLookup);
    }

    if (!disease.hasChemicalControl) {
      return PlanVerificationResult(
        planStatus: missing.isEmpty ? PlanStatus.complete : PlanStatus.partial,
        missingSteps: List<PlanMissingStep>.unmodifiable(missing),
        sprayTask: null,
        cartProductIds: const <String>[],
      );
    }

    final matchedTask = _findMatchingSprayTask(
      tasks: tasks,
      diseaseId: disease.id,
      linkedSprayTaskId: linkedSprayTaskId,
      now: now,
    );
    if (matchedTask == null) {
      missing.add(PlanMissingStep.spraySchedule);
    }

    final relatedProductIds = treatment?.medicineProductIds ?? const <String>[];
    final matchedCartItems = _findMatchingCartItems(
      cartItems: cartItems,
      diseaseId: disease.id,
      relatedProductIds: relatedProductIds,
      linkedCartProductIds: linkedCartProductIds,
    );
    if (matchedCartItems.isEmpty) {
      missing.add(PlanMissingStep.cartItem);
    }

    final matchedProductIds = matchedCartItems
        .map((item) => item.productId)
        .toSet()
        .toList(growable: false);

    return PlanVerificationResult(
      planStatus: missing.isEmpty ? PlanStatus.complete : PlanStatus.partial,
      missingSteps: List<PlanMissingStep>.unmodifiable(missing),
      sprayTask: matchedTask,
      cartProductIds: List<String>.unmodifiable(matchedProductIds),
      sprayDoneByUser: matchedTask?.createdBy == SprayTaskSource.user,
      cartDoneByUser: matchedCartItems.isNotEmpty &&
          matchedCartItems.every((item) => item.source == CartItemSource.user),
    );
  }

  /// Finds the active non-cancelled task linked to [linkedSprayTaskId] or [diseaseId].
  SprayTask? _findMatchingSprayTask({
    required List<SprayTask> tasks,
    required String diseaseId,
    required String? linkedSprayTaskId,
    required DateTime now,
  }) {
    if (linkedSprayTaskId != null && linkedSprayTaskId.isNotEmpty) {
      for (final task in tasks) {
        if (task.id == linkedSprayTaskId &&
            task.status != SprayTaskStatus.cancelled) {
          return task;
        }
      }
    }

    final todayDay = KarachiTime.karachiDay(now);
    final candidates = tasks.where((task) {
      if (task.diseaseId != diseaseId) return false;
      if (task.status == SprayTaskStatus.cancelled ||
          task.status == SprayTaskStatus.completed) {
        return false;
      }
      final taskDay = KarachiTime.karachiDay(task.scheduledDate);
      return !taskDay.isBefore(todayDay);
    }).toList();

    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      final agentOrder = (b.createdBy == SprayTaskSource.agent ? 1 : 0) -
          (a.createdBy == SprayTaskSource.agent ? 1 : 0);
      if (agentOrder != 0) return agentOrder;
      return b.createdAt.compareTo(a.createdAt);
    });
    return candidates.first;
  }

  List<CartItem> _findMatchingCartItems({
    required List<CartItem> cartItems,
    required String diseaseId,
    required List<String> relatedProductIds,
    required List<String> linkedCartProductIds,
  }) {
    final matches = cartItems.where((item) {
      if (item.diseaseId == diseaseId) return true;
      if (relatedProductIds.contains(item.productId)) return true;
      return linkedCartProductIds.contains(item.productId);
    }).toList(growable: false);

    if (matches.isEmpty) return const <CartItem>[];
    final agentMatches = matches
        .where((item) => item.source == CartItemSource.agent)
        .toList(growable: false);
    return agentMatches.isNotEmpty ? agentMatches : matches;
  }
}
