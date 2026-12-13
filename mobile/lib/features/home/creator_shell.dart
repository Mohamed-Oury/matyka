import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/theme/app_theme.dart';
import '../ingredients/ingredients_screen.dart';
import '../products/products_screen.dart';
import '../prototypes/prototypes_screen.dart';
import '../settings/config_sync_screen.dart';
import '../validated/validated_products_screen.dart';

class CreatorShell extends ConsumerStatefulWidget {
  const CreatorShell({super.key});

  @override
  ConsumerState<CreatorShell> createState() => _CreatorShellState();
}

class _CreatorShellState extends ConsumerState<CreatorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pendingCount = ref.watch(syncManagerProvider).pendingCount;

    final pages = const [
      IngredientsScreen(),
      ProductsScreen(),
      PrototypesScreen(),
      ValidatedProductsScreen(),
      ConfigSyncScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa),
            label: 'Ingrédients',
          ),
          const NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science),
            label: 'Produits',
          ),
          const NavigationDestination(
            icon: Icon(Icons.layers_outlined),
            selectedIcon: Icon(Icons.layers),
            label: 'Prototypes',
          ),
          const NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon: Icon(Icons.verified, color: AppTheme.validatedGreen),
            label: 'Produits OK',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.settings_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.settings),
            ),
            label: 'Config',
          ),
        ],
      ),
    );
  }
}
