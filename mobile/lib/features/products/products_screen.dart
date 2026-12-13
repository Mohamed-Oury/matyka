import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';
import 'version_compare_sheet.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('2. Produits & Formules'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(productsProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Créer un produit'),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (products) {
          if (products.isEmpty) {
            return const Center(child: Text('Aucun produit créé pour le moment.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
            itemCount: products.length,
            itemBuilder: (_, index) {
              final p = products[index];
              final isValidated = p.status == 'VALIDATED';
              final isRejected = p.status == 'REJECTED';
              final statusColor = isValidated
                  ? AppTheme.validatedGreen
                  : isRejected
                      ? AppTheme.chiliRed
                      : AppTheme.matykaGold;
              final statusLabel = isValidated
                  ? 'PRODUIT OK'
                  : isRejected
                      ? 'REFUSÉ'
                      : p.status;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              p.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                          _badge('v${p.version}', AppTheme.saffron),
                          const SizedBox(width: 6),
                          _badge(statusLabel, statusColor),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${p.code} • ${p.ingredients.length} ingrédients • '
                        '${p.totalQuantity.toStringAsFixed(1)} g • Coût est. ${p.estimatedCost.toStringAsFixed(2)}',
                        style: TextStyle(fontSize: 12.5, color: Colors.brown.shade600),
                      ),
                      if (p.iterationNotes != null && p.iterationNotes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Notes v${p.version} : ${p.iterationNotes}',
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontStyle: FontStyle.italic,
                              color: AppTheme.paprika),
                        ),
                      ],
                      if (isRejected && p.validationNotes != null && p.validationNotes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Motif de refus : ${p.validationNotes}',
                          style: const TextStyle(fontSize: 12.5, color: AppTheme.chiliRed),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: p.ingredients
                            .map((line) => Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    '${line.ingredientName} (${line.percentage.toStringAsFixed(0)}%)',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          if (p.version > 1)
                            OutlinedButton.icon(
                              icon: const Icon(Icons.compare_arrows_rounded, size: 16),
                              label: const Text('Comparer v1/v2'),
                              onPressed: () => showVersionCompareSheet(context, ref, p),
                            ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.copy_all_rounded, size: 16),
                            label: Text('Créer v${p.version + 1}'),
                            onPressed: () => _openProductSheet(context, ref, parentForV2: p),
                          ),
                          if (!isRejected && !isValidated)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.chiliRed,
                                side: BorderSide(color: AppTheme.chiliRed.withValues(alpha: 0.4)),
                              ),
                              icon: const Icon(Icons.block_rounded, size: 16),
                              label: const Text('Refuser'),
                              onPressed: () => _rejectProductSheet(context, ref, p),
                            ),
                          if (!isValidated)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.validatedGreen,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              icon: const Icon(Icons.verified_outlined, size: 16),
                              label: const Text('Valider -> OK'),
                              onPressed: () => _validateProductSheet(context, ref, p),
                            ),
                        ],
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

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }

  Future<void> _validateProductSheet(
      BuildContext context, WidgetRef ref, ProductModel product) async {
    final notesCtrl = TextEditingController();
    final ok = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => MatykaFormSheet(
        title: 'Valider en Produit OK',
        subtitle: '${product.name} (v${product.version})',
        icon: Icons.verified_rounded,
        accentColor: AppTheme.validatedGreen,
        submitLabel: 'Confirmer Produit OK',
        submitIcon: Icons.verified_outlined,
        onSubmit: () => Navigator.pop(ctx, true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MatykaSectionLabel('Observations de validation'),
            TextField(
              controller: notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes de validation (optionnel)',
                hintText: 'Ex: Équilibre parfait validé par le panel testeurs',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await ref.read(localDbProvider).validateProduct(
          product.id,
          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(productsProvider);
    ref.invalidate(validatedProductsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} v${product.version} ajouté aux Produits OK !')),
      );
    }
  }

  Future<void> _rejectProductSheet(
      BuildContext context, WidgetRef ref, ProductModel product) async {
    final reasonCtrl = TextEditingController();
    final ok = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => MatykaFormSheet(
        title: 'Refuser le produit',
        subtitle: '${product.name} (v${product.version})',
        icon: Icons.cancel_outlined,
        accentColor: AppTheme.chiliRed,
        submitLabel: 'Confirmer le refus',
        submitIcon: Icons.block_rounded,
        onSubmit: () => Navigator.pop(ctx, true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MatykaSectionLabel('Motif du refus'),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Pourquoi ce produit est refusé ?',
                hintText: 'Ex: Trop salé, goût trop prononcé, coût trop élevé...',
                prefixIcon: Icon(Icons.report_problem_outlined),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await ref.read(localDbProvider).rejectProduct(
          product.id,
          reason: reasonCtrl.text.trim().isEmpty ? null : reasonCtrl.text.trim(),
        );
    await ref.read(syncManagerProvider.notifier).refreshStatus();
    ref.invalidate(productsProvider);
    ref.invalidate(validatedProductsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} v${product.version} marqué comme refusé.')),
      );
    }
  }

  Future<void> _openProductSheet(BuildContext context, WidgetRef ref,
      {ProductModel? parentForV2}) async {
    final ingredients = await ref.read(ingredientsProvider.future);
    if (!context.mounted) return;
    if (ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enregistrez d\'abord des ingrédients.')),
      );
      return;
    }

    final nameCtrl = TextEditingController(text: parentForV2?.name ?? '');
    final categoryCtrl = TextEditingController(text: parentForV2?.category ?? 'Grillades');
    final descCtrl = TextEditingController(text: parentForV2?.description ?? '');
    final iterCtrl = TextEditingController();

    final Map<String, double> selectedQty = {};
    if (parentForV2 != null) {
      for (final line in parentForV2.ingredients) {
        selectedQty[line.ingredientId] = line.quantity;
      }
    }

    final saved = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final totalQty = selectedQty.values.fold<double>(0, (a, b) => a + b);
          return MatykaFormSheet(
            title: parentForV2 == null
                ? 'Nouveau produit d\'épices'
                : 'Créer version v${parentForV2.version + 1}',
            subtitle: parentForV2 == null
                ? 'Combinez vos ingrédients avec leurs dosages'
                : 'Itération de ${parentForV2.name}',
            icon: Icons.science_rounded,
            submitLabel: parentForV2 == null
                ? 'Créer le produit'
                : 'Enregistrer v${parentForV2.version + 1}',
            onSubmit: () async {
              if (nameCtrl.text.trim().isEmpty || selectedQty.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                      content: Text('Saisissez un nom et sélectionnez au moins 1 ingrédient.')),
                );
                return;
              }
              try {
                final db = ref.read(localDbProvider);
                if (parentForV2 == null) {
                  await db.createProduct(
                    name: nameCtrl.text.trim(),
                    category: categoryCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    targetWeightGrams: totalQty > 0 ? totalQty : 100,
                    ingredientQuantities: selectedQty,
                  );
                } else {
                  await db.createProductVersion(
                    parent: parentForV2,
                    name: nameCtrl.text.trim(),
                    iterationNotes: iterCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    ingredientQuantities: selectedQty,
                  );
                }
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
                const MatykaSectionLabel('Informations produit'),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nom du produit *',
                    hintText: 'Ex: Épice Poulet Braisé MATYKA',
                    prefixIcon: Icon(Icons.local_dining_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                if (parentForV2 != null) ...[
                  TextField(
                    controller: iterCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Ajustements v${2} (retours testeurs)',
                      hintText: 'Ex: Moins de piment, plus de paprika...',
                      prefixIcon: Icon(Icons.auto_fix_high_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: categoryCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie / Usage',
                    hintText: 'Ex: Grillades, Poissons, Sauces',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const MatykaSectionLabel('Composition & dosages'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.matykaGold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Total : ${totalQty.toStringAsFixed(1)} g',
                        style: const TextStyle(
                            color: AppTheme.espresso,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ...ingredients.map((ing) {
                  final isChecked = selectedQty.containsKey(ing.id);
                  final qty = selectedQty[ing.id] ?? 10;
                  final pct = totalQty > 0 && isChecked ? (qty / totalQty * 100) : 0;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isChecked ? AppTheme.parchment.withValues(alpha: 0.55) : Colors.white,
                    child: CheckboxListTile(
                      value: isChecked,
                      activeColor: AppTheme.matykaGold,
                      title: Text(ing.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: isChecked
                          ? Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 96,
                                    child: TextFormField(
                                      initialValue: qty.toStringAsFixed(0),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        suffixText: 'g',
                                      ),
                                      onChanged: (v) {
                                        final parsed = double.tryParse(v.replaceAll(',', '.'));
                                        if (parsed != null && parsed > 0) {
                                          setSheetState(() => selectedQty[ing.id] = parsed);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text('${pct.toStringAsFixed(1)} %',
                                        style: const TextStyle(fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ),
                            )
                          : Text('${ing.category} • ${ing.origin ?? ""}'),
                      onChanged: (checked) {
                        setSheetState(() {
                          if (checked == true) {
                            selectedQty[ing.id] = 15;
                          } else {
                            selectedQty.remove(ing.id);
                          }
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );

    if (saved == true) {
      ref.invalidate(productsProvider);
    }
  }
}
