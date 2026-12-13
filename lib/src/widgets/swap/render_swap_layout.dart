part of 'swap.dart';

/// Keeps each exit at its natural size without contributing to layout.
class _RenderSwapLayout extends RenderStack {
  new() : super(alignment: Alignment.center, clipBehavior: Clip.none);

  @override
  double computeMinIntrinsicWidth(double height) => lastChild!.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) => lastChild!.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) => lastChild!.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => lastChild!.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) => lastChild!.getDryLayout(constraints);

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) =>
      lastChild!.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => lastChild!.getDistanceToActualBaseline(baseline);

  @override
  void performLayout() {
    final target = lastChild!..layout(constraints, parentUsesSize: true);
    size = target.size;
    (target.parentData! as StackParentData).offset = Offset.zero;
    for (var child = firstChild; child != target; child = childAfter(child)) {
      child!.layout(constraints, parentUsesSize: true);
      (child.parentData! as StackParentData).offset = Alignment.center.alongOffset(size - child.size as Offset);
    }
  }
}
