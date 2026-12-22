import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shop_trail/data/visit.dart';
import 'package:shop_trail/data/visit_store.dart';
import 'package:shop_trail/sync/sync_engine.dart';
import 'package:shop_trail/sync/visit_endpoint.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TestEndpoint implements VisitEndpoint {
  int calls = 0;
  bool failing = false;
  String? response;
  Completer<void>? gate;

  @override
  Future<String> send(Visit visit) async {
    calls++;
    if (gate != null) await gate!.future;
    if (failing) throw const SocketException('No signal');
    return response ?? visit.id;
  }
}

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late VisitStore store;
  late TestEndpoint endpoint;
  late SyncEngine engine;
  late DateTime now;
  late bool online;
  late String databasePath;

  Visit visit(String id, {DateTime? createdAt}) => Visit(
    id: id,
    shopName: 'Corner Shop',
    outcome: VisitOutcome.orderTaken,
    note: 'Return on Friday',
    createdAt: createdAt ?? now,
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('shoptrail_test_');
    databasePath = '${directory.path}/visits.db';
    store = await VisitStore.open(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    now = DateTime(2026, 12, 22, 10);
    online = true;
    endpoint = TestEndpoint();
    engine = SyncEngine(
      store: store,
      endpoint: endpoint,
      isOnline: () => online,
      now: () => now,
    );
  });

  tearDown(() async {
    await store.close();
    await directory.delete(recursive: true);
  });

  test(
    'a saved visit and its retry state survive closing and reopening SQLite',
    () async {
      await store.save(visit('persistent'));
      endpoint.failing = true;
      await engine.sync();
      await store.close();
      store = await VisitStore.open(
        factory: databaseFactoryFfi,
        databasePath: databasePath,
      );

      final saved = (await store.today(now)).single;
      expect(saved.note, 'Return on Friday');
      expect(saved.isSynced, isFalse);
      expect(saved.attempts, 1);
      expect(saved.nextAttemptAt, now.add(const Duration(seconds: 5)));
      expect(await store.pendingCount(), 1);

      endpoint.failing = false;
      engine = SyncEngine(
        store: store,
        endpoint: endpoint,
        isOnline: () => online,
        now: () => now,
      );
      await engine.sync();
      expect(
        endpoint.calls,
        1,
        reason: 'Restart must not erase the backoff deadline',
      );
      now = now.add(const Duration(seconds: 5));
      await engine.sync();
      expect((await store.today(now)).single.isSynced, isTrue);
    },
  );

  test('offline saves make no requests and sync after reconnection', () async {
    online = false;
    await store.save(visit('offline'));
    await engine.sync();
    expect(endpoint.calls, 0);
    expect((await store.today(now)).single.attempts, 0);
    online = true;
    await engine.sync();
    expect(endpoint.calls, 1);
    expect(await store.pendingCount(), 0);
  });

  test(
    'failures back off, retry only when due, and clear error after acknowledgment',
    () async {
      await store.save(visit('retry'));
      endpoint.failing = true;
      await engine.sync();
      await engine.sync();
      expect(endpoint.calls, 1);
      now = now.add(const Duration(seconds: 5));
      await engine.sync();
      final failed = (await store.today(now)).single;
      expect(failed.attempts, 2);
      expect(failed.nextAttemptAt, now.add(const Duration(seconds: 10)));
      endpoint.failing = false;
      now = now.add(const Duration(seconds: 10));
      await engine.sync();
      final synced = (await store.today(now)).single;
      expect(synced.isSynced, isTrue);
      expect(synced.lastError, isNull);
      expect(synced.nextAttemptAt, isNull);
      await engine.sync();
      expect(
        endpoint.calls,
        3,
        reason: 'Acknowledged visits are not uploaded again',
      );
    },
  );

  test(
    'manual retry bypasses the backoff but never bypasses offline mode',
    () async {
      await store.save(visit('manual'));
      endpoint.failing = true;
      await engine.sync();
      endpoint.failing = false;
      online = false;
      await engine.sync(force: true);
      expect(endpoint.calls, 1);
      online = true;
      await engine.sync(force: true);
      expect(await store.pendingCount(), 0);
    },
  );

  test('concurrent sync triggers upload each visit once', () async {
    await store.save(visit('concurrent'));
    endpoint.gate = Completer<void>();
    final first = engine.sync();
    final second = engine.sync();
    endpoint.gate!.complete();
    await Future.wait([first, second]);
    expect(endpoint.calls, 1);
    expect(await store.pendingCount(), 0);
  });

  test(
    'today excludes older visits but the sync queue includes them',
    () async {
      await store.save(
        visit('yesterday', createdAt: DateTime(2026, 12, 21, 23, 59)),
      );
      await store.save(visit('midnight', createdAt: DateTime(2026, 12, 22)));
      await store.save(visit('tomorrow', createdAt: DateTime(2026, 12, 23)));
      expect((await store.today(now)).map((v) => v.id), ['midnight']);
      await engine.sync();
      expect(endpoint.calls, 3);
      expect(await store.pendingCount(), 0);
    },
  );

  test('wrong acknowledgments leave the visit pending', () async {
    await store.save(visit('correct-id'));
    endpoint.response = 'different-id';
    await engine.sync();
    expect(await store.pendingCount(), 1);
    expect((await store.today(now)).single.attempts, 1);
  });

  test('a timeout keeps the visit pending for retry', () async {
    await store.save(visit('timeout'));
    endpoint.gate = Completer<void>();
    engine = SyncEngine(
      store: store,
      endpoint: endpoint,
      isOnline: () => online,
      now: () => now,
      timeout: const Duration(milliseconds: 10),
    );
    await engine.sync();
    expect(await store.pendingCount(), 1);
    expect((await store.today(now)).single.attempts, 1);
    endpoint.gate!.complete();
  });

  test(
    'local endpoint deduplicates a retry after a lost acknowledgment',
    () async {
      final item = visit('stable-id');
      await store.save(item);
      final stub = LocalStubEndpoint(store.db, latency: Duration.zero);
      await stub.send(
        item,
      ); // Server accepted it; client never recorded the ack.
      expect(await store.pendingCount(), 1);
      engine = SyncEngine(
        store: store,
        endpoint: stub,
        isOnline: () => online,
        now: () => now,
      );
      await engine.sync();
      expect(await store.pendingCount(), 0);
      expect(await store.db.query('stub_receipts'), hasLength(1));
    },
  );

  test('backoff grows and stays capped at five minutes', () {
    expect(SyncEngine.retryDelay(1), const Duration(seconds: 5));
    expect(SyncEngine.retryDelay(3), const Duration(seconds: 20));
    expect(SyncEngine.retryDelay(100), const Duration(minutes: 5));
  });
}
