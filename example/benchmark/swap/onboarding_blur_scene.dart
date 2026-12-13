import 'package:flutter/widgets.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';

/// Replays an onboarding-sized location row flight using synthetic content.
class OnboardingBlurScene extends StatefulWidget {
  const new({
    required this.count,
    required this.blur,
    required this.composited,
    required this.motion,
    required this.start,
    this.moveTogether = false,
    this.grouped = false,
    this.exact = false,
    super.key,
  });

  final int count;
  final double blur;
  final bool composited;
  final bool motion;
  final Listenable start;
  final bool moveTogether;
  final bool grouped;
  final bool exact;

  @override
  State<OnboardingBlurScene> createState() => _OnboardingBlurSceneState();
}

class _OnboardingBlurSceneState extends State<OnboardingBlurScene> with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  late final Animation<double> _curvedProgress = _progress.drive(CurveTween(curve: Curves.fastLinearToSlowEaseIn));

  @override
  void initState() {
    super.initState();
    widget.start.addListener(_startPlayback);
  }

  void _startPlayback() {
    widget.start.removeListener(_startPlayback);
    _progress.repeat(reverse: true);
  }

  @override
  void dispose() {
    widget.start.removeListener(_startPlayback);
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const source = _LocationRow(title: 'Usar localização atual', subtitle: 'Encontre vagas perto de você');
    const destination = _LocationRow(title: 'São Paulo', subtitle: 'São Paulo, SP', selected: true);
    final effect = widget.exact ? _ExactBlurSwapEffect(blur: widget.blur) : BlurSwapEffect(blur: widget.blur);
    if (widget.grouped) {
      // Keep the same row sizes, gaps, and translation as the independent
      // group. One exchange owns both columns.
      return _move(
        Swap.driven(progress: _curvedProgress, effect: effect, outgoing: _rows(source), incoming: _rows(destination)),
      );
    }
    final Widget visual;
    if (widget.motion) {
      visual = Motion.driven(effect: _Blur(widget.blur), progress: _curvedProgress, child: source);
    } else {
      visual = Swap.driven(
        progress: _curvedProgress,
        effect: effect,
        outgoing: widget.composited ? const RepaintBoundary(child: source) : source,
        incoming: widget.composited ? const RepaintBoundary(child: destination) : destination,
      );
    }
    final rows = _rows(visual, moveEach: !widget.moveTogether);
    return widget.moveTogether ? _move(rows) : rows;
  }

  Widget _rows(Widget content, {bool moveEach = false}) {
    final row = SizedBox(width: 296, height: 52, child: content);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.count; i++)
          Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: moveEach ? _move(row) : row),
      ],
    );
  }

  Widget _move(Widget child) => AnimatedBuilder(
    animation: _curvedProgress,
    builder: (context, child) => Transform.translate(offset: Offset(0, 14 - 28 * _curvedProgress.value), child: child),
    child: child,
  );
}

class _LocationRow extends StatelessWidget {
  const new({required this.title, required this.subtitle, this.selected = false});

  final String title;
  final String subtitle;
  final bool selected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFF437148), shape: BoxShape.circle),
        child: SizedBox.square(
          dimension: 42,
          child: Icon(
            selected
                ? const IconData(0xe0c8, fontFamily: 'MaterialIcons')
                : const IconData(0xe1b3, fontFamily: 'MaterialIcons'),
            size: 22,
            color: const Color(0xFFFFFFFF),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, color: Color(0xFF19201A)),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0xFF606761)),
            ),
          ],
        ),
      ),
      if (selected) const Icon(IconData(0xe3c9, fontFamily: 'MaterialIcons'), size: 18, color: Color(0xFF19201A)),
    ],
  );
}

class _Blur extends MotionEffect {
  const new(this.sigma);

  final double sigma;

  @override
  void apply(double progress, EffectTransform transform) => transform.blur(sigma * (1 - progress));
}

// A custom subclass uses the full-resolution path with the same effect.
class _ExactBlurSwapEffect extends BlurSwapEffect {
  const new({required super.blur});
}
