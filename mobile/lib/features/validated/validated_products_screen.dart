import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import 'production_calculator_sheet.dart';

class ValidatedProductsScreen extends ConsumerWidget {
  const ValidatedProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final validatedAsync = ref.watch(validatedProductsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produits OK (Validés)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(validatedProductsProvider),
          ),
        ],
      ),
      body: validatedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_outlined,
                        size: 56, color: AppTheme.validatedGreen.withValues(alpha: 0.45)),
                    const SizedBox(height: 12),
                    const Text(
                      'Aucun produit validé pour l\'instant',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Les produits approuvés suite aux avis des testeurs apparaîtront automatiquement ici.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.brown.shade600),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (_, index) {
              final p = items[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: AppTheme.validatedGreen.withValues(alpha: 0.35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_rounded, color: AppTheme.validatedGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${p.name} (v${p.version})',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.validatedGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'PRODUIT OK',
                              style: TextStyle(
                                color: AppTheme.validatedGreen,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${p.code} • ${p.category ?? "Épices"} • Coût estimé : ${p.estimatedCost.toStringAsFixed(2)}',
                        style: TextStyle(fontSize: 12.5, color: Colors.brown.shade600),
                      ),
                      if (p.validationNotes != null && p.validationNotes!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.validatedGreen.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('Validation : ${p.validationNotes}'),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Text('Formule finale :',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      ...p.ingredients.map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('• ${line.ingredientName}'),
                              Text(
                                '${line.quantity.toStringAsFixed(1)} ${line.unit} (${line.percentage.toStringAsFixed(1)}%)',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.matykaGold,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                          icon: const Icon(Icons.calculate_outlined, size: 18),
                          label: const Text('Calculer lot & marge'),
                          onPressed: () => showProductionCalculatorSheet(context, p),
                        ),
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
}
