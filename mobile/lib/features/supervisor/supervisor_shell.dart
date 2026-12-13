import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';
import '../../core/widgets/sensory_radar_chart.dart';
import '../settings/config_sync_screen.dart';

class SupervisorShell extends ConsumerStatefulWidget {
  const SupervisorShell({super.key});

  @override
  ConsumerState<SupervisorShell> createState() => _SupervisorShellState();
}

class _SupervisorShellState extends ConsumerState<SupervisorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pendingCount = ref.watch(syncManagerProvider).pendingCount;

    final pages = const [
      _SupervisorDashboardTab(),
      _SupervisorProductsTab(),
      _SupervisorReviewsTab(),
      ConfigSyncScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Synthèse',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Produits',
          ),
          const NavigationDestination(
            icon: Icon(Icons.reviews_outlined),
            selectedIcon: Icon(Icons.reviews_rounded),
            label: 'Avis',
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

class _SupervisorDashboardTab extends ConsumerWidget {
  const _SupervisorDashboardTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);
    final prototypesAsync = ref.watch(prototypesProvider);
    final reviewsAsync = ref.watch(allReviewsProvider);
    final user = ref.watch(authProvider).user;

    void refresh() {
      ref.invalidate(productsProvider);
      ref.invalidate(validatedProductsProvider);
      ref.invalidate(prototypesProvider);
      ref.invalidate(allReviewsProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Supervision MATYKA'),
            if (user != null)
              Text(
                user.fullName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.espresso.withValues(alpha: 0.7),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: refresh),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            productsAsync.when(
              loading: () => const Center(child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              )),
              error: (e, _) => Text(e.toString()),
              data: (products) {
                final validated = products.where((p) => p.status == 'VALIDATED').length;
                final rejected = products.where((p) => p.status == 'REJECTED').length;
                final inTesting = products.where((p) => p.status == 'IN_TESTING').length;
                final drafts = products.where((p) => p.status == 'DRAFT').length;
                final protoCount = prototypesAsync.valueOrNull?.length ?? 0;
                final reviews = reviewsAsync.valueOrNull ?? const <ReviewModel>[];

                final avgOverall = reviews.isEmpty
                    ? 0.0
                    : reviews.fold<int>(0, (s, r) => s + r.overallRating) / reviews.length;
                final yesCount = reviews.where((r) => r.purchaseIntent == 'YES').length;
                final maybeCount = reviews.where((r) => r.purchaseIntent == 'MAYBE').length;
                final noCount = reviews.where((r) => r.purchaseIntent == 'NO').length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2x2 KPI Grid
                    Row(
                      children: [
                        Expanded(
                          child: _kpiCard(
                            title: 'Produits Validés',
                            value: '$validated',
                            subtitle: 'Produits OK',
                            icon: Icons.verified_rounded,
                            color: AppTheme.validatedGreen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kpiCard(
                            title: 'Produits Refusés',
                            value: '$rejected',
                            subtitle: 'Non retenus',
                            icon: Icons.cancel_rounded,
                            color: AppTheme.chiliRed,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _kpiCard(
                            title: 'Prototypes',
                            value: '$protoCount',
                            subtitle: '$inTesting en test • $drafts brouillon(s)',
                            icon: Icons.layers_rounded,
                            color: AppTheme.matykaGold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kpiCard(
                            title: 'Avis Testeurs',
                            value: '${reviews.length}',
                            subtitle: reviews.isEmpty
                                ? 'Aucun avis'
                                : 'Moy. ${avgOverall.toStringAsFixed(1)} / 5',
                            icon: Icons.star_rounded,
                            color: AppTheme.saffron,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Répartition statuts produits
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Répartition des produits',
                                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            _barRow('Validés (Produits OK)', validated, products.length,
                                AppTheme.validatedGreen),
                            _barRow('En cours de test', inTesting, products.length,
                                AppTheme.matykaGold),
                            _barRow('Brouillons', drafts, products.length, AppTheme.saffron),
                            _barRow('Refusés', rejected, products.length, AppTheme.chiliRed),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Intention d'achat globale
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Intention d\'achat (Panel testeurs)',
                                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            if (reviews.isEmpty)
                              Text('Aucun avis testeur enregistré pour le moment.',
                                  style: TextStyle(color: Colors.brown.shade600))
                            else ...[
                              _barRow('Oui — Achèterait', yesCount, reviews.length,
                                  AppTheme.validatedGreen),
                              _barRow('Peut-être', maybeCount, reviews.length, AppTheme.saffron),
                              _barRow('Non', noCount, reviews.length, AppTheme.chiliRed),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (reviews.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              const Text('Profil sensoriel moyen (Tous avis)',
                                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 8),
                              SensoryRadarChart(
                                size: 210,
                                series: [
                                  RadarSeries(
                                    label: 'Moyenne panel (${reviews.length} avis)',
                                    color: AppTheme.matykaGold,
                                    values: [
                                      avgOverall,
                                      reviews.fold<int>(0, (s, r) => s + r.aromaRating) / reviews.length,
                                      reviews.fold<int>(0, (s, r) => s + r.tasteRating) / reviews.length,
                                      reviews.fold<int>(0, (s, r) => s + r.spiceLevelRating) / reviews.length,
                                      reviews.fold<int>(0, (s, r) => s + r.visualRating) / reviews.length,
                                      reviews.fold<int>(0, (s, r) => s + r.textureRating) / reviews.length,
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Derniers avis reçus',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ...reviews.take(3).map((r) => _ReviewCard(review: r)),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11.5, color: Colors.brown.shade600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _barRow(String label, int count, int total, Color color) {
    final ratio = total > 0 ? count / total : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text('$count (${(ratio * 100).toStringAsFixed(0)}%)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupervisorProductsTab extends ConsumerStatefulWidget {
  const _SupervisorProductsTab();

  @override
  ConsumerState<_SupervisorProductsTab> createState() => _SupervisorProductsTabState();
}

class _SupervisorProductsTabState extends ConsumerState<_SupervisorProductsTab> {
  String _filter = 'ALL'; // ALL, VALIDATED, REJECTED, IN_TESTING, DRAFT

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suivi Produits'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(productsProvider),
          ),
        ],
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (products) {
          final validatedCount = products.where((p) => p.status == 'VALIDATED').length;
          final rejectedCount = products.where((p) => p.status == 'REJECTED').length;
          final testingCount = products.where((p) => p.status == 'IN_TESTING').length;
          final draftCount = products.where((p) => p.status == 'DRAFT').length;

          final filtered = _filter == 'ALL'
              ? products
              : products.where((p) => p.status == _filter).toList();

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    _filterChip('ALL', 'Tous (${products.length})', AppTheme.espresso),
                    const SizedBox(width: 8),
                    _filterChip('VALIDATED', 'Validés ($validatedCount)', AppTheme.validatedGreen),
                    const SizedBox(width: 8),
                    _filterChip('REJECTED', 'Refusés ($rejectedCount)', AppTheme.chiliRed),
                    const SizedBox(width: 8),
                    _filterChip('IN_TESTING', 'En test ($testingCount)', AppTheme.matykaGold),
                    const SizedBox(width: 8),
                    _filterChip('DRAFT', 'Brouillons ($draftCount)', AppTheme.saffron),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('Aucun produit dans cette catégorie.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final p = filtered[index];
                          final isValidated = p.status == 'VALIDATED';
                          final isRejected = p.status == 'REJECTED';
                          final color = isValidated
                              ? AppTheme.validatedGreen
                              : isRejected
                                  ? AppTheme.chiliRed
                                  : AppTheme.matykaGold;
                          final statusText = isValidated
                              ? 'VALIDÉ (OK)'
                              : isRejected
                                  ? 'REFUSÉ'
                                  : p.status;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: color.withValues(alpha: 0.35)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${p.name} (v${p.version})',
                                          style: const TextStyle(
                                              fontSize: 16, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          statusText,
                                          style: TextStyle(
                                            color: color,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${p.code} • ${p.category ?? "Épices"} • '
                                    'Coût est. ${p.estimatedCost.toStringAsFixed(2)}',
                                    style: TextStyle(fontSize: 12.5, color: Colors.brown.shade600),
                                  ),
                                  if (p.validationNotes != null &&
                                      p.validationNotes!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isRejected
                                            ? 'Motif de refus : ${p.validationNotes}'
                                            : 'Validation : ${p.validationNotes}',
                                        style: TextStyle(
                                            color: color,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: p.ingredients
                                        .map((l) => Chip(
                                              visualDensity: VisualDensity.compact,
                                              label: Text(
                                                '${l.ingredientName} ${l.percentage.toStringAsFixed(0)}%',
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                            ))
                                        .toList(),
                                  ),
                                  if (!isValidated || isRejected) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (!isRejected)
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppTheme.chiliRed,
                                              side: BorderSide(
                                                  color: AppTheme.chiliRed.withValues(alpha: 0.4)),
                                            ),
                                            icon: const Icon(Icons.block_rounded, size: 16),
                                            label: const Text('Refuser'),
                                            onPressed: () => _decide(p, validate: false),
                                          ),
                                        const SizedBox(width: 8),
                                        if (!isValidated)
                                          FilledButton.icon(
                                            style: FilledButton.styleFrom(
                                              backgroundColor: AppTheme.validatedGreen,
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 8),
                                            ),
                                            icon: const Icon(Icons.verified_outlined, size: 16),
                                            label: const Text('Valider'),
                                            onPressed: () => _decide(p, validate: true),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String value, String label, Color color) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: color.withValues(alpha: 0.18),
      labelStyle: TextStyle(
        color: selected ? color : AppTheme.espresso,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Future<void> _decide(ProductModel product, {required bool validate}) async {
    final notesCtrl = TextEditingController();
    final ok = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => MatykaFormSheet(
        title: validate ? 'Valider (Produit OK)' : 'Refuser le produit',
        subtitle: '${product.name} (v${product.version})',
        icon: validate ? Icons.verified_rounded : Icons.cancel_outlined,
        accentColor: validate ? AppTheme.validatedGreen : AppTheme.chiliRed,
        submitLabel: validate ? 'Confirmer la validation' : 'Confirmer le refus',
        submitIcon: validate ? Icons.verified_outlined : Icons.block_rounded,
        onSubmit: () => Navigator.pop(ctx, true),
        child: TextField(
          controller: notesCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: validate ? 'Observations de validation' : 'Motif du refus',
            prefixIcon: Icon(validate ? Icons.notes_outlined : Icons.report_problem_outlined),
          ),
        ),
      ),
    );
    if (ok != true) return;
    final db = ref.read(localDbProvider);
    final note = notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim();
    if (validate) {
      await db.validateProduct(product.id, notes: note);
    } else {
      await db.rejectProduct(product.id, reason: note);
    }
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(productsProvider);
    ref.invalidate(validatedProductsProvider);
  }
}

class _SupervisorReviewsTab extends ConsumerStatefulWidget {
  const _SupervisorReviewsTab();

  @override
  ConsumerState<_SupervisorReviewsTab> createState() => _SupervisorReviewsTabState();
}

class _SupervisorReviewsTabState extends ConsumerState<_SupervisorReviewsTab> {
  String _intentFilter = 'ALL'; // ALL, YES, MAYBE, NO
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(allReviewsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Avis des testeurs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(allReviewsProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Filtrer par produit, testeur ou commentaire...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _intentChip('ALL', 'Tous'),
                const SizedBox(width: 8),
                _intentChip('YES', 'Achèterait (Oui)'),
                const SizedBox(width: 8),
                _intentChip('MAYBE', 'Peut-être'),
                const SizedBox(width: 8),
                _intentChip('NO', 'Non'),
              ],
            ),
          ),
          Expanded(
            child: reviewsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
              data: (reviews) {
                final filtered = reviews.where((r) {
                  if (_intentFilter != 'ALL' && r.purchaseIntent != _intentFilter) {
                    return false;
                  }
                  if (_search.isEmpty) return true;
                  return r.productName.toLowerCase().contains(_search) ||
                      r.testerName.toLowerCase().contains(_search) ||
                      (r.strengths?.toLowerCase().contains(_search) ?? false) ||
                      (r.weaknesses?.toLowerCase().contains(_search) ?? false) ||
                      (r.suggestions?.toLowerCase().contains(_search) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('Aucun avis testeur ne correspond à ce filtre.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (_, index) => _ReviewCard(review: filtered[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _intentChip(String value, String label) {
    final selected = _intentFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.matykaGold.withValues(alpha: 0.22),
      onSelected: (_) => setState(() => _intentFilter = value),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ReviewModel review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final intentColor = review.purchaseIntent == 'YES'
        ? AppTheme.validatedGreen
        : review.purchaseIntent == 'NO'
            ? AppTheme.chiliRed
            : AppTheme.saffron;
    final intentText = review.purchaseIntent == 'YES'
        ? 'Achat : Oui'
        : review.purchaseIntent == 'NO'
            ? 'Achat : Non'
            : 'Achat : Peut-être';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.matykaGold.withValues(alpha: 0.16),
                  child: Text(
                    '${review.overallRating}/5',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.espresso,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${review.productName} (v${review.productVersion})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      Text(
                        '${review.testerName} • ${review.sampleLabel}',
                        style: TextStyle(fontSize: 12, color: Colors.brown.shade600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: intentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    intentText,
                    style: TextStyle(
                        color: intentColor, fontWeight: FontWeight.w700, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _miniScore('Arôme', review.aromaRating),
                _miniScore('Goût', review.tasteRating),
                _miniScore('Piquant', review.spiceLevelRating),
                _miniScore('Visuel', review.visualRating),
                _miniScore('Texture', review.textureRating),
              ],
            ),
            if (review.strengths != null && review.strengths!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('+ Points forts : ${review.strengths}',
                  style: const TextStyle(color: AppTheme.validatedGreen, fontSize: 12.5)),
            ],
            if (review.weaknesses != null && review.weaknesses!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('- Points faibles : ${review.weaknesses}',
                  style: const TextStyle(color: AppTheme.chiliRed, fontSize: 12.5)),
            ],
            if (review.suggestions != null && review.suggestions!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Suggestion v2 : ${review.suggestions}',
                  style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 12.5,
                      color: AppTheme.espresso)),
            ],
            if (review.generalComment != null && review.generalComment!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(review.generalComment!, style: const TextStyle(fontSize: 12.5)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _miniScore(String label, int val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.parchment,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$label $val/5',
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}
