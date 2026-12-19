part of '../motion.dart';

typedef _MotionApplication = ({
  Animation<double> animation,
  MotionEffect effect,
});

typedef _TextMotionApplication = ({
  Animation<double> animation,
  MotionEffect effect,
  Duration stagger,
  Duration timelineDuration,
});

typedef _TextMotionSprite = ({
  double anchorX,
  double anchorY,
  double bottom,
  double left,
  double right,
  double top,
});

/// Only changes to these text properties or the graphemes require a new layout.
typedef _TextMotionLayout = ({
  TextStyle style,
  StrutStyle? strutStyle,
  TextAlign textAlign,
  TextDirection textDirection,
  Locale? locale,
  bool softWrap,
  TextOverflow overflow,
  TextScaler textScaler,
  int? maxLines,
  TextWidthBasis textWidthBasis,
  ui.TextHeightBehavior? textHeightBehavior,
  ui.Hyphens hyphens,
  TextBaseline baseline,
  double devicePixelRatio,
});

typedef _ContinuousApplication = ({_ContinuousMotionTimeline timeline, ContinuousMotionEffect effect});
