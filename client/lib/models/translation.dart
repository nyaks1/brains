class GlossRow {
  const GlossRow({required this.source, required this.gloss});

  final String source;
  final String gloss;
}

class HealthStatus {
  const HealthStatus({
    required this.ok,
    required this.mode,
    required this.model,
    required this.hfTokenConfigured,
  });

  final bool ok;
  final String mode;
  final String model;
  final bool hfTokenConfigured;
}

class TranslationResult {
  const TranslationResult({
    required this.original,
    required this.translation,
    required this.sourceLang,
    required this.sourceName,
    required this.targetLang,
    required this.targetName,
    required this.mode,
    required this.model,
    required this.disclaimer,
    required this.rows,
  });

  final String original;
  final String translation;
  final String sourceLang;
  final String sourceName;
  final String targetLang;
  final String targetName;
  final String mode;
  final String model;
  final String disclaimer;
  final List<GlossRow> rows;

  factory TranslationResult.fromJson(Map<String, dynamic> json) {
    final rows = <GlossRow>[];
    final rawRows = json['rows'];
    if (rawRows is List) {
      for (final row in rawRows) {
        if (row is Map) {
          rows.add(
            GlossRow(
              source: '${row['source'] ?? ''}',
              gloss: '${row['gloss'] ?? ''}',
            ),
          );
        }
      }
    }
    return TranslationResult(
      original: '${json['original'] ?? ''}',
      translation: '${json['translation'] ?? ''}',
      sourceLang: '${json['source_lang'] ?? ''}',
      sourceName: '${json['source_name'] ?? ''}',
      targetLang: '${json['target_lang'] ?? ''}',
      targetName: '${json['target_name'] ?? ''}',
      mode: '${json['mode'] ?? 'stub'}',
      model: '${json['model'] ?? ''}',
      disclaimer: '${json['disclaimer'] ?? ''}',
      rows: rows,
    );
  }
}

class ApiException implements Exception {
  ApiException(this.message, {this.unreachable = false, this.statusCode});

  final String message;
  final bool unreachable;
  final int? statusCode;
}

String modeLabel(String mode) {
  switch (mode) {
    case 'hf':
      return 'MzansiLM via Hugging Face';
    case 'local':
      return 'MzansiLM on this machine';
    case 'stub':
      return 'Demo gloss · model not called';
    default:
      return 'Backend offline';
  }
}
