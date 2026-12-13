import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';

class IngredientsScreen extends ConsumerStatefulWidget {
  const IngredientsScreen({super.key});

  @override
  ConsumerState<IngredientsScreen> createState() => _IngredientsScreenState();
}

class _IngredientsScreenState extends ConsumerState<IngredientsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final ingredientsAsync = ref.watch(ingredientsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('1. Ingrédients'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(ingredientsProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openIngredientDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Nouvel ingrédient'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher une épice, herbe, note aromatique...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ingredientsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
              data: (items) {
                final filtered = items.where((i) {
                  if (_search.isEmpty) return true;
                  return i.name.toLowerCase().contains(_search) ||
                      i.code.toLowerCase().contains(_search) ||
                      (i.aromaticNotes?.toLowerCase().contains(_search) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('Aucun ingrédient enregistré.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: filtered.length,
                  itemBuilder: (_, index) {
                    final ing = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.paprika.withValues(alpha: 0.12),
                          child: const Icon(Icons.spa_outlined, color: AppTheme.paprika),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(ing.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            Chip(
                              label: Text(ing.category, style: const TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('${ing.code} • ${ing.origin ?? "Origine non précisée"} • '
                                '${ing.unitCost.toStringAsFixed(3)} / ${ing.defaultUnit}'),
                            if (ing.aromaticNotes != null && ing.aromaticNotes!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                ing.aromaticNotes!,
                                style: TextStyle(color: Colors.brown.shade600, fontSize: 12.5),
                              ),
                            ],
                          ],
                        ),
                        onTap: () => _openIngredientDialog(context, existing: ing),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openIngredientDialog(BuildContext context, {IngredientModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final originCtrl = TextEditingController(text: existing?.origin ?? '');
    final supplierCtrl = TextEditingController(text: existing?.supplier ?? '');
    final costCtrl = TextEditingController(
        text: existing != null ? existing.unitCost.toString() : '0.015');
    final notesCtrl = TextEditingController(text: existing?.aromaticNotes ?? '');
    final allergensCtrl = TextEditingController(text: existing?.allergens ?? '');
    String category = existing?.category ?? 'EPICE';
    String unit = existing?.defaultUnit ?? 'G';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Nouvel ingrédient' : 'Modifier l\'ingrédient'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nom *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                  items: const ['EPICE', 'HERBE', 'SEL', 'PIMENT', 'AROME', 'AUTRE']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v ?? 'EPICE'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Coût unitaire'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: unit,
                        decoration: const InputDecoration(labelText: 'Unité'),
                        items: const ['G', 'KG', 'ML', 'PCT']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setDialogState(() => unit = v ?? 'G'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: originCtrl,
                  decoration: const InputDecoration(labelText: 'Origine'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: supplierCtrl,
                  decoration: const InputDecoration(labelText: 'Fournisseur'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes aromatiques'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: allergensCtrl,
                  decoration: const InputDecoration(labelText: 'Allergènes éventuels'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                try {
                  final db = ref.read(localDbProvider);
                  await db.saveIngredient(
                    existingId: existing?.id,
                    name: nameCtrl.text.trim(),
                    category: category,
                    origin: originCtrl.text.trim().isEmpty ? null : originCtrl.text.trim(),
                    supplier: supplierCtrl.text.trim().isEmpty ? null : supplierCtrl.text.trim(),
                    defaultUnit: unit,
                    unitCost: double.tryParse(costCtrl.text.replaceAll(',', '.')) ?? 0.0,
                    aromaticNotes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                    allergens: allergensCtrl.text.trim().isEmpty ? null : allergensCtrl.text.trim(),
                    stockQuantity: 1000,
                  );
                  await ref.read(syncManagerProvider.notifier).refreshStatus();
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      ref.invalidate(ingredientsProvider);
    }
  }
}
