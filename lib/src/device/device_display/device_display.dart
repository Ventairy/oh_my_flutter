import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../async/async_join/async_join.dart';
import '../../extensions/double_extension.dart';
import 'device_display_platform.dart';
import 'device_display_platform_corner_radii.dart';

part 'device_display_metrics_epoch.dart';
part 'device_display_types.dart';

/// Provides information about and interaction with the device display.
///
/// Use this utility directly when only display information is needed, or
/// access it through `Device().display` alongside other device utilities.
///
/// See the [device display guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/device_display.md)
/// for current display capabilities and their constraints.
interface class DeviceDisplay {
  /// Creates a utility for working with device-display capabilities.
  const new();

  static const _maximumRequestCacheEntries = 8;
  static final AsyncJoinFamily<_CornerRadiiRequest, BorderRadius?> _cornerRadiiJoins = AsyncJoin.family();
  static final _cachedRadii = <_CornerRadiiRequest, BorderRadius>{};

  /// Returns the current display corner radii in logical pixels.
  ///
  /// Flutter-provided values take priority, including [BorderRadius.zero].
  /// When Flutter has no value, supported mobile platforms are queried for
  /// trustworthy display information. This method returns null when no such
  /// information is available.
  Future<BorderRadius?> cornerRadii(BuildContext context) {
    final view = View.maybeOf(context);
    final exact = MediaQuery.maybeDisplayCornerRadiiOf(context) ?? _exactCornerRadiiFromView(view);
    if (exact != null) return Future<BorderRadius?>.syncValue(exact);

    final platform = defaultTargetPlatform;
    if (view == null || !_supportsPlatformCornerRadii(platform)) return Future.value();

    final displaySize = view.display.size;
    final viewSize = view.physicalSize;
    final pixelRatio = view.devicePixelRatio;
    if (!pixelRatio.isPositiveFinite ||
        !displaySize.width.isPositiveFinite ||
        !displaySize.height.isPositiveFinite ||
        !viewSize.width.isPositiveFinite ||
        !viewSize.height.isPositiveFinite) {
      return Future.value();
    }

    final host = DeviceDisplayPlatform.instance;
    final request = (
      implementation: ObjectKey(host),
      platform: platform,
      displayId: view.display.id,
      viewId: view.viewId,
      metricsEpoch: _DeviceDisplayMetricsEpoch.current,
      displaySize: displaySize,
      viewSize: viewSize,
      pixelRatio: pixelRatio,
      hasSinglePlatformView: view.platformDispatcher.views.length == 1,
    );
    final cached = _cachedRadii[request];
    if (cached != null) return Future<BorderRadius?>.syncValue(cached);
    return _cornerRadiiJoins[request](() => _loadCornerRadii(host, request));
  }

  static BorderRadius? _exactCornerRadiiFromView(ui.FlutterView? view) {
    if (view == null) return null;

    final radii = view.displayCornerRadii;
    final devicePixelRatio = view.devicePixelRatio;
    if (radii == null || !devicePixelRatio.isPositiveFinite) return null;

    return BorderRadius.only(
      topLeft: Radius.circular(radii.topLeft / devicePixelRatio),
      topRight: Radius.circular(radii.topRight / devicePixelRatio),
      bottomRight: Radius.circular(radii.bottomRight / devicePixelRatio),
      bottomLeft: Radius.circular(radii.bottomLeft / devicePixelRatio),
    );
  }

  static bool _supportsPlatformCornerRadii(TargetPlatform platform) =>
      !kIsWeb && (platform == TargetPlatform.android || platform == TargetPlatform.iOS);

  static Future<BorderRadius?> _loadCornerRadii(DeviceDisplayPlatform host, _CornerRadiiRequest request) async {
    final DeviceDisplayPlatformCornerRadii? physical;
    try {
      physical = await host.getCornerRadii(
        displayWidth: request.displaySize.width,
        displayHeight: request.displaySize.height,
        viewWidth: request.viewSize.width,
        viewHeight: request.viewSize.height,
        hasSinglePlatformView: request.hasSinglePlatformView,
      );
    } on Object {
      return null;
    }
    if (physical == null || !_isValidPlatformRadii(physical, request.displaySize)) return null;

    final logical = BorderRadius.only(
      topLeft: Radius.circular(physical.topLeft / request.pixelRatio),
      topRight: Radius.circular(physical.topRight / request.pixelRatio),
      bottomRight: Radius.circular(physical.bottomRight / request.pixelRatio),
      bottomLeft: Radius.circular(physical.bottomLeft / request.pixelRatio),
    );
    if (_cachedRadii.length >= _maximumRequestCacheEntries) {
      _cachedRadii.remove(_cachedRadii.keys.first);
    }
    _cachedRadii[request] = logical;
    return logical;
  }

  static bool _isValidPlatformRadii(
    DeviceDisplayPlatformCornerRadii radii,
    Size displayPhysicalSize,
  ) {
    final physicalLimit = displayPhysicalSize.shortestSide / 2;
    final values = [
      radii.topLeft,
      radii.topRight,
      radii.bottomRight,
      radii.bottomLeft,
    ];
    return values.every(
      (value) => value.isFinite && value >= 0 && value <= physicalLimit,
    );
  }
}
