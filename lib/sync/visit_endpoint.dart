import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../data/visit.dart';

abstract interface class VisitEndpoint {
  /// Must acknowledge this exact ID. Real servers must deduplicate by visit ID.
  Future<String> send(Visit visit);
}

class LocalStubEndpoint implements VisitEndpoint {
  LocalStubEndpoint(
    this.db, {
    this.latency = const Duration(milliseconds: 650),
  });
  final Database db;
  final Duration latency;
  bool failRequests = false;

  @override
  Future<String> send(Visit visit) async {
    await Future<void>.delayed(latency);
    if (failRequests) {
      throw StateError('Demo server unavailable');
    }
    // A retry after a lost acknowledgment has the same ID and is harmless.
    await db.insert('stub_receipts', {
      'visit_id': visit.id,
      'payload': jsonEncode({
        'id': visit.id,
        'shop_name': visit.shopName,
        'outcome': visit.outcome.name,
        'note': visit.note,
        'created_at': visit.createdAt.toUtc().toIso8601String(),
      }),
      'received_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return visit.id;
  }
}
