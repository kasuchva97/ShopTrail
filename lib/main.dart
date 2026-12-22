import 'package:flutter/material.dart';

import 'app_controller.dart';
import 'data/visit_store.dart';
import 'screens/today_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShopTrailApp());
}

class ShopTrailApp extends StatelessWidget {
  const ShopTrailApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ShopTrail',
    debugShowCheckedModeBanner: false,
    theme: shopTrailTheme,
    home: const _Bootstrap(),
  );
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  AppController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => _failed = false);
    VisitStore? store;
    AppController? controller;
    try {
      store = await VisitStore.open();
      controller = AppController(store);
      await controller.start();
      if (!mounted) {
        controller.dispose();
        await store.close();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
      controller?.dispose();
      await store?.close();
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller case final controller?) {
      return TodayScreen(controller: controller);
    }
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storage_rounded, size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'Could not open local storage. Please free some space '
                      'and try again. Existing data has not been reset.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _open,
                      child: const Text('Try again'),
                    ),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      ),
    );
  }
}
