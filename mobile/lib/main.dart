import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/auth_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/creator_shell.dart';
import 'features/supervisor/supervisor_shell.dart';
import 'features/tester/tester_home_screen.dart';

void main() {
  runApp(const ProviderScope(child: MatyApp()));
}

class MatyApp extends ConsumerWidget {
  const MatyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    Widget home;
    if (auth.loading && !auth.isAuthenticated) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (!auth.isAuthenticated) {
      home = const LoginScreen();
    } else if (auth.user!.isCreator) {
      home = const CreatorShell();
    } else if (auth.user!.isSupervisor) {
      home = const SupervisorShell();
    } else {
      home = const TesterHomeScreen();
    }

    return MaterialApp(
      title: 'MATYKA Épices — Saveurs authentiques',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: home,
    );
  }
}
