import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/offline/sync_manager.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../settings/config_sync_screen.dart';

class TesterHomeScreen extends ConsumerWidget {
  const TesterHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(myAssignmentsProvider);
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: Text('Espace Testeur — ${user?.fullName ?? ""}'),
        actions: [
          IconButton(
            tooltip: 'Configuration & Synchronisation',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConfigSyncScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: assignmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucun prototype transmis localement pour ce numéro.\n'
                  'Utilisez Configuration pour synchroniser avec le serveur si besoin.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (_, index) {
              final a = items[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text('${a.prototypeName} (v${a.prototypeVersion})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text('Code : ${a.accessCode} • Statut : ${a.status}'),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: a.totalSamples > 0 ? a.reviewedSamples / a.totalSamples : 0,
                        color: AppTheme.matykaGold,
                        backgroundColor: AppTheme.matykaGold.withValues(alpha: 0.15),
                      ),
                      const SizedBox(height: 4),
                      Text('${a.reviewedSamples} / ${a.totalSamples} échantillon(s) évalué(s)',
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TesterAssignmentDetailScreen(assignment: a),
                      ),
                    );
                    ref.invalidate(myAssignmentsProvider);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class TesterAssignmentDetailScreen extends ConsumerStatefulWidget {
  final AssignmentModel assignment;

  const TesterAssignmentDetailScreen({
    super.key,
    required this.assignment,
  });

  @override
  ConsumerState<TesterAssignmentDetailScreen> createState() =>
      _TesterAssignmentDetailScreenState();
}

class _TesterAssignmentDetailScreenState
    extends ConsumerState<TesterAssignmentDetailScreen> {
  late AssignmentModel _current;

  @override
  void initState() {
    super.initState();
    _current = widget.assignment;
  }

  Future<void> _reload() async {
    final refreshed =
        await ref.read(localDbProvider).getAssignmentByAccessCode(_current.accessCode);
    if (refreshed != null && mounted) {
      setState(() => _current = refreshed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_current.prototypeName} v${_current.prototypeVersion}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _current.blindTest
                        ? 'Test à l\'aveugle — Donnez votre ressenti sincère sur chaque échantillon.'
                        : 'Évaluez chaque produit ci-dessous pour affiner les recettes MATYKA.',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text('Testeur : ${_current.testerName} • Progression : ${_current.reviewedSamples}/${_current.totalSamples}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ..._current.samples.map(
            (sample) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor: sample.alreadyReviewed
                      ? AppTheme.validatedGreen.withValues(alpha: 0.16)
                      : AppTheme.matykaGold.withValues(alpha: 0.14),
                  child: Icon(
                    sample.alreadyReviewed ? Icons.check_rounded : Icons.restaurant_menu,
                    color: sample.alreadyReviewed ? AppTheme.validatedGreen : AppTheme.matykaGold,
                  ),
                ),
                title: Text(sample.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  sample.alreadyReviewed
                      ? 'Avis enregistré localement (appuyez pour modifier)'
                      : (sample.description ?? 'Appuyez pour donner votre avis'),
                ),
                trailing: FilledButton.tonal(
                  onPressed: () async {
                    final submitted = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => ReviewFormScreen(
                          assignmentId: _current.id,
                          sample: sample,
                        ),
                      ),
                    );
                    if (submitted == true) {
                      await _reload();
                    }
                  },
                  child: Text(sample.alreadyReviewed ? 'Modifier' : 'Évaluer'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReviewFormScreen extends ConsumerStatefulWidget {
  final String assignmentId;
  final SampleItemModel sample;

  const ReviewFormScreen({
    super.key,
    required this.assignmentId,
    required this.sample,
  });

  @override
  ConsumerState<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends ConsumerState<ReviewFormScreen> {
  int _overall = 4;
  int _aroma = 4;
  int _taste = 4;
  int _spice = 3;
  int _visual = 4;
  int _texture = 4;
  String _purchaseIntent = 'YES';

  final _strengthsCtrl = TextEditingController();
  final _weaknessesCtrl = TextEditingController();
  final _suggestionsCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _strengthsCtrl.dispose();
    _weaknessesCtrl.dispose();
    _suggestionsCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref.read(localDbProvider).submitReview(
            assignmentId: widget.assignmentId,
            prototypeProductId: widget.sample.prototypeProductId,
            overallRating: _overall,
            aromaRating: _aroma,
            tasteRating: _taste,
            spiceLevelRating: _spice,
            visualRating: _visual,
            textureRating: _texture,
            purchaseIntent: _purchaseIntent,
            strengths: _strengthsCtrl.text.trim(),
            weaknesses: _weaknessesCtrl.text.trim(),
            suggestions: _suggestionsCtrl.text.trim(),
            generalComment: _commentCtrl.text.trim(),
          );
      await ref.read(syncManagerProvider.notifier).refreshStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avis sauvegardé dans la base locale !')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Avis — ${widget.sample.displayName}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ratingSlider('Appréciation globale', _overall, (v) => setState(() => _overall = v)),
          _ratingSlider('Odeur / Arôme', _aroma, (v) => setState(() => _aroma = v)),
          _ratingSlider('Goût / Saveur', _taste, (v) => setState(() => _taste = v)),
          _ratingSlider('Niveau de piquant', _spice, (v) => setState(() => _spice = v)),
          _ratingSlider('Aspect visuel / Couleur', _visual, (v) => setState(() => _visual = v)),
          _ratingSlider('Texture / Granulométrie', _texture, (v) => setState(() => _texture = v)),
          const SizedBox(height: 12),
          const Text('Achèteriez-vous ce produit ?',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'YES', label: Text('Oui')),
              ButtonSegment(value: 'MAYBE', label: Text('Peut-être')),
              ButtonSegment(value: 'NO', label: Text('Non')),
            ],
            selected: {_purchaseIntent},
            onSelectionChanged: (s) => setState(() => _purchaseIntent = s.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _strengthsCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Ce que vous avez aimé (points forts)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weaknessesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Ce qui peut être amélioré (points faibles)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _suggestionsCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Suggestions pour une version v2'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Commentaire libre'),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: const Icon(Icons.save_outlined),
            label: Text(_submitting ? 'Sauvegarde...' : 'Enregistrer mon avis'),
          ),
        ],
      ),
    );
  }

  Widget _ratingSlider(String label, int value, ValueChanged<int> onChanged) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('$value / 5',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AppTheme.matykaGold)),
              ],
            ),
            Slider(
              value: value.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              activeColor: AppTheme.matykaGold,
              onChanged: (v) => onChanged(v.round()),
            ),
          ],
        ),
      ),
    );
  }
}
