import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';
import '../../core/widgets/sensory_radar_chart.dart';

/// Bottom Sheet Comparateur v1 vs v2 :
/// - Diff automatique des dosages d'ingrédients (%, g, ajouts/retraits, coût)
/// - Graphique Radar 6 axes superposant les scores testeurs de v1 et v2
Future<void> showVersionCompareSheet(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
) async {
  final db = ref.read(localDbProvider);
  final versions = await db.listProductVersions(product.id);
  if (!context.mounted) return;
  if (versions.length < 2) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Créez d\'abord une version v2 pour comparer l\'évolution de la recette.'),
      ),
    );
    return;
  }

  ProductModel left = versions[versions.length - 2];
  ProductModel right = versions.last;

  Map<String, double> leftScores = await db.getProductSensoryAverages(left.id);
  Map<String, double> rightScores = await db.getProductSensoryAverages(right.id);
  if (!context.mounted) return;

  await showMatykaFormSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final leftMap = {for (final l in left.ingredients) l.ingredientName: l};
        final rightMap = {for (final r in right.ingredients) r.ingredientName: r};
        final allNames = <String>{...leftMap.keys, ...rightMap.keys}.toList()..sort();

        final costDiff = right.estimatedCost - left.estimatedCost;

        final radarSeries = <RadarSeries>[];
        if (leftScores.isNotEmpty) {
          radarSeries.add(RadarSeries(
            label: 'v${left.version} (${leftScores['count']!.toInt()} avis)',
            color: AppTheme.saffron,
            values: [
              leftScores['overall']!,
              leftScores['aroma']!,
              leftScores['taste']!,
              leftScores['spice']!,
              leftScores['visual']!,
              leftScores['texture']!,
            ],
          ));
        }
        if (rightScores.isNotEmpty) {
          radarSeries.add(RadarSeries(
            label: 'v${right.version} (${rightScores['count']!.toInt()} avis)',
            color: AppTheme.validatedGreen,
            values: [
              rightScores['overall']!,
              rightScores['aroma']!,
              rightScores['taste']!,
              rightScores['spice']!,
              rightScores['visual']!,
              rightScores['texture']!,
            ],
          ));
        }

        return MatykaFormSheet(
          title: 'Comparateur v${left.version} vs v${right.version}',
          subtitle: product.name,
          icon: Icons.compare_arrows_rounded,
          submitLabel: 'Fermer',
          submitIcon: Icons.check_rounded,
          onSubmit: () => Navigator.pop(ctx),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (versions.length > 2) ...[
                const MatykaSectionLabel('Choisir les versions à comparer'),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: left.id,
                        decoration: const InputDecoration(labelText: 'Version A'),
                        items: versions
                            .map((v) => DropdownMenuItem(value: v.id, child: Text('v${v.version}')))
                            .toList(),
                        onChanged: (id) async {
                          if (id == null) return;
                          final picked = versions.firstWhere((v) => v.id == id);
                          final scores = await db.getProductSensoryAverages(picked.id);
                          setSheetState(() {
                            left = picked;
                            leftScores = scores;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: right.id,
                        decoration: const InputDecoration(labelText: 'Version B'),
                        items: versions
                            .map((v) => DropdownMenuItem(value: v.id, child: Text('v${v.version}')))
                            .toList(),
                        onChanged: (id) async {
                          if (id == null) return;
                          final picked = versions.firstWhere((v) => v.id == id);
                          final scores = await db.getProductSensoryAverages(picked.id);
                          setSheetState(() {
                            right = picked;
                            rightScores = scores;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Radar sensoriel comparatif
              const MatykaSectionLabel('Comparaison sensorielle (Avis testeurs)'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: radarSeries.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              'Pas encore d\'avis testeurs enregistrés sur v${left.version} ou v${right.version}.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.brown.shade600),
                            ),
                          ),
                        )
                      : Center(child: SensoryRadarChart(series: radarSeries, size: 220)),
                ),
              ),
              const SizedBox(height: 16),

              // Notes d'itération & Coût
              if (right.iterationNotes != null && right.iterationNotes!.isNotEmpty) ...[
                MatykaSectionLabel('Motif de l\'évolution v${right.version}'),
                Card(
                  color: AppTheme.parchment.withValues(alpha: 0.7),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(right.iterationNotes!),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              const MatykaSectionLabel('Différence de formule (Ingrédients & %)'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      ...allNames.map((name) {
                        final l = leftMap[name];
                        final r = rightMap[name];
                        final lPct = l?.percentage ?? 0.0;
                        final rPct = r?.percentage ?? 0.0;
                        final delta = rPct - lPct;
                        final isAdded = l == null && r != null;
                        final isRemoved = l != null && r == null;

                        Color badgeColor = Colors.brown.shade500;
                        String deltaLabel = '0%';
                        if (isAdded) {
                          badgeColor = AppTheme.validatedGreen;
                          deltaLabel = '+AJOUT';
                        } else if (isRemoved) {
                          badgeColor = AppTheme.chiliRed;
                          deltaLabel = 'RETIRÉ';
                        } else if (delta.abs() >= 0.1) {
                          badgeColor = delta > 0 ? AppTheme.validatedGreen : AppTheme.chiliRed;
                          deltaLabel = '${delta > 0 ? "+" : ""}${delta.toStringAsFixed(1)}%';
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name,
                                        style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text(
                                      'v${left.version} : ${lPct.toStringAsFixed(1)}%  →  v${right.version} : ${rPct.toStringAsFixed(1)}%',
                                      style: TextStyle(
                                          fontSize: 12, color: Colors.brown.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  deltaLabel,
                                  style: TextStyle(
                                    color: badgeColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Évolution coût matière',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                            '${left.estimatedCost.toStringAsFixed(2)} → ${right.estimatedCost.toStringAsFixed(2)} '
                            '(${costDiff >= 0 ? "+" : ""}${costDiff.toStringAsFixed(2)})',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: costDiff <= 0 ? AppTheme.validatedGreen : AppTheme.chiliRed,
                            ),
                          ),
                        ],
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
