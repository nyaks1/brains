import 'package:material_ui/material_ui.dart';

import 'package:brains/data/languages.dart';
import 'package:brains/data/sample.dart';
import 'package:brains/models/translation.dart';
import 'package:brains/screens/about_screen.dart';
import 'package:brains/screens/result_screen.dart';
import 'package:brains/services/translation_api.dart';
import 'package:brains/theme/brains_theme.dart';
import 'package:brains/widgets/frame.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api});

  final TranslationApi api;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _lyrics = TextEditingController();
  String _source = 'zul';
  String _target = 'eng';
  HealthStatus? _health;
  bool _healthError = false;
  bool _busy = false;
  bool _sampleLoaded = false;
  String? _error;
  bool _errorCanDemo = false;

  @override
  void initState() {
    super.initState();
    _lyrics.addListener(_onLyrics);
    _loadHealth();
  }

  @override
  void dispose() {
    _lyrics.removeListener(_onLyrics);
    _lyrics.dispose();
    super.dispose();
  }

  void _onLyrics() {
    if (!mounted) return;
    setState(() => _sampleLoaded = _lyrics.text == sampleLyrics);
  }

  Future<void> _loadHealth() async {
    try {
      final health = await widget.api.health();
      if (!mounted) return;
      setState(() {
        _health = health;
        _healthError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _healthError = true);
    }
  }

  void _useSample() {
    _lyrics.text = sampleLyrics;
    setState(() {
      _source = sampleSource;
      _target = sampleTarget;
      _sampleLoaded = _lyrics.text == sampleLyrics;
      _error = null;
    });
  }

  Future<void> _translate({String? forceMode}) async {
    final text = _lyrics.text.trim();
    if (_busy) return;
    if (text.isEmpty) {
      setState(() {
        _error = 'Paste a few lines first.';
        _errorCanDemo = false;
      });
      return;
    }
    if (_source == _target) {
      setState(() {
        _error = 'Pick two different languages.';
        _errorCanDemo = false;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _errorCanDemo = false;
    });
    try {
      final result = await widget.api.translate(
        lyrics: text,
        sourceLang: _source,
        targetLang: _target,
        forceMode: forceMode,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ResultScreen(result: result)),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _errorCanDemo = !error.unreachable && forceMode != 'stub';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sameLanguage = _source == _target;
    final canSubmit = !_busy && !sameLanguage && _lyrics.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: BrainsColors.bg,
      body: BrainsFrame(
        child: ListView(
          key: const Key('home-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          children: [
            Row(
              children: [
                const QuietBars(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Brains',
                    style: syne(
                      34,
                      FontWeight.w800,
                      BrainsColors.cream,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AboutScreen(),
                      ),
                    );
                  },
                  child: Text(
                    'About',
                    style: outfit(15, FontWeight.w600, BrainsColors.gold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'What are they actually saying?',
              style: syne(
                28,
                FontWeight.w700,
                BrainsColors.cream,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Paste Amapiano or any South African lyrics. Pick the languages. Read a gloss beside the original.',
              style: outfit(
                16,
                FontWeight.w400,
                BrainsColors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            _StatusPill(
              label: _pillLabel(),
              color: _pillColor(),
              model: _health?.model,
            ),
            const SizedBox(height: 18),
            Sheet(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LYRICS',
                    style: outfit(
                      12,
                      FontWeight.w600,
                      BrainsColors.gold,
                      letterSpacing: 1.4,
                    ),
                  ),
                  TextField(
                    key: const Key('lyrics-field'),
                    controller: _lyrics,
                    minLines: 8,
                    maxLines: 14,
                    maxLength: 4000,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.none,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: outfit(
                      17,
                      FontWeight.w400,
                      BrainsColors.cream,
                      height: 1.45,
                    ),
                    cursorColor: BrainsColors.gold,
                    decoration: InputDecoration(
                      hintText: 'Paste a verse…',
                      hintStyle: outfit(
                        17,
                        FontWeight.w400,
                        BrainsColors.muted,
                      ),
                      border: InputBorder.none,
                      counterStyle: outfit(
                        12,
                        FontWeight.w400,
                        BrainsColors.muted,
                      ),
                    ),
                    buildCounter:
                        (
                          context, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) {
                          if (currentLength < 3500) return null;
                          return Text(
                            '$currentLength / $maxLength',
                            style: outfit(
                              12,
                              FontWeight.w400,
                              BrainsColors.muted,
                            ),
                          );
                        },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 560;
                final source = _LanguagePicker(
                  label: 'From',
                  value: _source,
                  onChanged: (value) => setState(() => _source = value),
                );
                final target = _LanguagePicker(
                  label: 'Into',
                  value: _target,
                  onChanged: (value) => setState(() => _target = value),
                );
                final swap = IconButton(
                  tooltip: 'Swap languages',
                  onPressed: () {
                    setState(() {
                      final next = _source;
                      _source = _target;
                      _target = next;
                    });
                  },
                  icon: const Icon(Icons.swap_horiz),
                );
                if (stacked) {
                  return Column(children: [source, swap, target]);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: source),
                    swap,
                    Expanded(child: target),
                  ],
                );
              },
            ),
            if (sameLanguage) ...[
              const SizedBox(height: 8),
              Text(
                'Pick two different languages.',
                style: outfit(14, FontWeight.w500, BrainsColors.coral),
              ),
            ],
            if (_sampleLoaded) ...[
              const SizedBox(height: 8),
              Text(
                key: const Key('sample-note'),
                sampleNote,
                style: outfit(
                  13,
                  FontWeight.w400,
                  BrainsColors.muted,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('translate-button'),
              onPressed: canSubmit ? () => _translate() : null,
              style: FilledButton.styleFrom(
                backgroundColor: BrainsColors.gold,
                disabledBackgroundColor: BrainsColors.surface2,
                foregroundColor: BrainsColors.ink,
                disabledForegroundColor: BrainsColors.muted,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: syne(18, FontWeight.w700, BrainsColors.ink),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: BrainsColors.ink,
                      ),
                    )
                  : const Text('Translate'),
            ),
            const SizedBox(height: 4),
            TextButton(
              key: const Key('sample-button'),
              onPressed: _busy ? null : _useSample,
              child: Text(
                'Try sample lyrics',
                style: outfit(15, FontWeight.w600, BrainsColors.gold),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF2A1C18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: BrainsColors.coral.withValues(alpha: 0.5),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _error!,
                        style: outfit(
                          14,
                          FontWeight.w500,
                          BrainsColors.coral,
                          height: 1.4,
                        ),
                      ),
                      if (_errorCanDemo)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _translate(forceMode: 'stub'),
                          child: Text(
                            'Show a demo gloss instead',
                            style: outfit(
                              14,
                              FontWeight.w600,
                              BrainsColors.gold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'MzansiLM continues text. It was not trained as a translator, so a gloss is a rough guide. With no Hugging Face token, Brains shows a demo gloss instead of calling the model.',
              style: outfit(
                13,
                FontWeight.w400,
                BrainsColors.muted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _pillLabel() {
    if (_healthError) return modeLabel('offline');
    final health = _health;
    if (health == null) return 'Checking the engine…';
    return modeLabel(health.mode);
  }

  Color _pillColor() {
    if (_healthError) return BrainsColors.coral;
    final health = _health;
    if (health == null) return BrainsColors.muted;
    if (health.mode == 'stub') return BrainsColors.gold;
    return BrainsColors.moss;
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.model,
  });

  final String label;
  final Color color;
  final String? model;

  @override
  Widget build(BuildContext context) {
    final detail = model == null || model!.isEmpty ? label : '$label · $model';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrainsColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BrainsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                detail,
                style: outfit(
                  13,
                  FontWeight.w500,
                  BrainsColors.cream,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: outfit(
            12,
            FontWeight.w600,
            BrainsColors.gold,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        DecoratedBox(
          decoration: BoxDecoration(
            color: BrainsColors.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: BrainsColors.line),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                dropdownColor: BrainsColors.surface2,
                borderRadius: BorderRadius.circular(12),
                style: outfit(16, FontWeight.w500, BrainsColors.cream),
                items: [
                  for (final language in kLanguages)
                    DropdownMenuItem(
                      value: language.code,
                      child: Text(language.name),
                    ),
                ],
                onChanged: (next) {
                  if (next != null) onChanged(next);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
