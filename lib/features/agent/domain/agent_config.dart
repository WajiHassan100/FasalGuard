/// Central configuration for the FasalGuard Gemini tool-calling agent.
abstract final class AgentConfig {
  /// Fast Gemini Flash-class model supported by Firebase AI Logic with native
  /// image input and low-latency function calling (matches firebase_ai SDK's
  /// ExampleModels.flashLite so multi-step tool rounds fit comfortably inside 45s).
  static const String modelName = 'gemini-3.5-flash-lite';

  /// Reference low sampling temperature for non-Gemini-3 models and tests.
  /// Gemini 3.x manages sampling automatically and uses thinkingLevel instead.
  static const double temperature = 0.2;

  /// Maximum tool-call rounds permitted in a single user request.
  static const int maxToolRounds = 6;

  /// Maximum time allowed for a single tool execution.
  static const Duration perToolTimeout = Duration(seconds: 10);

  /// Maximum end-to-end duration for one user turn across all model + tool calls.
  static const Duration totalTimeout = Duration(seconds: 45);

  /// Maximum in-memory conversation messages sent per turn to bound context size.
  static const int maxHistoryTurns = 12;

  /// Character budget for serialized tool result JSON sent back to the model.
  static const int maxToolResultChars = 3500;

  /// Upper token limit per model generation turn.
  static const int maxOutputTokens = 1024;

  /// Backoff delay before a single retry on transient 429/503 model errors.
  static const Duration transientRetryDelay = Duration(milliseconds: 900);
}
