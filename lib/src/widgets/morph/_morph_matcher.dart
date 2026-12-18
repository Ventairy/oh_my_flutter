part of 'morph.dart';

final class _MorphMatcher {
  new(this._coordinator);

  final _MorphCoordinator _coordinator;
  final _appearances = <MorphTarget, _MorphTargetGroup>{};
  final _localDecisions = <(_MorphEndpointHandle, _MorphEndpointHandle, MorphTarget), bool>{};

  final _prepared = <(_MorphEndpointHandle, MorphTarget, bool), MorphEndpoint<Object?>?>{};
  final _retained = <_MorphDescendantCapture>[];

  void index(_MorphEndpointHandle endpoint) {
    for (final target in endpoint.targets) {
      endpoint.observer?._trackTarget(target);
      final group = _appearances.putIfAbsent(target, () => _MorphTargetGroup(target));
      final endpoints = group.endpoints;
      if (endpoints.contains(endpoint)) continue;
      endpoints
        ..add(endpoint)
        ..sort((a, b) => a.registrationOrder.compareTo(b.registrationOrder));
    }
  }

  void unindex(_MorphEndpointHandle endpoint) {
    for (final target in endpoint.targets) {
      final endpoints = _appearances[target]?.endpoints;
      endpoints?.remove(endpoint);
      if (endpoints?.isEmpty ?? false) _appearances.remove(target);
    }
  }

  bool hasOtherAlternatives(_MorphEndpointHandle endpoint) =>
      _appearances[endpoint.target]?.endpoints.any(
        (candidate) => !identical(candidate, endpoint) && candidate.targets.length > 1,
      ) ??
      false;

  _MorphEndpointHandle? _lastAppearance({required MorphTarget target, required Route<Object?>? route}) {
    final group = _appearances[target];
    return group == null ? null : _coordinator._lastMounted(group, route);
  }

  _MorphEndpointHandle? sourceFor({
    required _MorphEndpointHandle destination,
    required MorphTarget target,
    _MorphNavigationRequest? request,
  }) {
    final selected = _coordinator._groups[target]?.selected;
    if (request?.source case final route?) {
      return _lastAppearance(target: target, route: route) ?? (identical(selected?.route, route) ? selected : null);
    }
    if (selected != null && (!identical(selected, destination) || destination.alternativesResolved)) return selected;

    final candidates = _appearances[target]?.endpoints;
    if (candidates == null) return null;
    for (final candidate in candidates.reversed) {
      if (candidate.registrationOrder >= destination.registrationOrder) continue;
      if (identical(candidate.route, destination.route)) return candidate;
    }
    return null;
  }

  _MorphNavigationRequest? _pendingNavigation(_MorphEndpointHandle destination) {
    final request = destination.observer?._request;
    if (request == null || request.source == null) return null;
    if (_coordinator._groups[destination.tag]?.navigationRevision == request.revision) return null;
    return request;
  }

  bool _isCandidate({
    required _MorphEndpointHandle source,
    required _MorphEndpointHandle destination,
    required MorphTarget target,
  }) =>
      source.targets.contains(target) &&
      (source.target == target || !_coordinator._flightUses(source)) &&
      (destination.target == target || !_coordinator._flightUses(destination)) &&
      source.flightsEnabled &&
      destination.flightsEnabled &&
      !source.animationsDisabled &&
      !destination.animationsDisabled &&
      _coordinator._delegatesAreCompatible(source.delegate, destination.delegate);

  // Registration can only identify candidates. The first paint has both
  // layouts and shares its decision with post-frame reconciliation.
  MorphTarget? incomingTargetFor(_MorphEndpointHandle destination, {bool afterLayout = false}) {
    if (!destination.flightsEnabled || destination.animationsDisabled) return null;
    final request = _pendingNavigation(destination);
    if (request != null && (request.cancelled || !identical(destination.route, request.destination))) return null;
    for (final target in destination.targets) {
      final source = sourceFor(destination: destination, target: target, request: request);
      if (source == null ||
          identical(source, destination) ||
          (request == null && !identical(source.route, destination.route))) {
        continue;
      }
      if (!_isCandidate(source: source, destination: destination, target: target)) continue;
      if (!afterLayout ||
          allows(
            source: source,
            destination: destination,
            sharedTarget: target,
            request: request,
          )) {
        return target;
      }
    }
    return null;
  }

  bool shouldSuppressSnapshot(_MorphEndpointHandle endpoint) {
    // Departures are captured before the next appearance can register. Preserve
    // their independent endpoints for matching rather than baking them in.
    var ancestor = endpoint.parentEndpoint;
    while (ancestor != null) {
      if (ancestor.isCapturingDeparture) return true;
      ancestor = ancestor.parentEndpoint;
    }
    if (_coordinator._flightUses(endpoint)) return true;
    if (endpoint.active && !endpoint.disposed && incomingTargetFor(endpoint, afterLayout: true) != null) return true;
    for (final target in endpoint.targets) {
      for (final incoming in _appearances[target]?.endpoints ?? const <_MorphEndpointHandle>[]) {
        if (!incoming.active ||
            incoming.disposed ||
            identical(incoming, endpoint) ||
            !identical(incomingTargetFor(incoming, afterLayout: true), target)) {
          continue;
        }
        final source = sourceFor(destination: incoming, target: target, request: _pendingNavigation(incoming));
        if (identical(source, endpoint)) return true;
      }
    }
    return false;
  }

