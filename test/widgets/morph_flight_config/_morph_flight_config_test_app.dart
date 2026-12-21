part of '../morph_flight_config_test.dart';

class _MorphFlightConfigTestApp extends StatefulWidget {
  const new({
    this.configuration,
    this.destinationFlight,
    this.watchDestination = false,
    this.curve = Curves.linear,
    this.snapshot = false,
    super.key,
  });

  static const ValueKey<String> sourceKey = ValueKey('source-child');
  static const ValueKey<String> destinationKey = ValueKey('destination-child');
  static const ValueKey<String> snapshotKey = ValueKey('snapshot');

  final MorphFlightConfig? configuration;
  final MorphFlightConfig? destinationFlight;
  final bool watchDestination;
  final Curve curve;
  final bool snapshot;

  @override
  State<_MorphFlightConfigTestApp> createState() => _MorphFlightConfigTestAppState();
}

class _MorphFlightConfigTestAppState extends State<_MorphFlightConfigTestApp> {
  late final _morphTarget1 = MorphTarget(
    tag: 'child-config',
    duration: const Duration(seconds: 1),
    curve: widget.curve,
    watchDestination: widget.watchDestination,
  );

  final _morphObserver1 = MorphNavigatorObserver();

  Alignment _alignment = Alignment.topLeft;
  double _destinationSize = 80;

  void resizeDestination() => setState(() => _destinationSize = 120);

  void showSource() => setState(() => _alignment = Alignment.topLeft);

  void showDestination({Alignment alignment = Alignment.bottomRight}) => setState(() => _alignment = alignment);

  @override
  Widget build(BuildContext context) {
    final destination = _alignment != Alignment.topLeft;
    final size = destination ? _destinationSize : 40.0;
    final child = Builder(
      key: destination ? _MorphFlightConfigTestApp.destinationKey : _MorphFlightConfigTestApp.sourceKey,
      builder: (context) {
        final content = SizedBox.square(
          dimension: size,
          child: const ColoredBox(color: Colors.blue),
        );
        return widget.snapshot
            ? MorphDescendant(
                key: _MorphFlightConfigTestApp.snapshotKey,
                flightBehavior: const MorphDescendantFlightBehavior.snapshot(),
                child: content,
              )
            : content;
      },
    );
    final configuration = destination ? widget.destinationFlight ?? widget.configuration : widget.configuration;
    return MaterialApp(
      navigatorObservers: [_morphObserver1],
      home: Align(
        alignment: _alignment,
        child: configuration == null
            ? Morph(
                key: ValueKey(_alignment),
                targets: [_morphTarget1],
                child: child,
              )
            : Morph(
                key: ValueKey(_alignment),
                targets: [_morphTarget1],
                flight: configuration,
                child: child,
              ),
      ),
    );
  }
}
