part of 'visibility_listener.dart';

// All members share the same coordinate system, ancestor clips and transforms.
// Keep edges and previous visibility contiguous so checking a moving viewport
// does not require chasing a pointer to every render object.
class _VisibilityGroup {
  new(this.anchor, this.boundary) {
    if (boundary == null) return;
    // A pinned header changes the viewport's clip for its sliver without
    // changing the shared layer clip. Remember which slivers to check.
    for (var node = anchor.parent; node != null; node = node.parent) {
      if (node is RenderSliver && node.parent is RenderAbstractViewport) {
        (_slivers ??= []).add(node);
      }
    }
  }

  final RenderObject anchor;
  final OffsetLayer? boundary;

  static const _stride = 5; // left, top, right, bottom, visible
  final _children = <_RenderVisibilityListener>[];
  Float64List _bounds = Float64List(_stride);
  List<RenderSliver>? _slivers;
  Rect? _lastClip;
  int? _orderedAxis;
  double _crossStart = 0;
  double _crossEnd = 0;
  int _first = 0;
  int _pastLast = 0;

  bool get isEmpty => _children.isEmpty;

  bool get hasSliverOverlap {
    final slivers = _slivers;
    if (slivers == null) return false;
    for (final sliver in slivers) {
      if (sliver.constraints.overlap != 0) return true;
    }
    return false;
  }

  int add(_RenderVisibilityListener child) {
    final index = _children.length;
    _children.add(child);
    if (index * _stride == _bounds.length) {
      _bounds = Float64List(_bounds.length * 2)..setAll(0, _bounds);
    }
    _bounds[index * _stride + 4] = child._visible ? 1 : 0;
    _lastClip = null;
    return index;
  }

  void remove(int index) {
    _lastClip = null;
    final last = _children.removeLast();
    if (index == _children.length) return;
    _children[index] = last;
    last._index = index;
    _bounds.setRange(index * _stride, index * _stride + _stride, _bounds, _children.length * _stride);
  }

  void record(int index, double x, double y, Size size) {
    final i = index * _stride;
    final right = x + size.width;
    final bottom = y + size.height;
    if (_bounds[i] == x && _bounds[i + 1] == y && _bounds[i + 2] == right && _bounds[i + 3] == bottom) return;
    _bounds[i] = x;
    _bounds[i + 1] = y;
    _bounds[i + 2] = right;
    _bounds[i + 3] = bottom;
    _lastClip = null;
  }

  void update(Rect? clip, {Offset offset = Offset.zero}) {
    if (clip == null) {
      _lastClip = null;
      for (var i = 0; i < _children.length; i++) {
        _setVisible(i, _children[i]._inView());
      }
      return;
    }
    final data = _bounds;
    final left = clip.left - offset.dx;
    final top = clip.top - offset.dy;
    final right = clip.right - offset.dx;
    final bottom = clip.bottom - offset.dy;
    final open = left < right && top < bottom;
    if (_children.length == 1) {
      _setVisible(
        0,
        open &&
            data[1] < bottom &&
            data[3] > top &&
            data[0] < right &&
            data[2] > left &&
            data[0] < data[2] &&
            data[1] < data[3],
      );
      return;
    }
    final previous = _lastClip;
    if (previous != null &&
        previous.left == left &&
        previous.top == top &&
        previous.right == right &&
        previous.bottom == bottom) {
      return;
    }
    _lastClip = Rect.fromLTRB(left, top, right, bottom);
    if (previous == null) _findOrderedAxis();
    final axis = _orderedAxis;
    if (axis != null &&
        open &&
        (axis == 1 ? left <= _crossStart && right >= _crossEnd : top <= _crossStart && bottom >= _crossEnd)) {
      final first = _edge(axis + 2, axis == 1 ? top : left, trailing: true);
      final pastLast = _edge(axis, axis == 1 ? bottom : right, trailing: false);
      if (previous != null && _first >= 0) {
        // Only the symmetric difference between the old and new ranges changed.
        _setRange(_first, first < _pastLast ? first : _pastLast, false);
        _setRange(pastLast > _first ? pastLast : _first, _pastLast, false);
        _setRange(first, _first < pastLast ? _first : pastLast, true);
        _setRange(_pastLast > first ? _pastLast : first, pastLast, true);
      } else {
        _setRange(0, first, false);
        _setRange(first, pastLast, true);
        _setRange(pastLast, _children.length, false);
      }
      _first = first;
      _pastLast = pastLast;
      return;
    }
    _first = -1;
    for (var i = 0; i < _children.length; i++) {
      final j = i * _stride;
      final visible =
          open &&
          data[j + 1] < bottom &&
          data[j + 3] > top &&
          data[j] < right &&
          data[j + 2] > left &&
          data[j] < data[j + 2] &&
          data[j + 1] < data[j + 3];
      _setVisible(i, visible);
    }
  }

  // Ordered rows and columns need only two binary searches while scrolling.
  // For small or irregular groups the direct scan wins.
  void _findOrderedAxis() {
    _orderedAxis = null;
    if (_children.length < 64) return;
    final data = _bounds;
    final end = _children.length * _stride;
    for (var axis = 1; axis >= 0; axis--) {
      final cross = 1 - axis;
      var start = double.infinity;
      var finish = double.negativeInfinity;
      var ordered = true;
      for (var j = 0; j < end; j += _stride) {
        if (data[j] >= data[j + 2] || data[j + 1] >= data[j + 3]) return;
        if (j > 0 && (data[j + axis] < data[j + axis - _stride] || data[j + axis + 2] < data[j + axis + 2 - _stride])) {
          ordered = false;
          break;
        }
        if (data[j + cross] < start) start = data[j + cross];
        if (data[j + cross + 2] > finish) finish = data[j + cross + 2];
      }
      if (!ordered || data[axis] == data[end - _stride + axis]) continue;
      _orderedAxis = axis;
      _crossStart = start;
      _crossEnd = finish;
      return;
    }
  }

  int _edge(int component, double position, {required bool trailing}) {
    var low = 0;
    var high = _children.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      final value = _bounds[mid * _stride + component];
      if (trailing ? value <= position : value < position) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  void _setRange(int start, int end, bool visible) {
    for (var i = start; i < end; i++) {
      _setVisible(i, visible);
    }
  }

  void _setVisible(int index, bool visible) {
    final slot = index * _stride + 4;
    if (visible == (_bounds[slot] == 1)) return;
    _bounds[slot] = visible ? 1 : 0;
    _children[index]._notify(visible);
  }
}
