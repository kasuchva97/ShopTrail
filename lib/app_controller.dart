import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import 'data/visit.dart';
import 'data/visit_store.dart';
import 'sync/sync_engine.dart';
import 'sync/visit_endpoint.dart';

enum DemoMode { normal, offline, serverError }

class AppController extends ChangeNotifier with WidgetsBindingObserver {
  AppController(this.store, {Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity(),
      endpoint = LocalStubEndpoint(store.db) {
    engine = SyncEngine(
      store: store,
      endpoint: endpoint,
      isOnline: () => online,
    );
  }

  final VisitStore store;
  final LocalStubEndpoint endpoint;
  late final SyncEngine engine;
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _connection;
  Timer? _timer;
  bool _deviceOnline = false;
  bool _disposed = false;
  bool _foreground = true;
  bool syncing = false;
  String? error;
  DemoMode demoMode = DemoMode.normal;
  List<Visit> visits = [];
  int pending = 0;

  bool get online => _deviceOnline && demoMode != DemoMode.offline;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    await reload();
    _connection = _connectivity.onConnectivityChanged.listen(
      _updateConnection,
      onError: (Object _) => _updateConnection([ConnectivityResult.none]),
    );
    // Loading saved visits must never wait for the platform's network probe.
    unawaited(_checkConnection());
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (_foreground) unawaited(sync());
    });
  }

  Future<void> _checkConnection() async {
    try {
      _updateConnection(
        await _connectivity.checkConnectivity().timeout(
          const Duration(seconds: 3),
        ),
      );
    } catch (_) {
      _updateConnection([ConnectivityResult.none]);
    }
  }

  void _updateConnection(List<ConnectivityResult> results) {
    if (_disposed) return;
    _deviceOnline = results.any((result) => result != ConnectivityResult.none);
    _notify();
    if (_foreground) unawaited(sync());
  }

  Future<void> reload() async {
    visits = await store.today(DateTime.now());
    pending = await store.pendingCount();
    _notify();
  }

  Future<void> save(String shopName, VisitOutcome outcome, String note) async {
    final name = shopName.trim();
    if (name.isEmpty || name.length > 100 || note.trim().length > 1000) {
      throw ArgumentError('Please check the shop name and note.');
    }
    await store.save(
      Visit(
        id: const Uuid().v4(),
        shopName: name,
        outcome: outcome,
        note: note.trim(),
        createdAt: DateTime.now(),
      ),
    );
    // A later refresh/upload failure must never report a successful insert as
    // a failed save: the user might otherwise submit the same visit twice.
    unawaited(sync());
  }

  Future<void> sync({bool force = false}) async {
    if (_disposed || syncing) return;
    syncing = true;
    _notify();
    try {
      // Show newly saved rows before waiting for the endpoint.
      await reload();
      await engine.sync(force: force);
      await reload();
      error = null;
    } catch (_) {
      error = 'Could not refresh sync status. Your saved visits are retained.';
    } finally {
      syncing = false;
      _notify();
    }
  }

  void setDemoMode(DemoMode mode) {
    demoMode = mode;
    endpoint.failRequests = mode == DemoMode.serverError;
    _notify();
    unawaited(sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) unawaited(_checkConnection());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_connection?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
