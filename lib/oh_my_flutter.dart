/// Focused, strongly typed utilities for Flutter applications.
///
/// Import this library to use every public utility:
///
/// ```dart
/// import 'package:oh_my_flutter/oh_my_flutter.dart';
/// ```
library;

export 'package:image_picker/image_picker.dart' show XFile;

export 'src/app_tracking_transparency/app_tracking_transparency.dart' show AppTrackingTransparency;
export 'src/app_tracking_transparency/app_tracking_transparency_status.dart' show AppTrackingTransparencyStatus;
export 'src/async/async_debouncer/async_debouncer.dart' show AsyncDebouncer;
export 'src/async/async_join/async_join.dart' show AsyncJoin, AsyncJoinFamily;
export 'src/async/async_queue/async_queue.dart' show AsyncQueue, AsyncQueueFamily;
export 'src/async/async_retry/async_retry.dart' show AsyncRetry, AsyncRetryFamily;
export 'src/country/country.dart' show Country;
export 'src/device/device.dart' show Device;
export 'src/device/device_accelerometer/device_accelerometer.dart' show DeviceAccelerometer;
export 'src/device/device_accelerometer/device_accelerometer_sample.dart' show DeviceAccelerometerSample;
export 'src/device/device_camera/device_camera.dart' show DeviceCamera;
export 'src/device/device_camera/device_camera_facing.dart' show DeviceCameraFacing;
export 'src/device/device_camera/device_camera_permission_status.dart' show DeviceCameraPermissionStatus;
export 'src/device/device_display/device_display.dart' show DeviceDisplay;
export 'src/device/device_locale/device_locale.dart' show DeviceLocale;
export 'src/device/device_location/device_location.dart' show DeviceLocation;
export 'src/device/device_location/device_location_address.dart' show DeviceLocationAddress;
export 'src/device/device_location/device_location_coordinates.dart' show DeviceLocationCoordinates;
export 'src/device/device_location/device_location_permission_status.dart' show DeviceLocationPermissionStatus;
export 'src/device/device_sim/device_sim.dart' show DeviceSim;
export 'src/device/device_specs/device_specs.dart' show DeviceSpecs;
export 'src/dio_interceptors/offline_error_dio_interceptor.dart' show OfflineErrorDioInterceptor;
export 'src/email.dart' show Email;
export 'src/exceptions/debouncer_canceled_exception.dart' show DebouncerCanceledException;
export 'src/exceptions/device_accelerometer_exception.dart' show DeviceAccelerometerException;
export 'src/exceptions/device_accelerometer_exception_reason.dart' show DeviceAccelerometerExceptionReason;
export 'src/exceptions/device_camera_exception.dart' show DeviceCameraException;
export 'src/exceptions/device_camera_exception_reason.dart' show DeviceCameraExceptionReason;
export 'src/exceptions/device_location_exception.dart' show DeviceLocationException;
export 'src/exceptions/device_location_exception_reason.dart' show DeviceLocationExceptionReason;
export 'src/exceptions/offline_connection_dio_exception.dart' show OfflineConnectionDioException;
export 'src/exceptions/retry_canceled_exception.dart' show RetryCanceledException;
export 'src/extensions/color_extension.dart' show ColorExtension;
export 'src/extensions/date_time_extension/date_time_extension.dart' show DateTimeExtension, TimeAgoFallback;
export 'src/extensions/dio_exception_extension/dio_exception_extension.dart' show DioExceptionExtension;
export 'src/extensions/double_extension.dart' show DoubleExtension;
export 'src/extensions/duration_extension.dart' show DurationExtension;
export 'src/extensions/object_extension.dart' show ObjectExtension;
export 'src/extensions/oklch_extension.dart' show OklchExtension;
export 'src/extensions/string_extension.dart' show StringExtension;
export 'src/extensions/velocity_extension.dart' show VelocityExtension;
export 'src/image_prefetcher/image_prefetcher.dart'
    show ImagePrefetcher, ImagePrefetcherRequest, ImagePrefetcherRequests;
export 'src/instagram.dart' show Instagram;
export 'src/is_test_flight.dart' show isTestFlight;
export 'src/oklch/oklch.dart' show Oklch;
export 'src/phone_number.dart' show PhoneNumber;
export 'src/task/task.dart'
    show
        DebouncedTask,
        InvalidatableTask,
        InvalidationToken,
        RetryableTask,
        TaskCall0,
        TaskCall1,
        TaskCall10,
        TaskCall2,
        TaskCall3,
        TaskCall4,
        TaskCall5,
        TaskCall6,
        TaskCall7,
        TaskCall8,
        TaskCall9;
