import 'package:flutter_test/flutter_test.dart';
import 'package:wara2a/core/ai/ai_runtime_error.dart';

void main() {
  test('openRouterHttpErrorCode maps HTTP status codes', () {
    expect(openRouterHttpErrorCode(401), AiErrorCode.authenticationFailed);
    expect(openRouterHttpErrorCode(403), AiErrorCode.authenticationFailed);
    expect(openRouterHttpErrorCode(402), AiErrorCode.insufficientCredits);
    expect(openRouterHttpErrorCode(500), AiErrorCode.inferenceFailed);
    expect(openRouterHttpErrorCode(429), AiErrorCode.inferenceFailed);
  });
}
