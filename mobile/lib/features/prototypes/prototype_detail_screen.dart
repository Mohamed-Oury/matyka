import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../tester/tester_home_screen.dart';

class PrototypeDetailScreen extends ConsumerStatefulWidget {
  final String prototypeId;
  const PrototypeDetailScreen({super.key, required this.prototypeId});

  @override
  ConsumerState<PrototypeDetailScreen> createState() => _PrototypeDetailScreenState();
}

class _PrototypeDetailScreenState extends ConsumerState<PrototypeDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(prototypeAnalyticsProvider(widget.prototypeId));
    ref.invalidate(prototypeAssignmentsProvider(widget.prototypeId));
    ref.invalidate(prototypesProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(validatedProductsProvider);
    ref.read(syncManagerProvider.notifier).refreshStatus();
  }

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(prototypeAnalyticsProvider(widget.prototypeId));
    final assignmentsAsync = ref.watch(prototypeAssignmentsProvider(widget.prototypeId));

    return Scaffold(
      appBar: AppBar(
        title: analyticsAsync.maybeWhen(
          data: (a) => Text('${a.prototypeName} (v${a.prototypeVersion})'),
          orElse: () => const Text('Détail Prototype'),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refreshAll),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.analytics_outlined), text: 'Avis & Décisions'),
            Tab(icon: Icon(Icons.send_outlined), text: 'Testeurs & Codes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAnalyticsTab(analyticsAsync),
          _buildAssignmentsTab(assignmentsAsync),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab(AsyncValue<PrototypeAnalyticsModel> analyticsAsync) {
    return analyticsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (analytics) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _kpi('Testeurs', '${analytics.completedAssignments}/${analytics.totalAssignments}'),
                    _kpi('Avis reçus', '${analytics.totalReviews}'),
                    _kpi('Produits', '${analytics.products.length}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.auto_fix_high_rounded),
              label: Text('Créer Prototype v${analytics.prototypeVersion + 1} (itérer & retransmettre)'),
              onPressed: () => _openCreatePrototypeV2Dialog(analytics),
            ),
            const SizedBox(height: 16),
            ...analytics.products.map((prod) => _buildProductAnalyticsCard(analytics, prod)),
          ],
        );
      },
    );
  }

  Widget _kpi(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.matykaGold)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.brown.shade600)),
      ],
    );
  }

  Widget _buildProductAnalyticsCard(
      PrototypeAnalyticsModel proto, ProductAnalyticsModel prod) {
    final isValidated = prod.productStatus == 'VALIDATED' || prod.decision == 'VALIDATED';
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${prod.sampleLabel} — ${prod.productName} (v${prod.productVersion})',
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                ),
                if (isValidated)
                  const Chip(
                    label: Text('PRODUIT OK',
                        style: TextStyle(
                            color: AppTheme.validatedGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (prod.reviewCount == 0)
              Text('Aucun avis reçu pour cet échantillon.',
                  style: TextStyle(color: Colors.brown.shade500))
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _scoreChip('Global', prod.avgOverall),
                  _scoreChip('Arôme', prod.avgAroma),
                  _scoreChip('Goût', prod.avgTaste),
                  _scoreChip('Piquant', prod.avgSpiceLevel),
                  _scoreChip('Visuel', prod.avgVisual),
                  _scoreChip('Texture', prod.avgTexture),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Intention d\'achat : Oui (${prod.purchaseYesCount}) • Peut-être (${prod.purchaseMaybeCount}) • Non (${prod.purchaseNoCount})',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              if (prod.reviews.isNotEmpty) ...[
                const Divider(height: 20),
                ...prod.reviews.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${r.testerName} • ${r.overallRating}/5',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        if (r.strengths != null && r.strengths!.isNotEmpty)
                          Text('+ ${r.strengths}',
                              style: const TextStyle(color: AppTheme.validatedGreen, fontSize: 12.5)),
                        if (r.weaknesses != null && r.weaknesses!.isNotEmpty)
                          Text('- ${r.weaknesses}',
                              style: const TextStyle(color: AppTheme.chiliRed, fontSize: 12.5)),
                        if (r.suggestions != null && r.suggestions!.isNotEmpty)
                          Text('Suggestion v2 : ${r.suggestions}',
                              style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!isValidated)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.validatedGreen),
                    icon: const Icon(Icons.verified_outlined, size: 16),
                    label: const Text('Valider -> Produits OK'),
                    onPressed: () => _decideProduct(proto.prototypeId, prod, 'VALIDATED'),
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_all_rounded, size: 16),
                  label: Text('Créer Produit v${prod.productVersion + 1}'),
                  onPressed: () => _createProductV2FromFeedback(proto.prototypeId, prod),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreChip(String label, double val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.saffron.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text('$label : ${val.toStringAsFixed(1)}/5',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }

  Future<void> _decideProduct(
      String prototypeId, ProductAnalyticsModel prod, String decision) async {
    await ref.read(localDbProvider).decidePrototypeProduct(
          prototypeId: prototypeId,
          prototypeProductId: prod.prototypeProductId,
          productId: prod.productId,
          decision: decision,
          notes: 'Validé avec une note moyenne de ${prod.avgOverall.toStringAsFixed(1)}/5',
        );
    _refreshAll();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${prod.productName} v${prod.productVersion} transféré dans Produits OK !'),
        ),
      );
    }
  }

  Future<void> _createProductV2FromFeedback(
      String prototypeId, ProductAnalyticsModel prod) async {
    final notesCtrl = TextEditingController(
      text: prod.suggestions.isNotEmpty
          ? prod.suggestions.join(' ; ')
          : 'Ajustement suite aux retours testeurs',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Créer v${prod.productVersion + 1} de ${prod.productName}'),
        content: TextField(
          controller: notesCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Notes d\'itération (ce qui change en v2)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Créer la nouvelle version'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final db = ref.read(localDbProvider);
    final allProducts = await db.listProducts();
    final parent = allProducts.firstWhere((p) => p.id == prod.productId);
    await db.createProductVersion(
      parent: parent,
      iterationNotes: notesCtrl.text.trim(),
    );
    await db.decidePrototypeProduct(
      prototypeId: prototypeId,
      prototypeProductId: prod.prototypeProductId,
      productId: prod.productId,
      decision: 'ITERATE_V2',
      notes: notesCtrl.text.trim(),
    );
    _refreshAll();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${prod.productName} v${prod.productVersion + 1} créé localement !'),
        ),
      );
    }
  }

  Future<void> _openCreatePrototypeV2Dialog(PrototypeAnalyticsModel analytics) async {
    final allProducts = await ref.read(productsProvider.future);
    if (!mounted) return;

    final notesCtrl = TextEditingController(text: 'Nouvelle itération suite aux avis testeurs');
    bool copyTesters = true;
    final selectedProductIds = <String>{};

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Créer Prototype v${analytics.prototypeVersion + 1}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes d\'itération'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Retransmettre aux mêmes testeurs'),
                    value: copyTesters,
                    onChanged: (v) => setDialogState(() => copyTesters = v),
                  ),
                  const Divider(),
                  const Text('Sélectionner les produits (ex. versions v2) :',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  ...allProducts.map(
                    (p) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: selectedProductIds.contains(p.id),
                      title: Text('${p.name} (v${p.version})'),
                      subtitle: Text('${p.code} • ${p.status}'),
                      onChanged: (checked) {
                        setDialogState(() {
                          if (checked == true) {
                            selectedProductIds.add(p.id);
                          } else {
                            selectedProductIds.remove(p.id);
                          }
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                final ids = selectedProductIds.isNotEmpty
                    ? selectedProductIds.toList()
                    : analytics.products.map((e) => e.productId).toList();
                await ref.read(localDbProvider).createPrototypeVersion(
                      parentPrototypeId: analytics.prototypeId,
                      iterationNotes: notesCtrl.text.trim(),
                      copyPreviousTesters: copyTesters,
                      productIds: ids,
                    );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Créer v2'),
            ),
          ],
        ),
      ),
    );

    if (created == true && mounted) {
      _refreshAll();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Prototype v${analytics.prototypeVersion + 1} créé localement !')),
      );
      Navigator.of(context).pop();
    }
  }

  Widget _buildAssignmentsTab(AsyncValue<List<AssignmentModel>> assignmentsAsync) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAssignTestersDialog,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Transmettre aux testeurs'),
      ),
      body: assignmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
                child: Text('Aucun testeur assigné. Appuyez sur « Transmettre aux testeurs ».'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: list.length,
            itemBuilder: (_, index) {
              final a = list[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.saffron.withValues(alpha: 0.16),
                    child: const Icon(Icons.person_outline, color: AppTheme.espresso),
                  ),
                  title: Text(a.testerName,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${a.testerPhone} • Statut : ${a.status}'),
                      const SizedBox(height: 4),
                      Text(
                        'Code : ${a.accessCode} • Évalués : ${a.reviewedSamples}/${a.totalSamples}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: AppTheme.matykaGold),
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Saisir l\'avis sur cet appareil',
                        icon: const Icon(Icons.rate_review_outlined, color: AppTheme.paprika),
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TesterAssignmentDetailScreen(assignment: a),
                            ),
                          );
                          _refreshAll();
                        },
                      ),
                      IconButton(
                        tooltip: 'Copier le code',
                        icon: const Icon(Icons.copy_rounded),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: a.accessCode));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Code ${a.accessCode} copié !')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openAssignTestersDialog() async {
    final testers = await ref.read(testersProvider.future);
    if (!mounted) return;
    if (testers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez d\'abord un testeur dans l\'onglet Config & Sync.')),
      );
      return;
    }
    final selectedIds = <String>{};

    final assigned = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Transmettre aux testeurs'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: testers
                    .map(
                      (t) => CheckboxListTile(
                        dense: true,
                        value: selectedIds.contains(t.id),
                        title: Text(t.fullName),
                        subtitle: Text(t.phone),
                        onChanged: (checked) {
                          setDialogState(() {
                            if (checked == true) {
                              selectedIds.add(t.id);
                            } else {
                              selectedIds.remove(t.id);
                            }
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                if (selectedIds.isEmpty) return;
                await ref.read(localDbProvider).assignTesters(
                      prototypeId: widget.prototypeId,
                      testerIds: selectedIds.toList(),
                    );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Transmettre'),
            ),
          ],
        ),
      ),
    );

    if (assigned == true) {
      _refreshAll();
    }
  }
}
