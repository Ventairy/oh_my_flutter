SHELL := /bin/bash

.PHONY: generate-device-locale-pigeon generate-device-specs-pigeon check-device-locale-pigeon check-device-specs-pigeon generate-device-sim-pigeon check-device-sim-pigeon setup gen gen-check generate-pigeons generate-device-location-pigeon generate-device-display-pigeon generate-native-selectable-text-pigeon generate-country-names check-country-names check-pigeons check-device-location-pigeon check-device-display-pigeon check-native-selectable-text-pigeon generate-device-location-bindings check-device-location-bindings check-binding-tools format check-format analyze test test-morph test-skeleton update-goldens test-with-coverage generate-api-docs check-example validate-android-native-code test-device-location-on-android-emulators validate-ios-native-code validate-macos-native-code validate-linux-native-code validate-windows-native-code validate-native-code dry-run-publish analyze-package check clean

setup:
	fvm install
	fvm flutter pub upgrade --no-example
	cd example && fvm flutter pub get --enforce-lockfile

gen: generate-country-names generate-pigeons generate-country-bindings generate-device-location-bindings

gen-check: check-country-names check-pigeons check-country-bindings check-device-location-bindings

generate-pigeons: generate-device-camera-pigeon generate-sms-pigeon generate-app-tracking-transparency-pigeon generate-test-flight-pigeon generate-device-accelerometer-pigeon generate-device-locale-pigeon generate-device-specs-pigeon generate-device-sim-pigeon generate-device-location-pigeon generate-device-display-pigeon generate-native-selectable-text-pigeon

generate-country-names:
	fvm dart run tool/generate_country_names.dart

.PHONY: generate-country-bindings check-country-bindings generate-country-apple-bindings generate-country-android-bindings generate-country-windows-bindings check-country-apple-bindings check-country-android-bindings check-country-windows-bindings

generate-country-bindings: generate-country-apple-bindings generate-country-android-bindings generate-country-windows-bindings

check-country-bindings: check-country-apple-bindings check-country-android-bindings check-country-windows-bindings

generate-country-apple-bindings:
	./tool/generate_country_bindings.sh apple

generate-country-android-bindings:
	./tool/generate_country_bindings.sh android

generate-country-windows-bindings:
	./tool/generate_country_bindings.sh windows

check-country-apple-bindings:
	./tool/generate_country_bindings.sh apple --check

check-country-android-bindings:
	./tool/generate_country_bindings.sh android --check

check-country-windows-bindings:
	./tool/generate_country_bindings.sh windows --check

generate-device-location-bindings:
	./tool/generate_device_location_bindings.sh

check-device-location-bindings:
	./tool/generate_device_location_bindings.sh --check

check-binding-tools:
	cd tool/country_bindings && fvm dart pub get --enforce-lockfile && fvm dart analyze --fatal-infos && fvm dart test
	cd tool/device_location_bindings && fvm dart pub get --enforce-lockfile && fvm dart analyze --fatal-infos && fvm dart test

check-country-names:
	fvm dart run tool/generate_country_names.dart --check

generate-device-location-pigeon:
	./tool/generate_device_location_pigeon.sh

generate-native-selectable-text-pigeon:
	./tool/generate_native_selectable_text_pigeon.sh

check-device-location-pigeon:
	./tool/check_device_location_pigeon.sh

generate-device-display-pigeon:
	./tool/generate_device_display_pigeon.sh

check-device-display-pigeon:
	./tool/check_device_display_pigeon.sh

generate-device-sim-pigeon:
	./tool/generate_device_sim_pigeon.sh

check-device-sim-pigeon:
	./tool/check_device_sim_pigeon.sh

check-pigeons: check-device-camera-pigeon check-sms-pigeon check-app-tracking-transparency-pigeon check-test-flight-pigeon check-device-accelerometer-pigeon check-device-locale-pigeon check-device-specs-pigeon check-device-sim-pigeon check-device-location-pigeon check-device-display-pigeon check-native-selectable-text-pigeon

check-native-selectable-text-pigeon:
	./tool/check_native_selectable_text_pigeon.sh

format:
	fvm dart format hook lib pigeons test tool example/lib example/test example/integration_test example/benchmark example/test_driver

