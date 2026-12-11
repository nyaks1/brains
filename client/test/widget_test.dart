import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brains/data/sample.dart';
import 'package:brains/main.dart';
import 'package:brains/services/translation_api.dart';

class _FixtureClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    Object? payload;
    if (request is http.Request && request.body.isNotEmpty) {
      payload = jsonDecode(request.body);
    }
    final Map<String, dynamic> json;
    if (path.endsWith('/api/health')) {
      json = {
        'ok': true,
        'mode': 'stub',
        'model': 'uctnlp/mzansilm-125m',
        'hf_token_configured': false,
      };
    } else if (path.endsWith('/api/translate')) {
      final lyrics = (payload as Map)['lyrics'] as String;
      json = {
        'original': lyrics,
        'translation': 'Hello, my friend\nWe dance at night',
        'source_lang': 'zul',
        'source_name': 'isiZulu',
        'target_lang': 'eng',
        'target_name': 'English',
        'mode': 'stub',
        'model': 'uctnlp/mzansilm-125m',
        'disclaimer': 'Demo gloss. MzansiLM was not called.',
        'rows': [
          {'source': 'Sawubona, my friend', 'gloss': 'Hello, my friend'},
          {'source': 'Siyadansa ebusuku', 'gloss': 'We dance at night'},
        ],
      };
    } else {
      throw StateError('unexpected $path');
    }
    final bytes = utf8.encode(jsonEncode(json));
    return http.StreamedResponse(
      Stream<List<int>>.value(bytes),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TranslationApi api() {
    return TranslationApi(
      client: _FixtureClient(),
      baseUrl: 'http://127.0.0.1:8000',
    );
  }

  testWidgets('narrow home lays out', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(BrainsApp(api: api()));
    await tester.pumpAndSettle();
    expect(find.text('Brains'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sample lyrics translate into a gloss', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(BrainsApp(api: api()));
    await tester.pumpAndSettle();

    expect(find.text('Brains'), findsOneWidget);
    expect(find.textContaining('uctnlp/mzansilm-125m'), findsOneWidget);
    expect(find.textContaining('MzansiLM continues text'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sample-button')));
    await tester.pump();

    final field = tester.widget<TextField>(
      find.byKey(const Key('lyrics-field')),
    );
    expect(field.controller!.text, sampleLyrics);
    expect(find.byKey(const Key('sample-note')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('translate-button')));
    await tester.tap(find.byKey(const Key('translate-button')));
    await tester.pumpAndSettle();

    expect(find.text('We dance at night'), findsOneWidget);
    expect(find.textContaining('was not called'), findsOneWidget);
    expect(find.text('isiZulu → English'), findsOneWidget);
  });

  testWidgets('about names the model and the licence', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(BrainsApp(api: api()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.textContaining('UCT NLP'), findsOneWidget);
    expect(find.textContaining('Apache 2.0'), findsWidgets);
    expect(find.textContaining('isiZulu · zul'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
