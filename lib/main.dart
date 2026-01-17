import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'ui/screens/main_navigation.dart';
import 'ui/theme/app_theme.dart';
import 'ui/providers/app_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MetroApp()));
}

class MetroApp extends ConsumerWidget {
  const MetroApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // アプリの初期化を待つ
    final appState = ref.watch(appNotifierProvider);

    return appState.when(
      loading: () => MaterialApp(
        title: 'Metro',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      error: (error, stack) => MaterialApp(
        title: 'Metro',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: Text('エラー: $error'))),
      ),
      data: (_) => MaterialApp(
        title: 'Metro',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const MainNavigation(),
      ),
    );
  }
}
