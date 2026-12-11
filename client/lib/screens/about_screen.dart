import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:brains/data/languages.dart';
import 'package:brains/theme/brains_theme.dart';
import 'package:brains/widgets/frame.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final opened = await launchUrl(Uri.parse(url));
    if (!context.mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Open this link in a browser: $url')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BrainsColors.bg,
      body: BrainsFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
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
              'A lyrics helper, not a finished translator.',
              style: syne(
                30,
                FontWeight.w700,
                BrainsColors.cream,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Nyakallo Masiu is building Brains for himself first, so a song can be followed all the way through instead of only felt. It does not stream music, and it does not claim studio-quality translation.',
              style: outfit(
                16,
                FontWeight.w400,
                BrainsColors.cream,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'The model',
              style: syne(20, FontWeight.w700, BrainsColors.gold),
            ),
            const SizedBox(height: 8),
            Text(
              'Glosses come from MzansiLM 125M, a decoder-only language model pretrained by the UCT NLP group on MzansiText. It covers South Africa’s eleven official written languages. It is a base model: it continues text. It was not instruction-tuned for translation. The backend feeds it a few-shot continuation and shows what comes next. Expect a rough gloss until it is fine-tuned. The plan for that lives in docs/MODEL.md in the repo.',
              style: outfit(
                15,
                FontWeight.w400,
                BrainsColors.cream,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            _Link(
              label: 'Model card · uctnlp/mzansilm-125m',
              onPressed: () =>
                  _open(context, 'https://huggingface.co/uctnlp/mzansilm-125m'),
            ),
            _Link(
              label: 'LREC 2026 paper',
              onPressed: () =>
                  _open(context, 'https://aclanthology.org/2026.lrec-1.109/'),
            ),
            _Link(
              label: 'MzansiText corpus',
              onPressed: () => _open(
                context,
                'https://huggingface.co/datasets/uctnlp/mzansi-text',
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Licence',
              style: syne(20, FontWeight.w700, BrainsColors.gold),
            ),
            const SizedBox(height: 8),
            Text(
              'MzansiLM is Apache 2.0. Brains’s own code is Apache 2.0. If you cite the model, use Lombard et al., 2026, MzansiText and MzansiLM, LREC.',
              style: outfit(
                15,
                FontWeight.w400,
                BrainsColors.cream,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Languages',
              style: syne(20, FontWeight.w700, BrainsColors.gold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final language in kLanguages)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: BrainsColors.surface2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: BrainsColors.line),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        '${language.name} · ${language.code}',
                        style: outfit(13, FontWeight.w500, BrainsColors.cream),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
          foregroundColor: BrainsColors.gold,
        ),
        child: Text(
          label,
          style: outfit(15, FontWeight.w600, BrainsColors.gold),
        ),
      ),
    );
  }
}
