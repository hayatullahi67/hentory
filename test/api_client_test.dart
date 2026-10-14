import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:passpoint/core/api/api.dart';

/// A pretend backend: answers from a handler and records what was asked.
class FakeBackend {
  final List<http.Request> requests = [];
  final Future<http.Response> Function(http.Request request) handler;

  FakeBackend(this.handler);

  http.Client get client => MockClient((request) async {
        requests.add(request);
        return handler(request);
      });
}

http.Response jsonReply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

http.Response errorReply(int status, String code, String message, [Map<String, dynamic>? details]) => jsonReply({
      'error': {'code': code, 'message': message, 'details': ?details},
    }, status);

void main() {
  const signedIn = TokenPair(accessToken: 'old-access', refreshToken: 'old-refresh');

  ApiClient clientFor(FakeBackend backend, {TokenPair? tokens}) => ApiClient(
        httpClient: backend.client,
        tokenStore: MemoryTokenStore(tokens),
        baseUrl: 'https://api.test',
      );

  test('sends the sign-in token and returns the JSON reply', () async {
    final backend = FakeBackend((_) async => jsonReply({'user': {'fullName': 'Sarah'}}));
    final api = clientFor(backend, tokens: signedIn);

    final reply = await api.get('/api/profile');

    expect(reply['user']['fullName'], 'Sarah');
    expect(backend.requests.single.url.toString(), 'https://api.test/api/profile');
    expect(backend.requests.single.headers['Authorization'], 'Bearer old-access');
  });

  test('sends JSON bodies and leaves empty query values out', () async {
    final backend = FakeBackend((_) async => jsonReply({}));
    final api = clientFor(backend, tokens: signedIn);

    await api.post('/api/estate/passes', body: {'visitorName': 'Ade'});
    await api.get('/api/estates', query: {'search': 'palm', 'page': null, 'city': ''}, auth: false);

    expect(jsonDecode(backend.requests[0].body), {'visitorName': 'Ade'});
    expect(backend.requests[0].headers['Content-Type'], startsWith('application/json'));
    expect(backend.requests[1].url.query, 'search=palm');
    expect(backend.requests[1].headers.containsKey('Authorization'), isFalse);
  });

  test('renews an expired token once and repeats the request', () async {
    final backend = FakeBackend((request) async {
      if (request.url.path == '/api/auth/refresh') {
        expect(jsonDecode(request.body), {'refreshToken': 'old-refresh'});
        return jsonReply({'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      if (request.headers['Authorization'] == 'Bearer old-access') {
        return errorReply(401, 'INVALID_ACCESS_TOKEN', 'Your session has expired. Sign in again.');
      }
      return jsonReply({'ok': true});
    });
    final store = MemoryTokenStore(signedIn);
    final api = ApiClient(httpClient: backend.client, tokenStore: store, baseUrl: 'https://api.test');

    expect((await api.get('/api/profile'))['ok'], isTrue);

    final saved = await store.read();
    expect(saved?.accessToken, 'new-access');
    expect(saved?.refreshToken, 'new-refresh');
    expect(backend.requests.map((r) => r.url.path), ['/api/profile', '/api/auth/refresh', '/api/profile']);
  });

  test('requests that fail together share one renewal', () async {
    var refreshes = 0;
    final backend = FakeBackend((request) async {
      if (request.url.path == '/api/auth/refresh') {
        refreshes++;
        return jsonReply({'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      if (request.headers['Authorization'] == 'Bearer old-access') {
        return errorReply(401, 'INVALID_ACCESS_TOKEN', 'expired');
      }
      return jsonReply({'ok': true});
    });
    final api = clientFor(backend, tokens: signedIn);

    await Future.wait([api.get('/a'), api.get('/b'), api.get('/c')]);

    expect(refreshes, 1);
  });

  test('ends the session when the token cannot be renewed', () async {
    final backend = FakeBackend((request) async {
      if (request.url.path == '/api/auth/refresh') {
        return errorReply(401, 'INVALID_REFRESH_TOKEN', 'Sign in again.');
      }
      return errorReply(401, 'INVALID_ACCESS_TOKEN', 'expired');
    });
    final store = MemoryTokenStore(signedIn);
    final api = ApiClient(httpClient: backend.client, tokenStore: store, baseUrl: 'https://api.test');
    var ended = 0;
    api.onSessionEnded.listen((_) => ended++);

    await expectLater(
      api.get('/api/profile'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'SESSION_ENDED')),
    );
    await Future<void>.delayed(Duration.zero);

    expect(ended, 1);
    expect(await store.read(), isNull);
    expect(await api.hasSession(), isFalse);
  });

  test('does not sign the user out when there is simply no internet', () async {
    final store = MemoryTokenStore(signedIn);
    final api = ApiClient(
      httpClient: MockClient((_) async => throw http.ClientException('Connection refused')),
      tokenStore: store,
      baseUrl: 'https://api.test',
    );

    await expectLater(
      api.get('/api/profile'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR')),
    );
    expect(await store.read(), isNotNull);
  });

  test('keeps the user signed in when renewal fails because the server is busy', () async {
    final backend = FakeBackend((request) async {
      if (request.url.path == '/api/auth/refresh') return http.Response('busy', 503);
      return errorReply(401, 'INVALID_ACCESS_TOKEN', 'expired');
    });
    final store = MemoryTokenStore(signedIn);
    final api = ApiClient(httpClient: backend.client, tokenStore: store, baseUrl: 'https://api.test');
    var ended = 0;
    api.onSessionEnded.listen((_) => ended++);

    await expectLater(api.get('/api/profile'), throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 503)));
    await Future<void>.delayed(Duration.zero);

    expect(ended, 0);
    expect(await store.read(), isNotNull);
  });

  test('turns backend errors into messages that can be shown', () async {
    final backend = FakeBackend((request) async {
      switch (request.url.path) {
        case '/locked':
          return errorReply(429, 'TOO_MANY_ATTEMPTS', 'Too many failed attempts. Try again in 15 minute(s).',
              {'retryAfterSeconds': 900});
        case '/form':
          return errorReply(400, 'VALIDATION_ERROR', 'Some of the information sent is not valid.', {
            'fields': {'email': 'Enter a valid email address'},
          });
        default:
          return http.Response('<html>proxy error</html>', 502);
      }
    });
    final api = clientFor(backend);

    final locked = await api.post('/locked', auth: false).then<ApiException?>((_) => null, onError: (e) => e as ApiException);
    expect(locked!.statusCode, 429);
    expect(locked.message, 'Too many failed attempts. Try again in 15 minute(s).');
    expect(locked.details['retryAfterSeconds'], 900);

    final form = await api.post('/form', auth: false).then<ApiException?>((_) => null, onError: (e) => e as ApiException);
    expect(form!.code, 'VALIDATION_ERROR');
    expect(form.message, 'Enter a valid email address');
    expect(form.fieldErrors, {'email': 'Enter a valid email address'});

    final broken = await api.get('/other', auth: false).then<ApiException?>((_) => null, onError: (e) => e as ApiException);
    expect(broken!.statusCode, 502);
    expect(broken.message, 'Something went wrong on our side. Please try again.');
  });

  test('reports when the account must choose its own password', () async {
    final backend = FakeBackend((_) async => errorReply(403, 'PASSWORD_CHANGE_REQUIRED', 'Choose your own password before continuing.'));
    final api = clientFor(backend, tokens: signedIn);
    var asked = 0;
    api.onPasswordChangeRequired.listen((_) => asked++);

    await expectLater(api.get('/api/estate/passes'), throwsA(isA<ApiException>()));
    await Future<void>.delayed(Duration.zero);

    expect(asked, 1);
  });

  test('keeps the tokens from a sign-in reply', () async {
    final store = MemoryTokenStore();
    final api = ApiClient(httpClient: FakeBackend((_) async => jsonReply({})).client, tokenStore: store, baseUrl: 'https://api.test');

    expect(await api.hasSession(), isFalse);
    await api.saveSession({'accessToken': 'a', 'refreshToken': 'r', 'user': {}});

    expect(await api.hasSession(), isTrue);
    expect(await api.refreshToken, 'r');
  });
}
