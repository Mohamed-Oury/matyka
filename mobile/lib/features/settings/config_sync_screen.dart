import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';

/// Page dédiée Configuration & Synchronisation manuelle.
/// Aucune donnée n'est envoyée au serveur tant que l'utilisateur ne clique pas sur « Synchroniser ».
class ConfigSyncScreen extends ConsumerStatefulWidget {
  const ConfigSyncScreen({super.key});

  @override
  ConsumerState<ConfigSyncScreen> createState() => _ConfigSyncScreenState();
}

class _ConfigSyncScreenState extends ConsumerState<ConfigSyncScreen> {
  late final TextEditingController _serverCtrl;

  @override
  void initState() {
    super.initState();
    _serverCtrl = TextEditingController(text: ref.read(apiClientProvider).currentBaseUrl);
    Future.microtask(() => ref.read(syncManagerProvider.notifier).refreshStatus());
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveServerUrl() async {
    final url = _serverCtrl.text.trim();
    if (url.isEmpty) return;
    await ref.read(apiClientProvider).updateBaseUrl(url);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('URL serveur enregistrée : $url')),
    );
  }

  Future<void> _triggerManualSync() async {
    await _saveServerUrl();
    await ref.read(syncManagerProvider.notifier).synchronizeNow();
    ref.invalidate(pendingSyncQueueProvider);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final sync = ref.watch(syncManagerProvider);
    final queueAsync = ref.watch(pendingSyncQueueProvider);
    final testersAsync = ref.watch(testersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration & Sync'),
        actions: [
          IconButton(
            tooltip: 'Déconnexion locale',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: user != null && user.isCreator
          ? FloatingActionButton.extended(
              onPressed: () => _openAddTesterDialog(context),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Ajouter un testeur'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
        children: [
          // 1. Compte local
          if (user != null)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.parchment,
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/matyka_logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                title: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${user.phone} • ${user.role}\n'
                    '${sync.accountSynced ? "Compte synchronisé sur le serveur" : "Compte local uniquement (sera créé au clic sur Synchroniser)"}'),
              ),
            ),
          const SizedBox(height: 12),

          // 2. Configuration Serveur + Bouton Synchroniser (strictement manuel)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cloud_sync_outlined, color: AppTheme.matykaGold),
                      SizedBox(width: 8),
                      Text(
                        'Serveur & Synchronisation manuelle',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Par défaut tout reste en local (SQLite). Cliquez sur Synchroniser pour '
                    'créer votre compte sur le serveur et transférer vos données.',
                    style: TextStyle(fontSize: 12.5, color: Colors.brown.shade600),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _serverCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Adresse du serveur Spring Boot',
                      hintText: 'http://192.168.1.20:8080/api/v1',
                      prefixIcon: Icon(Icons.dns_outlined),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Enregistrer l\'adresse'),
                      onPressed: _saveServerUrl,
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Données en attente de transfert :',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      Chip(
                        label: Text(
                          '${sync.pendingCount}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, color: AppTheme.paprika),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  if (sync.lastSyncedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Dernière synchro : ${sync.lastSyncedAt!.replaceFirst('T', ' ').substring(0, 19)}',
                      style: TextStyle(fontSize: 12, color: Colors.brown.shade600),
                    ),
                  ],
                  if (sync.statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.validatedGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        sync.statusMessage!,
                        style: const TextStyle(
                            color: AppTheme.validatedGreen, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (sync.errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.chiliRed.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        sync.errorMessage!,
                        style: const TextStyle(
                            color: AppTheme.chiliRed, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: sync.isSyncing ? null : _triggerManualSync,
                    icon: sync.isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      sync.isSyncing
                          ? 'Synchronisation en cours...'
                          : 'Synchroniser maintenant avec le serveur',
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Aperçu de la file locale en attente
          queueAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (items) {
              if (items.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Éléments locaux prêts à être transférés',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        ...items.take(10).map(
                              (op) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.schedule,
                                        size: 15, color: AppTheme.matykaGold),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(op.label, style: const TextStyle(fontSize: 13)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        if (items.length > 10)
                          Text('... et ${items.length - 10} autre(s)',
                              style: TextStyle(fontSize: 12, color: Colors.brown.shade600)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // 4. Annuaire local des testeurs (pour M. Maty / Créateur)
          if (user != null && user.isCreator) ...[
            const SizedBox(height: 18),
            const Text('Annuaire des testeurs (local)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            testersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(e.toString()),
              data: (testers) {
                if (testers.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Aucun testeur enregistré. Ajoutez vos testeurs par numéro.'),
                    ),
                  );
                }
                return Column(
                  children: testers
                      .map((t) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(Icons.person_outline, color: AppTheme.matykaGold),
                              title: Text(t.fullName,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(t.phone),
                            ),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openAddTesterDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    final created = await showMatykaFormSheet<bool>(
      context: context,
      builder: (ctx) => MatykaFormSheet(
        title: 'Nouveau testeur',
        subtitle: 'Enregistrez un testeur par son numéro de téléphone',
        icon: Icons.person_add_alt_1_rounded,
        submitLabel: 'Enregistrer',
        onSubmit: () async {
          if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
            ScaffoldMessenger.of(ctx).showSnackBar(
              const SnackBar(content: Text('Renseignez le nom et le numéro de téléphone.')),
            );
            return;
          }
          await ref.read(localDbProvider).createTester(
                fullName: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
              );
          await ref.read(syncManagerProvider.notifier).refreshStatus();
          if (ctx.mounted) Navigator.pop(ctx, true);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MatykaSectionLabel('Coordonnées du testeur'),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nom complet *',
                hintText: 'Ex: Awa Koné',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Numéro de téléphone *',
                hintText: 'Ex: 0700000000',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
          ],
        ),
      ),
    );

    if (created == true) {
      ref.invalidate(testersProvider);
      ref.invalidate(pendingSyncQueueProvider);
    }
  }
}
