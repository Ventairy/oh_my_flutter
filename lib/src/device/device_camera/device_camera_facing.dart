/// Selects which camera to open for a picture.
enum DeviceCameraFacing {
  /// The camera facing the person looking at the screen.
  front,

  /// The camera facing away from the screen.
  back,
  ;

  /// Whether the camera faces the person looking at the screen.
  bool get isFront => this == front;
}
