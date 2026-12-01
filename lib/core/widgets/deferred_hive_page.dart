import 'package:flutter/material.dart';

import '../../data/local/hive_startup.dart';

class DeferredHivePage extends StatefulWidget {
  final Widget child;

  const DeferredHivePage({required this.child, super.key});

  @override
  State<DeferredHivePage> createState() => _DeferredHivePageState();
}

class _DeferredHivePageState extends State<DeferredHivePage> {
  late final Future<void> _opening = openDeferredHiveBoxes();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _opening,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Unable to load saved data: ${snapshot.error}'),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return widget.child;
      },
    );
  }
}
