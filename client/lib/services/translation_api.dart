import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:brains/models/translation.dart';

class TranslationApi {
  TranslationApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = _trim(
        baseUrl ??
            const String.fromEnvironment(
              'API_BASE',
              defaultValue: 'http://127.0.0.1:8000',
            ),
      );

  final http.Client _client;
  final String baseUrl;

  static String _trim(String value) {
    var next = value;
    while (next.endsWith('/')) {
      next = next.substring(0, next.length - 1);
    }
    return next;
  }

  Future<HealthStatus> health() async {
    final body = await _get('/api/health');
    return HealthStatus(
      ok: body['ok'] == true,
      mode: '${body['mode'] ?? 'stub'}',
      model: '${body['model'] ?? ''}',
      hfTokenConfigured: body['hf_token_configured'] == true,
    );
  }

  Future<TranslationResult> translate({
    required String lyrics,
    required String sourceLang,
    required String targetLang,
    String? forceMode,
  }) async {
    final body = await _post('/api/translate', {
      'lyrics': lyrics,
      'source_lang': sourceLang,
      'target_lang': targetLang,
      'force_mode': ?forceMode,
    });
    return TranslationResult.fromJson(body);
  }

  Future<Map<String, dynamic>> _get(String path) {
    return _send(() {
      return _client
          .get(Uri.parse('$baseUrl$path'), headers: _headers)
          .timeout(const Duration(seconds: 15));
    });
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload,
  ) {
    return _send(() {
      return _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 100));
    });
  }

  Map<String, String> get _headers => const {
    'accept': 'application/json',
    'content-type': 'application/json',
  };

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request();
      return _decode(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'The request timed out. The model may still be loading. Try again, or show a demo gloss.',
      );
    } on http.ClientException {
      throw ApiException(_offline(), unreachable: true);
    } on FormatException {
      throw ApiException(
        'The backend returned something Brains did not understand.',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.body.isEmpty) {
      if (response.statusCode >= 400) {
        throw ApiException('The backend returned ${response.statusCode}.');
      }
      return {};
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw ApiException(
        'The backend returned something Brains did not understand.',
      );
    }
    final body = Map<String, dynamic>.from(decoded);
    if (response.statusCode >= 400) {
      throw ApiException(
        _detail(body) ?? 'The backend returned ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  String? _detail(Map<String, dynamic> body) {
    final detail = body['detail'];
    if (detail is String && detail.trim().isNotEmpty) return detail.trim();
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map && first['msg'] is String) {
        return (first['msg'] as String).trim();
      }
    }
    return null;
  }

  String _offline() {
    return "Can't reach the Brains backend at $baseUrl. "
        'Start it with uvicorn (see the README) and try again.';
  }
}
