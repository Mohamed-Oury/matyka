import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';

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
        onPressed: () => _openProductBuilder(context, ref),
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
                          _badge(
                            isValidated ? 'PRODUIT OK' : p.status,
                            isValidated ? AppTheme.validatedGreen : AppTheme.paprika,
                          ),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(Icons.copy_all_rounded, size: 16),
                            label: Text('Créer v${p.version + 1}'),
                            onPressed: () => _openProductBuilder(context, ref, parentForV2: p),
                          ),
                          if (!isValidated) ...[
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.validatedGreen,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              icon: const Icon(Icons.verified_outlined, size: 16),
                              label: const Text('Valider -> OK'),
                              onPressed: () => _validateDirectly(context, ref, p),
                            ),
                          ],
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

  Future<void> _validateDirectly(BuildContext context, WidgetRef ref, ProductModel product) async {
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Valider « ${product.name} v${product.version} » ?'),
        content: TextField(
          controller: notesCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Notes de validation (optionnel)',
            hintText: 'Validé suite aux tests sensoriels',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.validatedGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Passer en Produit OK'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final notes = notesCtrl.text.trim();
      await ref.read(localDbProvider).validateProduct(
            product.id,
            notes: notes.isEmpty ? null : notes,
          );
      await ref.read(syncManagerProvider.notifier).refreshStatus();
      ref.invalidate(productsProvider);
      ref.invalidate(validatedProductsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} v${product.version} ajouté aux Produits OK !'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _openProductBuilder(BuildContext context, WidgetRef ref,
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

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final totalQty = selectedQty.values.fold<double>(0, (a, b) => a + b);
          return AlertDialog(
            title: Text(parentForV2 == null
                ? 'Nouveau produit d\'épices'
                : 'Créer v${parentForV2.version + 1} — ${parentForV2.name}'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nom du produit *'),
                    ),
                    const SizedBox(height: 10),
                    if (parentForV2 != null) ...[
                      TextField(
                        controller: iterCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Raison de l\'ajustement v2 (retours testeurs)',
                          hintText: 'Ex: Moins de piment, plus d\'ail...',
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: categoryCtrl,
                      decoration: const InputDecoration(labelText: 'Catégorie'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ingrédients & dosages (g)',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        Text('Total : ${totalQty.toStringAsFixed(1)} g',
                            style: const TextStyle(
                                color: AppTheme.paprika, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...ingredients.map((ing) {
                      final isChecked = selectedQty.containsKey(ing.id);
                      final qty = selectedQty[ing.id] ?? 10;
                      final pct = totalQty > 0 && isChecked ? (qty / totalQty * 100) : 0;
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: isChecked,
                        title: Text(ing.name),
                        subtitle: isChecked
                            ? Row(
                                children: [
                                  SizedBox(
                                    width: 90,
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
                                          setDialogState(() => selectedQty[ing.id] = parsed);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text('${pct.toStringAsFixed(1)} %',
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              )
                            : null,
                        onChanged: (checked) {
                          setDialogState(() {
                            if (checked == true) {
                              selectedQty[ing.id] = 15;
                            } else {
                              selectedQty.remove(ing.id);
                            }
                          });
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty || selectedQty.isEmpty) return;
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
                      ScaffoldMessenger.of(ctx)
                          .showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }
                },
                child: Text(parentForV2 == null ? 'Créer le produit' : 'Enregistrer v${parentForV2.version + 1}'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      ref.invalidate(productsProvider);
    }
  }
}
