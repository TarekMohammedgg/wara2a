import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wara2a/core/ai/cloud/open_router_embeddings_client.dart';
import 'package:wara2a/core/ai/embedding/embedding_vector_validator.dart';
import 'package:wara2a/core/ai/embedding/open_router_embedding_artifact.dart';
import 'package:wara2a/core/ai/embedding/open_router_embedding_engine.dart';

void main() {
  test(
    'normalizes provider vectors that are only nearly unit length',
    () async {
      const dims = OpenRouterEmbeddingArtifact.dimensions;
      // Norm 0.99987, as observed from OpenRouter on a real device.
      final raw = List<double>.filled(dims, 0.99987 / math.sqrt(dims));
      final engine = OpenRouterEmbeddingEngine(
        resolveApiKey: () async => 'sk-or-test',
        clientFactory: (key) => _FakeClient(raw),
      );
      addTearDown(engine.dispose);
      await engine.refresh();

      final output = await engine.embedQuery('شاحن');

      expect(
        () => EmbeddingVectorValidator.validateNormalized(
          output.vector,
          dimensions: dims,
        ),
        returnsNormally,
      );
    },
  );
}

class _FakeClient extends OpenRouterEmbeddingsClient {
  _FakeClient(this.vector) : super(apiKey: 'sk-or-test');

  final List<double> vector;

  @override
  Future<OpenRouterEmbeddingResult> embed(
    OpenRouterEmbeddingRequest request, {
    bool Function()? isCancelled,
  }) async => OpenRouterEmbeddingResult(
    vector: vector,
    modelId: OpenRouterEmbeddingArtifact.modelId,
    dimensions: vector.length,
  );
}
