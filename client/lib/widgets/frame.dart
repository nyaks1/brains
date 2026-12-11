import 'package:material_ui/material_ui.dart';

import 'package:brains/theme/brains_theme.dart';

class BrainsFrame extends StatelessWidget {
  const BrainsFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [BrainsColors.bgTop, BrainsColors.bg, Color(0xFF0C0B0A)],
          stops: [0, 0.32, 1],
        ),
      ),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: child,
          ),
        ),
      ),
    );
  }
}

class QuietBars extends StatelessWidget {
  const QuietBars({super.key});

  @override
  Widget build(BuildContext context) {
    const heights = [10.0, 18.0, 13.0, 22.0, 12.0];
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < heights.length; i++) ...[
            Container(
              width: 4,
              height: heights[i],
              decoration: BoxDecoration(
                color: BrainsColors.gold.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            if (i != heights.length - 1) const SizedBox(width: 3),
          ],
        ],
      ),
    );
  }
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrainsColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BrainsColors.line),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: child,
      ),
    );
  }
}
