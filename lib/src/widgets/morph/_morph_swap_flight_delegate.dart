part of 'morph.dart';

final class _MorphSwapFlightDelegate extends MorphFlightDelegate<Widget> {
  const new(this.effect);

  final SwapEffect effect;

  @override
  Widget properties(MorphEndpointContext endpoint) {
    final layer = MorphChildFlightDelegate._rawProperties(
      widget: endpoint.child,
      rect: Offset.zero & endpoint.localSize,
      capturedEnvironment: _MorphCapturedEnvironment.of(endpoint.context),
      endpoint: endpoint,
    );
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: endpoint.localSize,
        child: MorphChildFlightDelegate.build(endpoint.context, layer),
      ),
    );
  }

  @override
  Widget buildFlight(BuildContext context, MorphFlight<Widget> flight) {
    Widget blend() => _swap(flight._sourceProperties, flight._destinationProperties, flight.curvedAnimation);

    final geometry = flight._geometry;
    if (geometry == null) return blend();
    return ListenableBuilder(listenable: geometry, builder: (_, _) => blend());
  }

  @override
  Widget lerpProperties(Widget source, Widget destination, MorphFlightProgress progress) =>
      _swap(source, destination, AlwaysStoppedAnimation(progress.curvedProgress));

  Widget _swap(Widget source, Widget destination, Animation<double> progress) =>
      Swap.driven(progress: progress, outgoing: source, incoming: destination, effect: effect);
}
