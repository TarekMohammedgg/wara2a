enum AiErrorCode {
  unsupportedPlatform,
  incompatibleArtifact,
  modelNotInstalled,
  modelVerificationFailed,
  insufficientStorage,
  invalidImage,
  initializationFailed,
  inferenceFailed,
  authenticationFailed,
  insufficientCredits,
  invalidRuntimeResponse,
  invalidModelOutput,
  timeout,
  cancelled,
  busy,
  disposed,
}

/// Maps an OpenRouter HTTP failure status to an error code.
AiErrorCode openRouterHttpErrorCode(int statusCode) => switch (statusCode) {
  401 || 403 => AiErrorCode.authenticationFailed,
  402 => AiErrorCode.insufficientCredits,
  _ => AiErrorCode.inferenceFailed,
};

class AiRuntimeException implements Exception {
  const AiRuntimeException({
    required this.code,
    required this.message,
    this.stage,
    this.recoverable = true,
    this.cause,
  });

  final AiErrorCode code;
  final String message;
  final String? stage;
  final bool recoverable;
  final Object? cause;

  @override
  String toString() {
    final stageLabel = stage == null ? '' : ' [$stage]';
    return 'AiRuntimeException.${code.name}$stageLabel: $message';
  }
}