check-format:
	fvm dart format --output none --set-exit-if-changed hook lib pigeons test tool example/lib example/test example/integration_test example/benchmark example/test_driver

analyze:
	fvm flutter analyze --fatal-infos

.PHONY: test-ci
test-ci:
	python3 -m unittest discover -s test/tool/ci -p '*_test.py'

.PHONY: test-shaders
test-shaders:
	python3 -m unittest discover -s test/shaders -p '*_test.py'

test:
	fvm flutter test

ASYNC_SOURCES := lib/oh_my_flutter.dart lib/src/async lib/src/task lib/src/extensions/task_calls.dart
ASYNC_TESTS := test/async test/task test/extensions/task_calls_test.dart \
               test/exceptions/{debouncer,retry}_canceled_exception_test.dart

.PHONY: test-async analyze-async
test-async:
	fvm flutter test --no-pub $(ASYNC_TESTS)

analyze-async:
	fvm dart analyze --fatal-infos $(ASYNC_SOURCES) $(ASYNC_TESTS)

.PHONY: test-async-lead-builder analyze-async-lead-builder
test-async-lead-builder:
	fvm flutter test --no-pub test/widgets/async_lead_builder_test.dart

analyze-async-lead-builder:
	fvm dart analyze --fatal-infos lib/src/widgets/async_lead_builder test/widgets/async_lead_builder_test.dart

.PHONY: test-countdown-builder analyze-countdown-builder
test-countdown-builder:
	fvm flutter test --no-pub test/widgets/countdown_builder_test.dart test/extensions/duration_extension_test.dart

analyze-countdown-builder:
	fvm dart analyze --fatal-infos lib/src/widgets/countdown_builder lib/src/extensions/duration_extension.dart test/widgets/countdown_builder_test.dart test/extensions/duration_extension_test.dart

STRING_VALIDATION_DART_SOURCES := \
	lib/src/extensions/string_extension.dart \
	lib/src/whatsapp.dart \
	test/extensions/string_extension_test.dart \
	test/whatsapp_test.dart

.PHONY: test-string-validation analyze-string-validation format-string-validation

test-string-validation:
	fvm flutter test --no-pub test/extensions/string_extension_test.dart test/whatsapp_test.dart

analyze-string-validation:
	fvm dart analyze --fatal-infos $(STRING_VALIDATION_DART_SOURCES)

format-string-validation:
	fvm dart format $(STRING_VALIDATION_DART_SOURCES)

test-skeleton:
	fvm flutter test test/widgets/skeleton*_test.dart

.PHONY: test-motion
test-motion:
	fvm flutter test test/widgets/motion*_test.dart test/widgets/motion test/widgets/effect*_test.dart test/widgets/text_motion_test.dart test/rendering/resting_paint_transform_test.dart

.PHONY: test-swap
test-swap:
	fvm flutter test test/widgets/swap*_test.dart test/widgets/swap test/widgets/effect*_test.dart

.PHONY: test-contour
test-contour:
	fvm flutter test test/widgets/contour_test.dart test/widgets/contour_golden_test.dart test/widgets/contour

.PHONY: test-contour-native-proofs
test-contour-native-proofs:
	python3 ./tool/run_contour_native_port_proofs.py

.PHONY: test-contour-native-alignment
test-contour-native-alignment:
	python3 -m unittest discover -s test/native/contour_native_port/composite -p '*_test.py'

.PHONY: test-contour-web
test-contour-web:
	./tool/test_contour_web.sh $(TEST_ARGS)

.PHONY: test-snap-list
test-snap-list:
	fvm flutter test test/widgets/snap_list*_test.dart

test-morph:
	fvm flutter test $(or $(TEST_FILES),test/widgets/morph*_test.dart)

update-goldens:
	fvm flutter test --update-goldens $(TEST_FILES)

test-with-coverage:
	fvm flutter test --coverage

generate-api-docs:
	rm -rf doc/api
	fvm dart doc --validate-links

check-example:
	cd example && fvm flutter analyze --fatal-infos
	cd example && fvm flutter test

validate-android-native-code:
	cd example && fvm flutter build apk --release
	cd example/android && ./gradlew :oh_my_flutter:testDebugUnitTest :oh_my_flutter:lintDebug

