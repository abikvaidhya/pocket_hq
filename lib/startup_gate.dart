import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'data/local/hive_adapters.dart';
import 'data/local/hive_startup.dart';

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool _hiveInitialized = false;
  bool _ready = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initialize());
    });
  }

  Future<void> _initialize() async {
    setState(() {
      _error = null;
    });
    try {
      if (!_hiveInitialized) {
        await Hive.initFlutter();
        await registerHiveAdapters();
        _hiveInitialized = true;
      }
      await openCoreHiveBoxes();
      if (mounted) setState(() => _ready = true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const PocketHQApp();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF4F5F8),
      ),
      home: _error == null
          ? const HomeLoadingScreen()
          : _StartupError(error: _error!, onRetry: _initialize),
    );
  }
}

class _StartupError extends StatelessWidget {
  final Object error;
  final Future<void> Function() onRetry;

  const _StartupError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Pocket HQ could not load your saved data.'),
              const SizedBox(height: 8),
              Text('$error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeLoadingScreen extends StatefulWidget {
  const HomeLoadingScreen({super.key});

  @override
  State<HomeLoadingScreen> createState() => _HomeLoadingScreenState();
}

class _HomeLoadingScreenState extends State<HomeLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _SkeletonBlock(width: 190, height: 28),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: _SkeletonBlock(width: 30, height: 30, radius: 15),
          ),
        ],
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.35, end: 0.9).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: const [
                    _SkeletonBlock(
                      width: 210,
                      height: 16,
                      margin: EdgeInsets.only(bottom: 16, left: 4),
                    ),
                    _SkeletonCard(height: 150, rows: 2),
                    SizedBox(height: 12),
                    _SkeletonCard(height: 132, rows: 3),
                    SizedBox(height: 12),
                    _SkeletonCard(height: 132, rows: 3),
                    SizedBox(height: 12),
                    _SkeletonCard(height: 112, rows: 2),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(36, 12, 36, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    _SkeletonBlock(width: 26, height: 26, radius: 13),
                    _SkeletonBlock(width: 26, height: 26, radius: 13),
                    _SkeletonBlock(width: 26, height: 26, radius: 13),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final double height;
  final int rows;

  const _SkeletonCard({required this.height, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7ED),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const _SkeletonBlock(width: 145, height: 18),
          ...List.generate(
            rows,
            (index) => _SkeletonBlock(
              width: index == rows - 1 ? 145 : double.infinity,
              height: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final EdgeInsetsGeometry? margin;

  const _SkeletonBlock({
    required this.width,
    required this.height,
    this.radius = 8,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7ED),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
