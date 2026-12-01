import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// Opens a browser tab and returns the URL OpenRouter redirected back to.
typedef OpenRouterBrowserAuth =
    Future<String> Function(Uri authUrl, String callbackScheme);

/// Exchanges a PKCE authorization code for a user-scoped key.
typedef OpenRouterCodeExchange =
    Future<String> Function(String code, String codeVerifier);

class OpenRouterOAuthException implements Exception {
  const OpenRouterOAuthException(this.message);
  final String message;
  @override
  String toString() => 'OpenRouterOAuthException: $message';
}

/// OpenRouter OAuth PKCE (S256): https://openrouter.ai/docs/use-cases/oauth-pkce
/// The returned key is stored by `SettingsRepository` in secure storage.
class OpenRouterOAuth {
  OpenRouterOAuth({
    OpenRouterBrowserAuth? browserAuth,
    OpenRouterCodeExchange? exchangeCode,
    Random? random,
  }) : _browserAuth = browserAuth ?? _flutterWebAuth,
       _exchangeCode = exchangeCode ?? _exchangeOverHttp,
       _random = random ?? Random.secure();

  /// OpenRouter only accepts https or localhost callbacks (custom schemes are
  /// redirected to its home page), so it calls back a one-shot loopback
  /// server, which 302s to this scheme for the Auth Tab to capture.
  static const callbackScheme = 'wara2a';
  static const appCallbackUrl = '$callbackScheme://auth';
  static final authorizeUri = Uri.parse('https://openrouter.ai/auth');
  static final exchangeUri = Uri.parse(
    'https://openrouter.ai/api/v1/auth/keys',
  );

  final OpenRouterBrowserAuth _browserAuth;
  final OpenRouterCodeExchange _exchangeCode;
  final Random _random;

  /// Runs the full flow. Throws [OpenRouterOAuthException] on failure and
  /// lets the platform's cancel error (PlatformException CANCELED) propagate.
  Future<String> connect() async {
    final verifier = _randomToken(32);
    final state = _randomToken(16);
    final bridge = await _LoopbackBridge.start();
    final String redirected;
    try {
      final authUrl = authorizeUri.replace(
        queryParameters: {
          'callback_url': bridge.callbackUrl,
          'code_challenge': codeChallengeFor(verifier),
          'code_challenge_method': 'S256',
          'state': state,
          'key_label': 'Wara2a',
        },
      );
      redirected = await _browserAuth(authUrl, callbackScheme);
    } finally {
      await bridge.close();
    }

    final result = Uri.parse(redirected);
    if (result.queryParameters['state'] != state) {
      throw const OpenRouterOAuthException('state mismatch');
    }
    final code = result.queryParameters['code'];
    if (code == null || code.isEmpty) {
      throw const OpenRouterOAuthException('missing authorization code');
    }
    final key = (await _exchangeCode(code, verifier)).trim();
    if (key.isEmpty) {
      throw const OpenRouterOAuthException('empty key');
    }
    return key;
  }

  /// RFC 7636 S256: base64url(sha256(verifier)) without padding.
  static String codeChallengeFor(String verifier) =>
      _base64UrlNoPad(sha256.convert(ascii.encode(verifier)).bytes);

  String _randomToken(int bytes) =>
      _base64UrlNoPad(List<int>.generate(bytes, (_) => _random.nextInt(256)));

  static String _base64UrlNoPad(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static Future<String> _flutterWebAuth(Uri authUrl, String scheme) =>
      FlutterWebAuth2.authenticate(
        url: authUrl.toString(),
        callbackUrlScheme: scheme,
      );

  static Future<String> _exchangeOverHttp(
    String code,
    String codeVerifier,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.postUrl(exchangeUri);
      request.headers.contentType = ContentType.json;
      request.add(
        utf8.encode(
          jsonEncode({
            'code': code,
            'code_verifier': codeVerifier,
            'code_challenge_method': 'S256',
          }),
        ),
      );
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      final body = await utf8.decodeStream(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw OpenRouterOAuthException('exchange failed ${response.statusCode}');
      }
      final decoded = jsonDecode(body);
      final key = decoded is Map ? decoded['key'] : null;
      if (key is! String) {
        throw const OpenRouterOAuthException('no key in response');
      }
      return key;
    } finally {
      client.close(force: true);
    }
  }
}

/// One-shot loopback server: forwards OpenRouter's
/// `http://localhost:<port>/callback?code=..&state=..` to `wara2a://auth?..`.
/// Bound to loopback only, so other devices cannot reach it; the state check
/// in [OpenRouterOAuth.connect] still rejects anything we did not start.
class _LoopbackBridge {
  _LoopbackBridge(this._servers);

  final List<HttpServer> _servers;

  String get callbackUrl => 'http://localhost:${_servers.first.port}/callback';

  static Future<_LoopbackBridge> start() async {
    final v4 = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final servers = [v4];
    try {
      // Browsers may resolve "localhost" to ::1; listen there on the same port.
      servers.add(await HttpServer.bind(InternetAddress.loopbackIPv6, v4.port));
    } on SocketException {
      // No IPv6 loopback on this device; IPv4 is enough.
    }
    final bridge = _LoopbackBridge(servers);
    for (final server in servers) {
      server.listen(bridge._handle);
    }
    return bridge;
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    if (request.uri.path == '/callback') {
      final target = Uri.parse(
        OpenRouterOAuth.appCallbackUrl,
      ).replace(query: request.uri.query);
      response
        ..statusCode = HttpStatus.found
        ..headers.set(HttpHeaders.locationHeader, target.toString());
    } else {
      response.statusCode = HttpStatus.notFound;
    }
    await response.close();
  }

  Future<void> close() =>
      Future.wait(_servers.map((server) => server.close(force: true)));
}
