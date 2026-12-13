import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';

class IngredientsScreen extends ConsumerStatefulWidget {
  const IngredientsScreen({super.key});

  @override
  ConsumerState<IngredientsScreen> createState() => _IngredientsScreenState();
}

class _IngredientsScreenState extends ConsumerState<IngredientsScreen> {
  String _search = '';

  static const _categories = [
    ('EPICE', 'Épice'),
    ('HERBE', 'Herbe'),
    ('PIMENT', 'Piment'),
    ('SEL', 'Sel'),
    ('AROME', 'Arôme'),
    ('AUTRE', 'Autre'),
  ];

  static const _units = ['G', 'KG', 'ML', 'PCT'];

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
        onPressed: () => _openIngredientSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Nouvel ingrédient'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
                          backgroundColor: AppTheme.matykaGold.withValues(alpha: 0.14),
                          child: const Icon(Icons.spa_outlined, color: AppTheme.matykaGold),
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
                        onTap: () => _openIngredientSheet(context, existing: ing),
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

  Future<void> _openIngredientSheet(BuildContext context, {IngredientModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final originCtrl = TextEditingController(text: existing?.origin ?? '');
    final supplierCtrl = TextEditingController(text: existing?.supplier ?? '');
    final costCtrl = TextEditingController(
        text: existing != null ? existing.unitCost.toString() : '0.015');
    final notesCtrl = TextEditingController(text: existing?.aromaticNotes ?? '');
    final allergensCtrl = TextEditingController(text: existing?.allergens ?? '');
    String category = existing?.category ?? 'EPICE';
    String unit = existing?.defaultUnit ?? 'G';

    final saved = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => MatykaFormSheet(
          title: existing == null ? 'Nouvel ingrédient' : 'Modifier l\'ingrédient',
          subtitle: existing == null
              ? 'Ajoutez une épice ou matière première au catalogue MATYKA'
              : existing.code,
          icon: Icons.spa_rounded,
          submitLabel: existing == null ? 'Enregistrer' : 'Mettre à jour',
          onSubmit: () async {
            if (nameCtrl.text.trim().isEmpty) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Veuillez saisir le nom de l\'ingrédient.')),
              );
              return;
            }
            try {
              await ref.read(localDbProvider).saveIngredient(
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
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MatykaSectionLabel('Identité'),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nom de l\'ingrédient *',
                  hintText: 'Ex: Poivre noir de Penja',
                  prefixIcon: Icon(Icons.eco_outlined),
                ),
              ),
              const SizedBox(height: 14),
              const MatykaSectionLabel('Catégorie'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((item) {
                  final selected = category == item.$1;
                  return ChoiceChip(
                    label: Text(item.$2),
                    selected: selected,
                    selectedColor: AppTheme.matykaGold.withValues(alpha: 0.22),
                    labelStyle: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppTheme.espresso : Colors.brown.shade700,
                    ),
                    onSelected: (_) => setSheetState(() => category = item.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const MatykaSectionLabel('Tarification & Unité'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: costCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Coût unitaire',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _units.map((u) {
                        final selected = unit == u;
                        return ChoiceChip(
                          label: Text(u),
                          selected: selected,
                          visualDensity: VisualDensity.compact,
                          selectedColor: AppTheme.saffron.withValues(alpha: 0.25),
                          onSelected: (_) => setSheetState(() => unit = u),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const MatykaSectionLabel('Provenance'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: originCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Origine',
                        hintText: 'Ex: Cameroun',
                        prefixIcon: Icon(Icons.public_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: supplierCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Fournisseur',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const MatykaSectionLabel('Profil aromatique & Sécurité'),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes aromatiques',
                  hintText: 'Ex: Boisé, fumé, légèrement piquant...',
                  prefixIcon: Icon(Icons.auto_awesome_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: allergensCtrl,
                decoration: const InputDecoration(
                  labelText: 'Allergènes éventuels',
                  hintText: 'Ex: Moutarde, sésame...',
                  prefixIcon: Icon(Icons.warning_amber_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) {
      ref.invalidate(ingredientsProvider);
    }
  }
}
