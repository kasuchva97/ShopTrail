import 'dart:async';
import 'dart:math' as math;

import '../data/visit_store.dart';
import 'visit_endpoint.dart';

class SyncEngine {
  SyncEngine({
    required this.store,
    required this.endpoint,
    required this.isOnline,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 10),
  }) : now = now ?? DateTime.now;

  final VisitStore store;
  final VisitEndpoint endpoint;
  final bool Function() isOnline;
  final DateTime Function() now;
  final Duration timeout;
  Future<void>? _inFlight;

  static Duration retryDelay(int attempts) => Duration(
    seconds: math.min(300, 5 * (1 << math.min(6, math.max(0, attempts - 1)))),
  );

  /// Concurrent triggers share one drain, avoiding overlapping uploads.
  Future<void> sync({bool force = false}) {
    return _inFlight ??= _drain(force).whenComplete(() => _inFlight = null);
  }

  Future<void> _drain(bool force) async {
    if (!isOnline()) return;
    for (final visit in await store.due(now(), force: force)) {
      if (!isOnline()) break;
      try {
        final acknowledgedId = await endpoint.send(visit).timeout(timeout);
        if (acknowledgedId != visit.id) {
          throw StateError('Endpoint acknowledged a different visit');
        }
        await store.acknowledge(visit.id, now());
      } catch (_) {
        final attempts = visit.attempts + 1;
        await store.recordFailure(
          visit.id,
          attempts,
          now().add(retryDelay(attempts)),
          'Upload not confirmed. Will retry automatically.',
        );
      }
    }
  }
}
