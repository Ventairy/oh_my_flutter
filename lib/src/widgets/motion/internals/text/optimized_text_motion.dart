part of '../../motion.dart';

/// Hosts the batched render path used by every motion effect.
class _OptimizedTextMotion extends LeafRenderObjectWidget {
  const new({
    required this.graphemes,
    required this.layout,
    required this.applications,
    required this.previewScale,
    required this.attributedLabel,
    required this.semanticsIdentifier,
    super.key,
  });

  final List<String> graphemes;
  final _TextMotionLayout layout;
  final List<_TextMotionApplication> applications;
  final double? previewScale;
  final AttributedString attributedLabel;
  final String? semanticsIdentifier;

  @override
  _RenderOptimizedTextMotion createRenderObject(BuildContext context) => _RenderOptimizedTextMotion(this);

  @override
  void updateRenderObject(BuildContext context, _RenderOptimizedTextMotion renderObject) {
    renderObject.updateConfiguration(this);
  }
}
