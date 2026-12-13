import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';
import 'prototype_detail_screen.dart';

class PrototypesScreen extends ConsumerWidget {
  const PrototypesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prototypesAsync = ref.watch(prototypesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('3. Prototypes & Tests'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(prototypesProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreatePrototypeSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau prototype'),
      ),
      body: prototypesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (prototypes) {
          if (prototypes.isEmpty) {
            return const Center(child: Text('Aucun prototype créé.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
            itemCount: prototypes.length,
            itemBuilder: (_, index) {
              final proto = prototypes[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PrototypeDetailScreen(prototypeId: proto.id),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                proto.name,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                            ),
                            _chip('v${proto.version}', AppTheme.saffron),
                            const SizedBox(width: 6),
                            _chip(proto.status, AppTheme.paprika),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${proto.code} • ${proto.products.length} produit(s) • '
                          '${proto.assignmentCount} testeur(s)'
                          '${proto.blindTest ? " • Test à l'aveugle" : ""}',
                          style: TextStyle(fontSize: 12.5, color: Colors.brown.shade600),
                        ),
                        if (proto.objective != null && proto.objective!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(proto.objective!, style: const TextStyle(fontSize: 13)),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: proto.products
                              .map((pp) => Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      '${pp.sampleLabel} : ${pp.productName} v${pp.productVersion}',
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }

  Future<void> _openCreatePrototypeSheet(BuildContext context, WidgetRef ref) async {
    final products = await ref.read(productsProvider.future);
    if (!context.mounted) return;
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Créez d\'abord au moins un produit.')),
      );
      return;
    }

    final nameCtrl = TextEditingController();
    final objCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool blindTest = false;
    final selectedProductIds = <String>{};

    final saved = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => MatykaFormSheet(
          title: 'Nouveau prototype',
          subtitle: 'Assemblez un lot de produits à faire évaluer',
          icon: Icons.layers_rounded,
          submitLabel: 'Créer le prototype',
          onSubmit: () async {
            if (nameCtrl.text.trim().isEmpty || selectedProductIds.isEmpty) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(
                    content: Text('Indiquez un nom et sélectionnez au moins 1 produit.')),
              );
              return;
            }
            try {
              await ref.read(localDbProvider).createPrototype(
                    name: nameCtrl.text.trim(),
                    objective: objCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    blindTest: blindTest,
                    productIds: selectedProductIds.toList(),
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
              const MatykaSectionLabel('Détails du lot'),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nom du prototype *',
                  hintText: 'Ex: Gamme Grillades — Lot 1',
                  prefixIcon: Icon(Icons.layers_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: objCtrl,
                decoration: const InputDecoration(
                  labelText: 'Objectif du test',
                  hintText: 'Ex: Comparer le niveau de piquant',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                color: AppTheme.parchment.withValues(alpha: 0.65),
                child: SwitchListTile(
                  activeColor: AppTheme.matykaGold,
                  title: const Text('Test à l\'aveugle',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Les testeurs verront Échantillon A, B...'),
                  value: blindTest,
                  onChanged: (v) => setSheetState(() => blindTest = v),
                ),
              ),
              const SizedBox(height: 16),
              MatykaSectionLabel('Produits inclus (${selectedProductIds.length}) *'),
              ...products.map(
                (p) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: selectedProductIds.contains(p.id)
                      ? AppTheme.parchment.withValues(alpha: 0.55)
                      : Colors.white,
                  child: CheckboxListTile(
                    activeColor: AppTheme.matykaGold,
                    value: selectedProductIds.contains(p.id),
                    title: Text('${p.name} (v${p.version})',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${p.code} • ${p.status}'),
                    onChanged: (checked) {
                      setSheetState(() {
                        if (checked == true) {
                          selectedProductIds.add(p.id);
                        } else {
                          selectedProductIds.remove(p.id);
                        }
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) {
      ref.invalidate(prototypesProvider);
      ref.invalidate(productsProvider);
    }
  }
}
