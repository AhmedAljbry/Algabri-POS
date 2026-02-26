import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_startup.dart';
import 'router.dart';
import 'theme.dart';

class NexusApp extends ConsumerWidget {
  const NexusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(appStartupProvider);

    return startup.when(
      data: (_) => MaterialApp.router(
        title: 'Nexus POS',
        theme: NexusTheme.themeData,
        routerConfig: appRouter,
        debugShowCheckedModeBanner: false,
      ),
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: NexusTheme.themeData,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (error, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: NexusTheme.themeData,
        home: Scaffold(
          body: Center(
            child: Text('Failed to initialize: $error'),
          ),
        ),
      ),
    );
  }
}
