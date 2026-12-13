import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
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
        onPressed: () => _openCreatePrototypeDialog(context, ref),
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

  Future<void> _openCreatePrototypeDialog(BuildContext context, WidgetRef ref) async {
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

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Créer un prototype'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nom du prototype *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: objCtrl,
                    decoration: const InputDecoration(labelText: 'Objectif du test'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Test à l\'aveugle (Échantillon A, B...)'),
                    value: blindTest,
                    onChanged: (v) => setDialogState(() => blindTest = v),
                  ),
                  const Divider(),
                  const Text('Sélectionner les produits à inclure *',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  ...products.map(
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
                if (nameCtrl.text.trim().isEmpty || selectedProductIds.isEmpty) return;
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
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      ref.invalidate(prototypesProvider);
      ref.invalidate(productsProvider);
    }
  }
}
