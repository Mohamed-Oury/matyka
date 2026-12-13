import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';

/// Calculateur de production, fiche de pesée et rentabilité pour un Produit OK.
Future<void> showProductionCalculatorSheet(
  BuildContext context,
  ProductModel product,
) async {
  bool byPots = true;
  final potsCtrl = TextEditingController(text: '100');
  final potWeightCtrl = TextEditingController(
      text: product.targetWeightGrams.toStringAsFixed(0));
  final totalKgCtrl = TextEditingController(text: '10');
  final packagingCostCtrl = TextEditingController(text: '250');
  final sellPriceCtrl = TextEditingController(text: '1500');

  String fmtWeight(double grams) {
    if (grams >= 1000) {
      return '${(grams / 1000).toStringAsFixed(2)} kg';
    }
    return '${grams.toStringAsFixed(1)} g';
  }

  await showMatykaFormSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final pots = int.tryParse(potsCtrl.text.trim()) ?? 100;
        final potWeightG =
            double.tryParse(potWeightCtrl.text.replaceAll(',', '.')) ?? 100.0;
        final totalKg =
            double.tryParse(totalKgCtrl.text.replaceAll(',', '.')) ?? 10.0;

        final totalBatchGrams = byPots ? (pots * potWeightG) : (totalKg * 1000.0);
        final effectivePots =
            byPots ? pots : (potWeightG > 0 ? (totalBatchGrams / potWeightG).floor() : 0);

        final baseTotalQty = product.totalQuantity > 0 ? product.totalQuantity : 100.0;
        final scaleFactor = totalBatchGrams / baseTotalQty;
        final totalRawCost = product.estimatedCost * scaleFactor;
        final rawCostPerPot = effectivePots > 0 ? totalRawCost / effectivePots : 0.0;

        final packagingPerPot =
            double.tryParse(packagingCostCtrl.text.replaceAll(',', '.')) ?? 0.0;
        final sellPricePerPot =
            double.tryParse(sellPriceCtrl.text.replaceAll(',', '.')) ?? 0.0;

        final unitCost = rawCostPerPot + packagingPerPot;
        final unitProfit = sellPricePerPot - unitCost;
        final marginPct = sellPricePerPot > 0 ? (unitProfit / sellPricePerPot * 100) : 0.0;
        final totalRevenue = sellPricePerPot * effectivePots;
        final totalProfit = unitProfit * effectivePots;

        String buildWeighingText() {
          final buf = StringBuffer()
            ..writeln('=== FICHE DE PESÉE MATYKA ÉPICES ===')
            ..writeln('Produit OK : ${product.name} (v${product.version})')
            ..writeln('Lot cible : ${fmtWeight(totalBatchGrams)} ($effectivePots pots de ${potWeightG.toStringAsFixed(0)} g)')
            ..writeln('');
          for (final line in product.ingredients) {
            final grams = totalBatchGrams * (line.percentage / 100.0);
            buf.writeln(
                '- ${line.ingredientName} (${line.percentage.toStringAsFixed(1)}%) : ${fmtWeight(grams)}');
          }
          buf
            ..writeln('')
            ..writeln('Coût matières : ${totalRawCost.toStringAsFixed(0)}')
            ..writeln('Coût revient / pot : ${unitCost.toStringAsFixed(0)}')
            ..writeln('Prix vente / pot : ${sellPricePerPot.toStringAsFixed(0)}')
            ..writeln('Marge estimée : ${marginPct.toStringAsFixed(1)}%');
          return buf.toString();
        }

        return MatykaFormSheet(
          title: 'Calculateur de lot & marges',
          subtitle: '${product.name} (v${product.version})',
          icon: Icons.calculate_rounded,
          accentColor: AppTheme.validatedGreen,
          submitLabel: 'Partager la fiche de pesée',
          submitIcon: Icons.share_rounded,
          onSubmit: () async {
            await Share.share(
              buildWeighingText(),
              subject: 'Fiche de pesée MATYKA — ${product.name}',
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MatykaSectionLabel('Volume de production'),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Par pots')),
                  ButtonSegment(value: false, label: Text('Par poids (kg)')),
                ],
                selected: {byPots},
                onSelectionChanged: (s) => setSheetState(() => byPots = s.first),
              ),
              const SizedBox(height: 12),
              if (byPots)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: potsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de pots',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        onChanged: (_) => setSheetState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: potWeightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Poids / pot (g)',
                          prefixIcon: Icon(Icons.scale_outlined),
                        ),
                        onChanged: (_) => setSheetState(() {}),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: totalKgCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Poids total (kg)',
                          prefixIcon: Icon(Icons.scale_outlined),
                        ),
                        onChanged: (_) => setSheetState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: potWeightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Format pot (g)',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        onChanged: (_) => setSheetState(() {}),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Fiche de pesée exacte
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const MatykaSectionLabel('Fiche de pesée exacte'),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${fmtWeight(totalBatchGrams)} • $effectivePots pots',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: product.ingredients.map((line) {
                      final grams = totalBatchGrams * (line.percentage / 100.0);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${line.ingredientName} (${line.percentage.toStringAsFixed(1)}%)',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              fmtWeight(grams),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.matykaGold,
                                fontSize: 14.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Rentabilité & marges
              const MatykaSectionLabel('Rentabilité & Prix de vente'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: packagingCostCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Emballage / pot',
                        prefixIcon: Icon(Icons.local_offer_outlined),
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: sellPriceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Prix vente / pot',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                color: AppTheme.parchment.withValues(alpha: 0.7),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _row('Coût matières (lot total)', totalRawCost.toStringAsFixed(0)),
                      _row('Coût de revient / pot', unitCost.toStringAsFixed(0)),
                      _row(
                        'Bénéfice net / pot',
                        '${unitProfit.toStringAsFixed(0)} (${marginPct.toStringAsFixed(1)}%)',
                        valueColor:
                            unitProfit >= 0 ? AppTheme.validatedGreen : AppTheme.chiliRed,
                      ),
                      const Divider(),
                      _row('Chiffre d\'affaires estimé', totalRevenue.toStringAsFixed(0)),
                      _row(
                        'Bénéfice total du lot',
                        totalProfit.toStringAsFixed(0),
                        valueColor:
                            totalProfit >= 0 ? AppTheme.validatedGreen : AppTheme.chiliRed,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Widget _row(String label, String value, {Color? valueColor, bool bold = false}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: bold ? 15.5 : 13.5,
            color: valueColor ?? AppTheme.espresso,
          ),
        ),
      ],
    ),
  );
}