test-device-location-on-android-emulators:
	./tool/check_device_location_android_integration.sh

validate-ios-native-code:
	./tool/check_device_location_ios_integration.sh
	./tool/check_device_location_ios.sh
	cd example && fvm flutter pub get --enforce-lockfile
	cd example && fvm flutter build ios --simulator --target=lib/main.dart
	$(MAKE) test-ios-plugin

.PHONY: test-ios-plugin
test-sms-ios: IOS_TEST_FILTER := -only-testing:oh_my_flutterTests/IOSSmsHandlerTests
test-sms-ios test-ios-plugin:
	cd example && \
		device_line="$$(xcrun simctl list devices available | grep 'iPhone.*(Booted)' | head -n 1 || true)"; \
		if test -z "$$device_line"; then \
			device_line="$$(xcrun simctl list devices available | grep 'iPhone.*(Shutdown)' | tail -n 1)"; \
		fi; \
		device_id="$$(sed -E 's/.*\(([0-9A-F-]{36})\) \((Booted|Shutdown)\).*/\1/' <<<"$$device_line")"; \
		if ! [[ "$$device_id" =~ ^[0-9A-F-]{36}$$ ]]; then \
			echo 'No available iPhone simulator was found.' >&2; \
			exit 1; \
		fi; \
		flutter_framework_directory="$$PWD/build/ios/Debug-iphonesimulator"; \
		xcodebuild test \
			-quiet \
			-workspace ios/Runner.xcworkspace \
			-scheme oh_my_flutterTests $(IOS_TEST_FILTER) \
			-destination "platform=iOS Simulator,id=$$device_id" \
			CODE_SIGNING_ALLOWED=NO \
			FRAMEWORK_SEARCH_PATHS="$$flutter_framework_directory" \
			LD_RUNPATH_SEARCH_PATHS="$$flutter_framework_directory"

validate-macos-native-code:
	cd example && fvm flutter pub get --enforce-lockfile
	cd example && fvm flutter build macos --debug --target=lib/main.dart
	cd example && \
		flutter_framework_directory="$$PWD/build/macos/Build/Products/Debug"; \
		xcodebuild test \
			-quiet \
			-workspace macos/Runner.xcworkspace \
			-scheme oh_my_flutterTests \
			-destination 'platform=macOS' \
			CODE_SIGNING_ALLOWED=NO \
			FRAMEWORK_SEARCH_PATHS="$$flutter_framework_directory" \
			LD_RUNPATH_SEARCH_PATHS="$$flutter_framework_directory"

validate-linux-native-code:
	cd example && fvm flutter pub get --enforce-lockfile
	cd example && fvm flutter build linux --debug --target=lib/main.dart
	cmake --build example/build/linux/x64/debug --target oh_my_flutter_test
	xvfb-run --auto-servernum ctest --test-dir example/build/linux/x64/debug/plugins/oh_my_flutter --output-on-failure

validate-windows-native-code:
	cd example && fvm flutter pub get --enforce-lockfile
	cd example && fvm flutter build windows --debug --target=lib/main.dart
	cmake --build example/build/windows/x64 --config Debug --target oh_my_flutter_test
	ctest --test-dir example/build/windows/x64/plugins/oh_my_flutter -C Debug --output-on-failure

validate-native-code: validate-android-native-code
	if [ "$$(uname -s)" = "Darwin" ]; then $(MAKE) validate-ios-native-code validate-macos-native-code; fi
	if [ "$$(uname -s)" = "Linux" ]; then $(MAKE) validate-linux-native-code; fi
	if [ "$${OS:-}" = "Windows_NT" ]; then $(MAKE) validate-windows-native-code; fi

dry-run-publish:
	fvm flutter pub publish --dry-run

analyze-package:
	fvm dart pub global activate pana
	fvm dart pub global run pana .

check: check-country-names check-pigeons check-binding-tools check-format analyze test generate-api-docs check-example validate-native-code dry-run-publish

clean:
	fvm flutter clean
	cd example && fvm flutter clean

generate-device-locale-pigeon:
	./tool/generate_device_locale_pigeon.sh

check-device-locale-pigeon:
	./tool/check_device_locale_pigeon.sh
