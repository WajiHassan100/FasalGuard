import 'agent_model.dart';
import 'agent_tool.dart';

/// Immutable registry of FasalGuard's curated agent tools.
///
/// Enforces the safety boundary that no checkout, payment, user-deletion, or
/// arbitrary messaging tool can ever be registered or executed.
class AgentToolRegistry {
  AgentToolRegistry({required List<AgentTool> tools})
      : _toolsByName = Map<String, AgentTool>.unmodifiable(<String, AgentTool>{
          for (final tool in tools) tool.name: tool,
        }) {
    if (_toolsByName.length != tools.length) {
      throw ArgumentError('Duplicate tool names detected in AgentToolRegistry');
    }
    for (final name in _toolsByName.keys) {
      if (forbiddenToolNames.contains(name)) {
        throw StateError('Forbidden unsafe tool "$name" cannot be registered.');
      }
    }
  }

  /// Explicitly forbidden capabilities never permitted in FasalGuard's agent.
  static const Set<String> forbiddenToolNames = <String>{
    'place_order',
    'checkout',
    'pay',
    'process_payment',
    'delete_user',
    'delete_account',
    'send_sms',
    'send_message',
  };

  final Map<String, AgentTool> _toolsByName;

  List<AgentTool> get tools => List<AgentTool>.unmodifiable(_toolsByName.values);

  List<AgentToolDeclaration> get declarations =>
      _toolsByName.values.map((t) => t.toDeclaration()).toList(growable: false);

  bool containsTool(String name) => _toolsByName.containsKey(name);

  AgentTool? toolByName(String name) => _toolsByName[name];

  /// Executes [name] with [args], returning a structured failure rather than throwing.
  Future<ToolResult> execute(
    String name,
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final tool = _toolsByName[name];
    if (tool == null) {
      return ToolResult.failure(
        errorCode: 'unknownTool',
        errorMessageForModel:
            'Tool "$name" does not exist. Choose strictly from the declared tools.',
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    try {
      return await tool.execute(args, context);
    } catch (_) {
      return ToolResult.failure(
        errorCode: 'toolExecutionFailed',
        errorMessageForModel:
            'Tool "$name" failed unexpectedly. Explain the gap clearly without guessing.',
        stepSummary: AgentStepSummary(
          toolName: tool.name,
          sideEffect: tool.sideEffect,
        ),
      );
    }
  }
}
