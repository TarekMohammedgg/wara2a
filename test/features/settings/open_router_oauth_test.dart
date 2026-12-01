import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wara2a/features/settings/models/app_settings.dart';
import 'package:wara2a/features/settings/repositories/open_router_oauth.dart';
import 'package:wara2a/features/settings/view_models/settings_cubit.dart';

import '../../helpers/test_app.dart';

void main() {
  group('OpenRouterOAuth', () {
    test('computes the RFC 7636 S256 code challenge', () {
      expect(
        OpenRouterOAuth.codeChallengeFor(
          'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk',
        ),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
      );
    });

    test('connect exchanges the code with S256 PKCE and returns the key', () async {
      Uri? authUrl;
      String? exchangedCode;
      String? exchangedVerifier;
      final oauth = OpenRouterOAuth(
        browserAuth: (url, scheme) async {
          authUrl = url;
          final state = url.queryParameters['state']!;
          return 'wara2a://auth?code=abc&state=$state';
        },
        exchangeCode: (code, verifier) async {
          exchangedCode = code;
          exchangedVerifier = verifier;
          return ' sk-or-test ';
        },
      );

      final key = await oauth.connect();

      expect(key, 'sk-or-test');
      expect(exchangedCode, 'abc');
      expect(authUrl, isNotNull);
      final params = authUrl!.queryParameters;
      expect(params['code_challenge_method'], 'S256');
      expect(params['callback_url'], startsWith('http://localhost:'));
      expect(params['callback_url'], endsWith('/callback'));
      expect(
        params['code_challenge'],
        OpenRouterOAuth.codeChallengeFor(exchangedVerifier!),
      );
    });

    test('connect throws on a state mismatch and never exchanges', () async {
      var exchanged = false;
      final oauth = OpenRouterOAuth(
        browserAuth: (url, scheme) async => 'wara2a://auth?code=abc&state=wrong',
        exchangeCode: (code, verifier) async {
          exchanged = true;
          return 'k';
        },
      );

      await expectLater(
        oauth.connect(),
        throwsA(isA<OpenRouterOAuthException>()),
      );
      expect(exchanged, isFalse);
    });

    test('connect throws when the authorization code is missing', () async {
      final oauth = OpenRouterOAuth(
        browserAuth: (url, scheme) async {
          final state = url.queryParameters['state']!;
          return 'wara2a://auth?state=$state';
        },
        exchangeCode: (code, verifier) async => 'k',
      );

      await expectLater(
        oauth.connect(),
        throwsA(isA<OpenRouterOAuthException>()),
      );
    });

    test('loopback callback 302s to the app scheme with code and state', () async {
      final oauth = OpenRouterOAuth(
        browserAuth: (url, scheme) async {
          // Act as OpenRouter: hit the loopback callback like the browser would.
          final state = url.queryParameters['state']!;
          final callback = Uri.parse(
            url.queryParameters['callback_url']!,
          ).replace(host: '127.0.0.1', query: 'code=abc&state=$state');
          final client = HttpClient();
          addTearDown(client.close);
          final request = await client.getUrl(callback);
          request.followRedirects = false;
          final response = await request.close();
          await response.drain<void>();
          expect(response.statusCode, HttpStatus.found);
          return response.headers.value(HttpHeaders.locationHeader)!;
        },
        exchangeCode: (code, verifier) async => 'k-$code',
      );

      expect(await oauth.connect(), 'k-abc');
    });
  });

  group('SettingsCubit OpenRouter', () {
    test('connectOpenRouter stores the returned key', () async {
      final repository = MemorySettingsRepository();
      final cubit = SettingsCubit(
        repository,
        openRouterOAuth: OpenRouterOAuth(
          browserAuth: (url, scheme) async {
            final state = url.queryParameters['state']!;
            return 'wara2a://auth?code=abc&state=$state';
          },
          exchangeCode: (code, verifier) async => 'k',
        ),
      );
      addTearDown(cubit.close);

      final result = await cubit.connectOpenRouter();

      expect(result, OpenRouterConnectResult.connected);
      expect(cubit.state.settings.openRouterApiKey, 'k');
      expect(repository.value.openRouterApiKey, 'k');
    });

    test('connectOpenRouter reports cancelled when the platform cancels', () async {
      final repository = MemorySettingsRepository();
      final cubit = SettingsCubit(
        repository,
        openRouterOAuth: OpenRouterOAuth(
          browserAuth: (url, scheme) async =>
              throw PlatformException(code: 'CANCELED'),
          exchangeCode: (code, verifier) async => 'k',
        ),
      );
      addTearDown(cubit.close);

      final result = await cubit.connectOpenRouter();

      expect(result, OpenRouterConnectResult.cancelled);
      expect(cubit.state.settings.openRouterApiKey, isNull);
    });

    test('disconnectOpenRouter clears the stored key', () async {
      final repository = MemorySettingsRepository()
        ..value = const AppSettings(openRouterApiKey: 'sk-or-test');
      final cubit = SettingsCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.disconnectOpenRouter();

      expect(cubit.state.settings.openRouterApiKey, isNull);
      expect(repository.value.openRouterApiKey, isNull);
    });
  });
}
