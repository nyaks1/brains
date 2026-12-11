import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:brains/data/sample.dart';
import 'package:brains/models/translation.dart';
import 'package:brains/theme/brains_theme.dart';
import 'package:brains/widgets/frame.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result});

  final TranslationResult result;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: result.translation));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Gloss copied')));
  }

  @override
  Widget build(BuildContext context) {
    final isSample = result.original.trim() == sampleLyrics;
    return Scaffold(
      backgroundColor: BrainsColors.bg,
      body: BrainsFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                ),
                Text(
                  'Brains',
                  style: syne(22, FontWeight.w700, BrainsColors.cream),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isSample ? sampleTitle : 'Gloss',
              style: syne(32, FontWeight.w700, BrainsColors.cream, height: 1.1),
            ),
            const SizedBox(height: 8),
            Text(
              '${result.sourceName} → ${result.targetName}',
              style: outfit(16, FontWeight.w500, BrainsColors.gold),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: BrainsColors.surface2,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: BrainsColors.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Text(
                    '${modeLabel(result.mode)} · ${result.model}',
                    style: outfit(13, FontWeight.w500, BrainsColors.cream),
                  ),
                ),
              ),
            ),
            if (isSample) ...[
              const SizedBox(height: 10),
              Text(
                sampleNote,
                style: outfit(
                  13,
                  FontWeight.w400,
                  BrainsColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (result.rows.isNotEmpty)
              Sheet(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < result.rows.length; i++) ...[
                      if (i > 0) ...[
                        const Divider(height: 28, color: BrainsColors.line),
                      ],
                      Text(
                        result.rows[i].source,
                        style: outfit(
                          14,
                          FontWeight.w400,
                          BrainsColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        result.rows[i].gloss,
                        style: outfit(
                          18,
                          FontWeight.w500,
                          BrainsColors.cream,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final original = _Block(
                    title: 'Original',
                    text: result.original,
                  );
                  final gloss = _Block(
                    title: result.targetName,
                    text: result.translation,
                  );
                  if (constraints.maxWidth < 560) {
                    return Column(
                      children: [original, const SizedBox(height: 12), gloss],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: original),
                      const SizedBox(width: 12),
                      Expanded(child: gloss),
                    ],
                  );
                },
              ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _copy(context),
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Copy gloss'),
              style: OutlinedButton.styleFrom(
                foregroundColor: BrainsColors.gold,
                side: const BorderSide(color: BrainsColors.gold),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: outfit(15, FontWeight.w600, BrainsColors.gold),
              ),
            ),
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: BrainsColors.gold.withValues(alpha: 0.8),
                    width: 3,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 0, 2),
                child: SelectableText(
                  result.disclaimer,
                  style: outfit(
                    13,
                    FontWeight.w400,
                    BrainsColors.muted,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Sheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: outfit(
              12,
              FontWeight.w600,
              BrainsColors.gold,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            text,
            style: outfit(
              16,
              FontWeight.w400,
              BrainsColors.cream,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
