import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_trail/app_controller.dart';
import 'package:shop_trail/data/visit.dart';
import 'package:shop_trail/data/visit_store.dart';
import 'package:sqflite/sqflite.dart';

class _UnusedDatabase extends Fake implements Database {}

class _Store extends Fake implements VisitStore {
  @override
  final Database db = _UnusedDatabase();

  @override
  Future<List<Visit>> today(DateTime now) async => [
    Visit(
      id: 'saved',
      shopName: 'Saved shop',
      outcome: VisitOutcome.noOrder,
      note: '',
      createdAt: now,
    ),
  ];

  @override
  Future<int> pendingCount() async => 1;
}

class _SlowConnectivity extends Fake implements Connectivity {
  final probe = Completer<List<ConnectivityResult>>();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() => probe.future;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

void main() {
  testWidgets(
    'saved visits load without waiting for a stalled connectivity probe',
    (tester) async {
      final connectivity = _SlowConnectivity();
      final controller = AppController(_Store(), connectivity: connectivity);
      var started = false;
      unawaited(controller.start().then((_) => started = true));
      await tester.pump();

      expect(started, isTrue);
      expect(controller.visits.single.shopName, 'Saved shop');
      expect(controller.online, isFalse);

      await tester.pump(const Duration(seconds: 4));
      expect(controller.visits.single.shopName, 'Saved shop');
      expect(controller.online, isFalse);
      connectivity.probe.complete([ConnectivityResult.none]);
      await tester.pump();
      controller.dispose();
    },
  );
}
