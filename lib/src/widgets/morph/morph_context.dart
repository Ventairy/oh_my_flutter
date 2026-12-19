part of 'morph.dart';

/// Describes the appearances being considered for a shared flight.
///
/// Compare geometry, properties and the route operation in
/// [MorphTarget.shouldMorph]. Approval does not guarantee that a flight can start.
@immutable
final class MorphContext {
  /// Creates the context for a proposed match.
  const new({
    required this.target,
    required this.source,
    required this.destination,
    required this.sourceRoute,
    required this.destinationRoute,
    required this.operation,
  });

  /// The shared connection under consideration.
  final MorphTarget target;

  /// Geometry and delegate properties of the departing appearance.
  final MorphEndpoint<Object?> source;

  /// Geometry and delegate properties of the arriving appearance.
  final MorphEndpoint<Object?> destination;

  /// The route containing the departing appearance, or null outside a route.
  final Route<Object?>? sourceRoute;

  /// The route containing the arriving appearance, or null outside a route.
  ///
  /// Local matches have the same route on both sides, possibly null.
  final Route<Object?>? destinationRoute;

  /// The observed operation that brought these appearances together.
  final MorphMatchOperation operation;
}