generate-device-specs-pigeon:
	./tool/generate_device_specs_pigeon.sh

check-device-specs-pigeon:
	./tool/check_device_specs_pigeon.sh

.PHONY: test-device-specs analyze-device-specs
test-device-specs:
	fvm flutter test --no-pub test/device/device_test.dart test/device/device_specs
	fvm flutter test --no-pub --platform chrome --no-deprecated-js-interop test/device/device_specs/device_specs_web_test.dart

analyze-device-specs:
	fvm flutter analyze --no-pub --fatal-infos lib/oh_my_flutter.dart lib/src/device/device.dart lib/src/device/device_specs test/device/device_test.dart test/device/device_specs pigeons/device_specs

.PHONY: test-morph-route-geometry analyze-morph

test-morph-route-geometry:
	fvm flutter test test/widgets/morph_route_geometry_test.dart

analyze-morph:
	fvm dart analyze --fatal-infos lib/src/widgets/morph test/widgets/morph*_test.dart test/widgets/morph_route_geometry test/widgets/morph_gesture_start

.PHONY: format-morph

format-morph:
	fvm dart format lib/src/widgets/morph test/widgets/morph_route_geometry* test/widgets/morph_gesture_start*

DEVICE_ACCELEROMETER_DART_SOURCES := lib/src/device/device_accelerometer lib/src/device/device.dart lib/src/exceptions/device_accelerometer* lib/oh_my_flutter.dart pigeons/device_accelerometer test/device/device_accelerometer test/device/device_test.dart test/device/_fake_device_accelerometer.dart test/exceptions/device_accelerometer*_test.dart example/lib/examples/device_accelerometer_example.dart example/lib/main.dart example/test/examples/device_accelerometer_example_test.dart example/test/examples/_fake_device_accelerometer.dart example/test/utility_example_test.dart example/integration_test/device_accelerometer_test.dart example/test_driver/device_accelerometer_test.dart

.PHONY: generate-device-accelerometer-pigeon check-device-accelerometer-pigeon test-device-accelerometer analyze-device-accelerometer format-device-accelerometer

generate-device-accelerometer-pigeon:
	./tool/generate_device_accelerometer_pigeon.sh

check-device-accelerometer-pigeon:
	./tool/check_device_accelerometer_pigeon.sh

test-device-accelerometer:
	fvm flutter test test/device/device_accelerometer test/device/device_test.dart test/exceptions/device_accelerometer*_test.dart

analyze-device-accelerometer:
	fvm dart analyze --fatal-infos lib/src/device lib/src/exceptions/device_accelerometer* lib/oh_my_flutter.dart pigeons/device_accelerometer test/device/device_accelerometer test/device/device_test.dart test/exceptions/device_accelerometer*_test.dart

format-device-accelerometer:
	fvm dart format $(DEVICE_ACCELEROMETER_DART_SOURCES)

.PHONY: test-device-accelerometer-on-android test-device-accelerometer-on-ios test-device-accelerometer-example

test-device-accelerometer-on-android:
	cd example/android && ./gradlew :oh_my_flutter:testDebugUnitTest --tests 'dev.ventairy.oh_my_flutter.DeviceAccelerometerHandlerTest'

test-device-accelerometer-on-ios:
	./tool/test_device_accelerometer_ios.sh

test-device-accelerometer-example:
	cd example && fvm flutter test test/examples/device_accelerometer_example_test.dart test/utility_example_test.dart

.PHONY: validate-device-accelerometer-on-device
validate-device-accelerometer-on-device:
	cd example && fvm flutter drive --profile --driver=test_driver/device_accelerometer_test.dart --target=integration_test/device_accelerometer_test.dart -d '$(DEVICE_ID)'

.PHONY: run-example
run-example:
	cd example && fvm flutter run --no-pub -d '$(DEVICE_ID)'

.PHONY: check-device-accelerometer-format
check-device-accelerometer-format:
	fvm dart format --output=none --set-exit-if-changed $(DEVICE_ACCELEROMETER_DART_SOURCES)

.PHONY: test-device-accelerometer-on-web
test-device-accelerometer-on-web:
	fvm flutter test --platform chrome test/device/device_accelerometer/device_accelerometer_test.dart test/device/device_accelerometer/device_accelerometer_platform_test.dart test/device/device_accelerometer/device_accelerometer_unsupported_test.dart