export 'src/telegram.dart' show Telegram;
export 'src/text_input_formatters/handle_text_input_formatter.dart' show HandleTextInputFormatter;
export 'src/text_input_formatters/phone_number_text_input_formatter/phone_number_text_input_formatter.dart'
    show PhoneNumberTextInputFormatter, PhoneNumberTextInputFormatterResult;
export 'src/whatsapp.dart' show Whatsapp;
export 'src/widgets/animation_status_builder/animation_status_builder.dart' show AnimationStatusBuilder;
export 'src/widgets/async_lead_builder/async_lead_builder.dart' show AsyncLeadBuilder;
export 'src/widgets/contour/contour.dart' show Contour, ContourController;
export 'src/widgets/controlled_visibility/controlled_visibility.dart' show ControlledVisibility, VisibilityController;
export 'src/widgets/countdown_builder/countdown_builder.dart' show CountdownBuilder;
export 'src/widgets/group/group.dart' show Group, GroupLink, GroupSnapshot;
export 'src/widgets/interactive_swipe_dismiss/interactive_swipe_dismiss.dart'
    show
        InteractiveSwipeDismiss,
        InteractiveSwipeDismissDirection,
        InteractiveSwipeDismissDragConfig,
        InteractiveSwipeDismissHandle;
export 'src/widgets/marquee/marquee.dart' show Marquee;
export 'src/widgets/marquee/marquee_direction.dart' show MarqueeDirection;
export 'src/widgets/maybe_safe_area/maybe_safe_area.dart'
    show
        MaybeSafeArea,
        MaybeSafeAreaBehavior,
        MaybeSafeAreaHandle,
        MaybeSafeAreaTransform,
        SafeAreaObserver,
        SafeAreaObserverHandle;
export 'src/widgets/morph/morph.dart'
    show
        Morph,
        MorphContext,
        MorphDescendant,
        MorphDescendantFlightBehavior,
        MorphEndpoint,
        MorphEndpointContext,
        MorphFlight,
        MorphFlightConfig,
        MorphFlightDelegate,
        MorphFlightProgress,
        MorphNavigatorObserver,
        MorphNode,
        MorphScope,
        MorphTarget;
export 'src/widgets/morph/morph_flight_kind.dart' show MorphFlightKind;
export 'src/widgets/morph/morph_match_operation.dart' show MorphMatchOperation;
export 'src/widgets/morph/morph_tag_status.dart' show MorphTagStatus;
export 'src/widgets/motion/motion.dart'
    show
        ContinuousMotionActivation,
        ContinuousMotionController,
        ContinuousMotionEffect,
        ContinuousMotionEffectDelegate,
        ContinuousMotionProgress,
        EffectBounds,
        EffectTransform,
        Motion,
        MotionController,
        MotionEffect,
        MotionEffectDelegate,
        MotionPlayback,
        MotionRenderPresentation,
        MotionStartup,
        TextMotion;
export 'src/widgets/native_selectable_text/native_selectable_text.dart' show NativeSelectableText;
export 'src/widgets/pause_animations/pause_animations.dart' show PauseAnimations;
export 'src/widgets/periodic_builder/periodic_builder.dart' show PeriodicBuilder;
export 'src/widgets/progressive_image/progressive_image.dart' show ProgressiveImage;
export 'src/widgets/route_settled/route_settled.dart' show RouteListener, RouteSettled;
export 'src/widgets/sequence/sequence.dart' show Sequence, SequenceController, SequenceTransitionBuilder;
export 'src/widgets/skeleton/skeleton.dart'
    show
        Skeleton,
        SkeletonAnimatedEffectBase,
        SkeletonDescendant,
        SkeletonDescendantBehavior,
        SkeletonEffect,
        SkeletonFadeEffect,
        SkeletonShimmerEffect,
        SkeletonStaticEffectBase,
        SkeletonStyle,
        SkeletonTransition;
export 'src/widgets/snap_list/snap_list.dart'
    show SnapList, SnapListController, SnapListTransientItem, SnapListTransitionBuilder, SnapListTransitionDetails;
export 'src/widgets/snap_list/snap_list_alignment.dart' show SnapListAlignment;
export 'src/widgets/snap_list/snap_list_index_change_source.dart' show SnapListIndexChangeSource;
export 'src/widgets/swap/swap.dart' show BlurSwapEffect, CrossfadeSwapEffect, ScaleBlurSwapEffect, Swap, SwapEffect;
export 'src/widgets/visibility_listener/visibility_listener.dart' show VisibilityListener;
