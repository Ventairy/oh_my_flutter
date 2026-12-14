part of 'visibility_listener.dart';

class _RenderVisibilityListener extends RenderProxyBox {
  new({required this.onAppear, required this.onDisappear});

  VoidCallback? onAppear;
  VoidCallback? onDisappear;

  static const _layoutBoxes = <Type>{
    RenderPadding,
    RenderPositionedBox,
    RenderConstrainedBox,
    RenderDecoratedBox,
    RenderIgnorePointer,
    RenderSemanticsAnnotations,
    RenderPointerListener,
    RenderIndexedSemantics,
    RenderExcludeSemantics,
    RenderAbsorbPointer,
    RenderMouseRegion,
    RenderCustomPaint,
  };

  static final _groups = Map<RenderObject, _VisibilityGroup>.identity();
  static final _transform = Matrix4.identity();
  static bool _scheduled = false;

  static void _report(Duration timeStamp) {
    if (_groups.isEmpty) {
      _scheduled = false;
      return;
    }
    // A post-frame callback does not request a frame. Retained layers may
    // move without repainting any of the listeners inside them.
    SchedulerBinding.instance.addPostFrameCallback(_report);

    ContainerLayer? lastParent;
    Rect? lastClip;
    for (final group in _groups.values) {
      final layer = group.boundary;
      if (layer != null) {
        final container = layer.parent;
        if (container == null || !layer.attached) {
          group.update(Rect.zero);
          continue;
        }
        if (group.hasSliverOverlap) {
          group.update(_renderClip(group.anchor));
          continue;
        }
        if (!identical(container, lastParent)) {
          lastParent = container;
          lastClip = _layerClip(container, layer);
        }
        if (lastClip != null) {
          group.update(lastClip, offset: layer.offset);
          continue;
        }
      }
      group.update(_renderClip(group.anchor));
    }
  }

  static OffsetLayer? _boundary(RenderObject anchor) {
    final parent = anchor.parent;
    if (parent is! RenderRepaintBoundary || parent.runtimeType != RenderRepaintBoundary) return null;
    final layer = parent.layer;
    return layer is OffsetLayer && layer.runtimeType == OffsetLayer ? layer : null;
  }

  // Repaint boundaries in lists often share a single clipped parent. Stop at
  // the root layer because the view already reports its size in logical pixels.
  static Rect? _layerClip(ContainerLayer layer, Layer child) {
    final parent = layer.parent;
    if (parent == null) {
      final view = layer.owner;
      return view is RenderView && identical(view.layer, layer) ? Offset.zero & view.size : null;
    }
    final clip = _layerClip(parent, layer);
    if (clip == null) return null;
    if (layer is OffsetLayer && layer.runtimeType == OffsetLayer) {
      return clip.translate(-layer.offset.dx, -layer.offset.dy);
    }
    if (layer is OpacityLayer && layer.runtimeType == OpacityLayer) {
      if (layer.alpha == 0) return Rect.zero;
      return clip.translate(-layer.offset.dx, -layer.offset.dy);
    }
    if (layer is TransformLayer && layer.runtimeType == TransformLayer) {
      _transform.setIdentity();
      layer.applyTransform(child, _transform);
      return _localClip(clip);
    }
    if (layer is ClipRectLayer && layer.runtimeType == ClipRectLayer) {
      return clip.intersect(layer.clipRect!);
    }
    return null;
  }

  // Express the visible area in the group's own coordinates. For a complex
  // transform, project each child outwards instead, preserving clip order.
  static Rect? _renderClip(RenderObject node) {
    final parent = node.parent;
    if (parent == null || !parent.paintsChild(node)) return Rect.zero;
    if (parent is RenderView) return Offset.zero & parent.size;
    if (parent.isRepaintBoundary && !(parent.layer?.attached ?? false)) return Rect.zero;
    final outer = _renderClip(parent);
    if (outer == null || outer.isEmpty) return outer;
    final clip = parent.describeApproximatePaintClip(node);
    final visible = clip == null ? outer : outer.intersect(clip);
    _transform.setIdentity();
    parent.applyPaintTransform(node, _transform);
    return _localClip(visible);
  }