  MorphEndpoint<Object?>? _prepare(
    _MorphEndpointHandle endpoint, {
    required MorphTarget target,
    required bool routeFlight,
  }) {
    return _prepared.putIfAbsent((endpoint, target, routeFlight), () {
      final description = _coordinator._capture(endpoint, target: target, routeFlight: routeFlight, prepareOnly: true);
      if (description == null) {
        if (!endpoint.captureFailed && endpoint.targets.length == 1) {
          _coordinator._reportSkippedFlight(tag: target, reason: 'one or both endpoints did not have usable layout');
        }
        return null;
      }
      final capture = _MorphDescendantSnapshots.captureOf(description);
      if (capture != null) {
        capture.retain();
        _retained.add(capture);
      }
      return description;
    });
  }

  MorphEndpoint<Object?>? takePrepared(
    _MorphEndpointHandle endpoint, {
    required MorphTarget target,
    required bool routeFlight,
  }) => _prepared.remove((endpoint, target, routeFlight));

  void clearPreparation() {
    _localDecisions.clear();
    _prepared.clear();
    for (final capture in _retained) {
      capture.release();
    }
    _retained.clear();
  }

  bool allows({
    required _MorphEndpointHandle source,
    required _MorphEndpointHandle destination,
    MorphTarget? sharedTarget,
    _MorphNavigationRequest? request,
  }) {
    final target = sharedTarget ?? destination.target;
    final shouldMorph = target.shouldMorph;
    if (shouldMorph == null) return true;
    final decisions = request?.matchDecisions ?? _localDecisions;
    return decisions.putIfAbsent((source, destination, target), () {
      if (!_isCandidate(source: source, destination: destination, target: target)) return false;
      final from = _prepare(source, target: target, routeFlight: request != null);
      if (from == null) return false;
      final to = _prepare(destination, target: target, routeFlight: request != null);
      if (to == null) return false;
      try {
        return shouldMorph(
          .new(
            target: target,
            source: from,
            destination: to,
            sourceRoute: source.route,
            destinationRoute: destination.route,
            operation: request?.operation ?? .local,
          ),
        );
      } on Object catch (exception, stack) {
        _coordinator.reportCallbackError(tag: target.tag, callback: 'shouldMorph', exception: exception, stack: stack);
        return false;
      }
    });
  }

  void resolveAlternatives({MorphNavigatorObserver? gestureObserver}) {
    final candidates = <_MorphEndpointHandle>{};
    for (final group in _appearances.values) {
      final needsResolution = group.endpoints.any(
        (endpoint) => endpoint.targets.length > 1,
      );
      if (!needsResolution) continue;
      for (final endpoint in group.endpoints) {
        if (endpoint.active && !endpoint.disposed) candidates.add(endpoint);
      }
    }
    if (candidates.isEmpty) return;
    final destinations = candidates.toList()..sort((a, b) => a.registrationOrder.compareTo(b.registrationOrder));
    final reserved = <_MorphEndpointHandle>{};
    for (final destination in destinations) {
      if (gestureObserver != null && !identical(destination.observer, gestureObserver)) continue;
      if (destination.observer?._request?.cancelled ?? false) continue;
      final request = _pendingNavigation(destination);
      final returning = destination.targets.any((target) {
        final selected = _coordinator._groups[target]?.selected;
        return selected != null && !selected.active;
      });
      if (request == null && destination.alternativesResolved && !returning) continue;
      final destinationRoute = request?.destination ?? destination.observer?._currentRoute;
      if (!identical(destination.route, destinationRoute) || reserved.contains(destination)) continue;
      destination.alternativeMatchAvailable = false;
      final acceptedTarget = request?.acceptedTargets[destination];
      for (final target in destination.targets) {
        if (acceptedTarget != null && !identical(acceptedTarget, target)) continue;
        if (!identical(_lastAppearance(target: target, route: destinationRoute), destination)) continue;
        final source = sourceFor(destination: destination, target: target, request: request);
        if (source == null || identical(source, destination) || reserved.contains(source)) continue;
        if (request == null && !identical(source.route, destination.route)) continue;

        if (_coordinator._reconcilingRetainedGesture &&
            (!_coordinator._hasRetainedGestureLayout(source) || !_coordinator._hasRetainedGestureLayout(destination))) {
          continue;
        }
        if (!_isCandidate(source: source, destination: destination, target: target)) continue;
        if (!allows(
          source: source,
          destination: destination,
          sharedTarget: target,
          request: request,
        )) {
          continue;
        }
        if (!_canCapturePair(
          source: source,
          destination: destination,
          target: target,
          routeFlight: request != null,
        )) {
          continue;
        }
        destination.alternativeMatchAvailable = true;
        _coordinator
          .._selectTarget(endpoint: source, target: target)
          .._selectTarget(endpoint: destination, target: target);
        final selectedGroup = _coordinator._groups[target]!;
        if (identical(source.route, destination.route)) selectedGroup.selected = source;
        _coordinator._pendingGroups.add(selectedGroup);
        reserved
          ..add(source)
          ..add(destination);
        break;
      }
    }
    for (final endpoint in destinations) {
      endpoint.alternativesResolved = true;
    }
  }

  bool _canCapturePair({
    required _MorphEndpointHandle source,
    required _MorphEndpointHandle destination,
    required MorphTarget target,
    required bool routeFlight,
  }) {
    if (_coordinator._flightUses(source)) return true;
    if (_coordinator._capture(source, target: target, reuseSameFrame: true, routeFlight: routeFlight) == null) {
      return false;
    }
    return _coordinator._capture(destination, target: target, reuseSameFrame: true, routeFlight: routeFlight) != null;
  }
}