.PHONY: test-route-listener analyze-route-listener format-route-listener

test-route-listener:
	fvm flutter test --no-pub test/widgets/route_listener_test.dart test/widgets/route_settled_test.dart

analyze-route-listener:
	fvm dart analyze --fatal-infos lib/src/widgets/route_settled test/widgets/route_listener_test.dart test/widgets/route_listener test/widgets/route_settled_test.dart

format-route-listener:
	fvm dart format lib/src/widgets/route_settled test/widgets/route_listener_test.dart test/widgets/route_listener test/widgets/route_settled_test.dart

.PHONY: test-motion-native
test-motion-native:
	sh tool/test_motion_native.sh

.PHONY: generate-test-flight-pigeon check-test-flight-pigeon
generate-test-flight-pigeon:
	./tool/generate_test_flight_pigeon.sh

check-test-flight-pigeon:
	./tool/check_test_flight_pigeon.sh

.PHONY: generate-app-tracking-transparency-pigeon
generate-app-tracking-transparency-pigeon:
	./tool/generate_app_tracking_transparency_pigeon.sh

.PHONY: check-app-tracking-transparency-pigeon
check-app-tracking-transparency-pigeon:
	./tool/check_app_tracking_transparency_pigeon.sh

.PHONY: generate-device-camera-pigeon
generate-device-camera-pigeon:
	./tool/generate_device_camera_pigeon.sh

.PHONY: check-device-camera-pigeon
check-device-camera-pigeon:
	./tool/check_device_camera_pigeon.sh

.PHONY: test-image-prefetcher analyze-image-prefetcher
test-image-prefetcher:
	fvm flutter test --no-pub test/image_prefetcher

analyze-image-prefetcher:
	fvm dart analyze --fatal-infos lib/src/image_prefetcher lib/oh_my_flutter.dart test/image_prefetcher

.PHONY: test-device-settings analyze-device-settings

test-device-settings:
	fvm flutter test --no-pub test/device/device_settings_resume_test.dart test/device/device_camera/device_camera_test.dart test/device/device_location/device_location_test.dart test/device/device_test.dart
	cd example && fvm flutter test --no-pub test/examples/device_camera_example_test.dart test/examples/device_location_example_test.dart

analyze-device-settings:
	fvm dart analyze --fatal-infos lib/src/device/device_settings_resume.dart lib/src/device/device_camera lib/src/device/device_location test/device/device_settings_resume_test.dart test/device/device_camera test/device/device_location test/device/device_test.dart example/test/examples/device_camera_example_test.dart example/test/examples/device_location_example_test.dart

.PHONY: test-progressive-image analyze-progressive-image
test-progressive-image:
	fvm flutter test --no-pub test/widgets/progressive_image_test.dart

analyze-progressive-image:
	fvm dart analyze --fatal-infos lib/src/widgets/progressive_image lib/oh_my_flutter.dart test/widgets/progressive_image_test.dart

.PHONY: generate-sms-pigeon check-sms-pigeon test-contact-utilities analyze-contact-utilities

generate-sms-pigeon:
	./tool/generate_sms_pigeon.sh

check-sms-pigeon:
	./tool/check_sms_pigeon.sh

CONTACT_TESTS := test/phone_number_test.dart test/telegram_test.dart test/instagram_test.dart test/email_test.dart test/whatsapp_test.dart test/extensions/string_extension_test.dart

test-contact-utilities:
	fvm flutter test --no-pub $(CONTACT_TESTS)

analyze-contact-utilities:
	fvm dart analyze --fatal-infos lib/oh_my_flutter.dart lib/src/phone_number.dart lib/src/telegram.dart lib/src/instagram.dart lib/src/gen/sms pigeons/sms $(CONTACT_TESTS)

.PHONY: test-sms-android test-sms-ios

test-sms-android:
	cd example/android && ./gradlew :oh_my_flutter:testDebugUnitTest --tests 'dev.ventairy.oh_my_flutter.SmsHandlerTest'

.PHONY: test-sms-web
test-sms-web:
	fvm flutter test --no-pub --platform chrome test/phone_number_test.dart --plain-name PhoneNumber.message
