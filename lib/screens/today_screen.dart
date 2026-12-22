import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/visit.dart';
import '../theme.dart';
import 'log_visit_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({required this.controller, super.key});
  final AppController controller;

  Future<void> _logVisit(BuildContext context) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => LogVisitScreen(onSave: controller.save),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Visit saved on this phone.')),
      );
    }
  }

  void _showDemo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Try an unreliable network',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'This demo syncs to a local stub, not a cloud server. '
                  'The phone’s real connectivity is also respected.',
                ),
                const SizedBox(height: 16),
                for (final entry in const {
                  DemoMode.normal: (
                    'Normal',
                    'Allow the stub to accept visits',
                  ),
                  DemoMode.offline: (
                    'Simulate offline',
                    'Keep visits saved and pending',
                  ),
                  DemoMode.serverError: (
                    'Simulate server failure',
                    'Watch automatic retries',
                  ),
                }.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      controller.demoMode == entry.key
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                    ),
                    title: Text(entry.value.$1),
                    subtitle: Text(entry.value.$2),
                    onTap: () {
                      controller.setDemoMode(entry.key);
                      Navigator.pop(context);
                    },
                  ),
                const Text(
                  'Demo settings reset when the app restarts. Saved visits do not.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final date = MaterialLocalizations.of(
        context,
      ).formatFullDate(DateTime.now());
      return Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.route_rounded, color: trailGreen),
              SizedBox(width: 10),
              Text('ShopTrail', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Demo sync controls',
              onPressed: () => _showDemo(context),
              icon: const Icon(Icons.tune_rounded),
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _logVisit(context),
          backgroundColor: trailGreen,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Log a visit'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: RefreshIndicator(
                onRefresh: () => controller.sync(force: true),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 110),
                  children: [
                    Text(
                      date.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.3,
                        color: Color(0xFF65716A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your day, on record.',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: trailGreen,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TODAY’S VISITS',
                                  style: TextStyle(
                                    color: Color(0xFFCCDFD5),
                                    fontSize: 11,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${controller.visits.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 52,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Text(
                                  'Every stop counts.',
                                  style: TextStyle(color: Color(0xFFCCDFD5)),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.storefront_outlined,
                            size: 68,
                            color: Color(0xFFACCBAD),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SyncBanner(controller: controller),
                    if (controller.error case final message?) ...[
                      const SizedBox(height: 12),
                      Text(
                        message,
                        style: const TextStyle(color: Colors.deepOrange),
                      ),
                    ],
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Visit journal',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${controller.visits.where((v) => v.isSynced).length} synced',
                          style: const TextStyle(
                            color: Color(0xFF65716A),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (controller.visits.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 36,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.add_business_outlined,
                              size: 42,
                              color: trailGreen,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Your first stop starts here.',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Log a shop visit. It stays on your phone,\neven when the signal doesn’t.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF65716A)),
                            ),
                          ],
                        ),
                      )
                    else
                      ...controller.visits.map(
                        (visit) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _VisitCard(visit: visit),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'LOCAL-FIRST  /  READY FOR THE FIELD',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.3,
                        color: Color(0xFF65716A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final offline = !controller.online;
    final failing = controller.demoMode == DemoMode.serverError;
    final title = offline
        ? 'Offline. Still ready.'
        : failing
        ? 'Demo server is unavailable'
        : controller.pending == 0
        ? 'All visits are up to date'
        : 'Saved here. Syncing when possible.';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: offline || failing
            ? const Color(0xFFFFEFD6)
            : const Color(0xFFE6EDE5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                offline ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${controller.pending} pending across all days · Local demo endpoint',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (controller.pending > 0) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: offline || controller.syncing
                  ? null
                  : () => controller.sync(force: true),
              icon: const Icon(Icons.sync, size: 18),
              label: Text(
                controller.syncing && !offline ? 'Syncing…' : 'Retry now',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({required this.visit});
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(visit.createdAt));
    final retryTime = visit.nextAttemptAt == null
        ? null
        : MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(visit.nextAttemptAt!));
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE3E7DF)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  visit.shopName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                time,
                style: const TextStyle(fontSize: 12, color: Color(0xFF65716A)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            visit.outcome.label,
            style: const TextStyle(
              color: trailGreen,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (visit.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              visit.note,
              style: const TextStyle(color: Color(0xFF58645D), height: 1.4),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: visit.isSynced
                      ? const Color(0xFFE6EDE5)
                      : const Color(0xFFFFEFD6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      visit.isSynced
                          ? Icons.check_circle_outline
                          : Icons.schedule,
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      visit.isSynced ? 'Synced' : 'Pending sync',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!visit.isSynced && visit.attempts > 0)
                Text(
                  '${visit.attempts} failed · Retry after $retryTime',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF78603B),
                  ),
                ),
            ],
          ),
          if (!visit.isSynced && visit.lastError != null) ...[
            const SizedBox(height: 8),
            Text(
              visit.lastError!,
              style: const TextStyle(fontSize: 11, color: Color(0xFF78603B)),
            ),
          ],
        ],
      ),
    );
  }
}
