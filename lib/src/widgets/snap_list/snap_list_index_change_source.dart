/// Identifies what caused a SnapList index change when the origin is known.
enum SnapListIndexChangeSource {
  /// The user dragged or flung the list with a pointer.
  swipe,

  /// The user scrolled with a wheel-style input or a recognized trackpad pan.
  pointerScroll,

  /// The user pressed a navigation key handled by the list.
  keyboard,

  /// A consumer moved the list through its controller.
  programmatic,

  /// An update to the list's content changed the selected index.
  contentUpdate,

  /// The list received a scroll request without a reliable origin.
  unknown,
}