  // Only axis-aligned translation and scaling preserve rectangular clips in
  // both directions. A rotated or perspective path must project outwards.
  static Rect? _localClip(Rect clip) {
    if (clip.isEmpty) return Rect.zero;
    if (_transform.isIdentity()) return clip;
    if (_transform.storage case [
      final sx,
      0,
      0,
      0,
      0,
      final sy,
      0,
      0,
      0,
      0,
      1,
      0,
      final dx,
      final dy,
      0,
      1,
    ]) {
      if (sx == 0 || sy == 0) return Rect.zero;
      if (sx == 1 && sy == 1) return clip.translate(-dx, -dy);
      final x1 = (clip.left - dx) / sx;
      final x2 = (clip.right - dx) / sx;
      final y1 = (clip.top - dy) / sy;
      final y2 = (clip.bottom - dy) / sy;
      return Rect.fromLTRB(sx > 0 ? x1 : x2, sy > 0 ? y1 : y2, sx > 0 ? x2 : x1, sy > 0 ? y2 : y1);
    }
    return null;
  }

  _VisibilityGroup? _group;
  int _index = -1;
  bool _visible = false;
  bool _painted = false;
  bool _reparented = false;
  List<BoxParentData>? _offsets;
  List<RenderObject>? _clippers;

  void _join() {
    // Only cross standard boxes that always paint their children at layout
    // offsets. Subclasses may supply their own paint transforms or hide children.
    RenderObject anchor = this;
    while (anchor.parent != null) {
      final parent = anchor.parent!;
      final type = parent.runtimeType;
      if (type == RenderFlex || type == RenderStack) {
        (_clippers ??= []).add(anchor);
      } else if (!_layoutBoxes.contains(type)) {
        break;
      }
      if (type == RenderPadding || type == RenderPositionedBox || type == RenderFlex || type == RenderStack) {
        (_offsets ??= []).add(anchor.parentData! as BoxParentData);
      }
      anchor = parent;
    }
    _register(anchor);
  }

  void _register(RenderObject anchor) {
    final group = _groups[anchor] ??= _VisibilityGroup(anchor, _boundary(anchor));
    _group = group;
    _index = group.add(this);
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback(_report);
  }

  void _leave() {
    final group = _group;
    if (group == null) return;
    group.remove(_index);
    if (group.isEmpty) _groups.remove(group.anchor);
    _group = null;
    _offsets = null;
    _clippers = null;
  }

  void _record() {
    if (_group == null) _join();
    final clippers = _clippers;
    if (clippers != null) {
      for (final child in clippers) {
        if (child.parent!.describeApproximatePaintClip(child) == null) continue;
        _leave();
        _register(this);
        break;
      }
    }
    var x = 0.0;
    var y = 0.0;
    final offsets = _offsets;
    if (offsets != null) {
      for (final data in offsets) {
        x += data.offset.dx;
        y += data.offset.dy;
      }
    }
    _group!.record(_index, x, y, size);
  }

  void _notify(bool visible) {
    _visible = visible;
    final callback = visible ? onAppear : onDisappear;
    if (callback == null) return;
    try {
      callback();
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'oh_my_flutter',
          context: ErrorDescription('while reporting a visibility change'),
        ),
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_reparented) {
      _leave();
      _reparented = false;
    }
    _painted = true;
    _record();
    super.paint(context, offset);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (_painted) {
      // A reparented retained subtree can skip paint. Its old coordinates and
      // layout parents are invalid, and the new parents may not have sizes yet.
      _reparented = true;
      _register(this);
      markNeedsPaint();
    }
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  bool _inView() {
    var bounds = Offset.zero & size;
    if (bounds.isEmpty) return false;
    RenderObject descendant = this;
    while (descendant.parent != null) {
      final ancestor = descendant.parent!;
      if (!ancestor.paintsChild(descendant)) return false;
      if (ancestor is RenderView) return bounds.overlaps(Offset.zero & ancestor.size);

      _transform.setIdentity();
      ancestor.applyPaintTransform(descendant, _transform);
      if (!_transform.isIdentity()) {
        bounds = MatrixUtils.transformRect(_transform, bounds);
        if (bounds.isEmpty || !bounds.isFinite) return false;
      }
      final clip = ancestor.describeApproximatePaintClip(descendant);
      if (clip != null) {
        bounds = bounds.intersect(clip);
        if (bounds.isEmpty) return false;
      }
      descendant = ancestor;
    }
    return false;
  }
}
