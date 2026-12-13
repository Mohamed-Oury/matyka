import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../db/local_database.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/data_providers.dart';

class ManualSyncState {
  final bool isSyncing;
  final bool accountSynced;
  final int pendingCount;
  final String? lastSyncedAt;
  final String? statusMessage;
  final String? errorMessage;

  const ManualSyncState({
    this.isSyncing = false,
    this.accountSynced = false,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.statusMessage,
    this.errorMessage,
  });

  ManualSyncState copyWith({
    bool? isSyncing,
    bool? accountSynced,
    int? pendingCount,
    String? lastSyncedAt,
    String? statusMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return ManualSyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      accountSynced: accountSynced ?? this.accountSynced,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      statusMessage: clearMessages ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Synchronisation STRICTEMENT MANUELLE déclenchée uniquement lorsque l'utilisateur
/// clique sur « Synchroniser » dans la page Configuration.
class SyncManager extends Notifier<ManualSyncState> {
  @override
  ManualSyncState build() {
    refreshStatus();
    return const ManualSyncState();
  }

  Future<void> refreshStatus() async {
    try {
      final db = ref.read(localDbProvider);
      final queue = await db.getSyncQueue();
      final last = await db.getSetting('last_synced_at');
      final acct = await db.getCurrentAccountForSync();
      state = state.copyWith(
        pendingCount: queue.length,
        lastSyncedAt: last,
        accountSynced: acct?.accountSynced ?? false,
      );
    } catch (_) {}
  }

  /// Exécuté uniquement sur clic utilisateur dans Configuration :
  /// 1. Crée (ou connecte) le compte local sur le serveur Spring Boot (/auth/sync-account)
  /// 2. Transfère toute la file SQLite locale (ingrédients, produits, v2, Produits OK, prototypes, testeurs, avis)
  /// 3. Recharge les données consolidées depuis PostgreSQL vers SQLite.
  Future<bool> synchronizeNow() async {
    if (state.isSyncing) return false;
    final db = ref.read(localDbProvider);
    final api = ref.read(apiClientProvider);
    await api.initBaseUrl();

    state = state.copyWith(
      isSyncing: true,
      clearMessages: true,
    );

    try {
      // 1. Créer ou connecter le compte sur le serveur
      final creds = await db.getCurrentAccountForSync();
      if (creds == null) {
        throw Exception('Aucun compte local connecté.');
      }
      if (creds.syncPassword.isEmpty) {
        throw Exception(
            'Reconnectez-vous localement avec votre mot de passe avant de synchroniser le compte.');
      }

      final authRes = await api.dio.post('/auth/sync-account', data: {
        'fullName': creds.user.fullName,
        'phone': creds.user.phone,
        'password': creds.syncPassword,
        'role': creds.user.role,
      });

      final authData = Map<String, dynamic>.from(authRes.data as Map);
      final token = authData['token'] as String;
      final serverUser = Map<String, dynamic>.from(authData['user'] as Map);
      final accountCreated = authData['created'] as bool? ?? false;

      api.setToken(token);
      await db.setSetting('jwt_token', token);
      await db.markCurrentAccountSynced(
        serverUser['id'] as String,
        serverUser['role'] as String,
      );

      // 2. Transférer toutes les opérations locales en file d'attente (FIFO)
      final queue = await db.getSyncQueue();
      final idReplacements = <String, String>{};
      final remaining = <SyncQueueItem>[];
      int pushedCount = 0;

      for (final op in queue) {
        final resolved = _rewriteOp(op, idReplacements);
        try {
          final res = await _dispatch(api, resolved);
          pushedCount++;
          if (resolved.tempId != null &&
              res.data is Map &&
              (res.data as Map)['id'] != null) {
            idReplacements[resolved.tempId!] = (res.data as Map)['id'].toString();
          }
        } catch (e) {
          remaining.add(resolved);
          rethrow;
        }
      }

      await db.replaceSyncQueue(remaining);

      // 3. Si tout est transféré et que l'utilisateur est créateur ou superviseur, rafraîchir le snapshot depuis le serveur
      if (remaining.isEmpty && (creds.user.isCreator || creds.user.isSupervisor)) {
        final ingRes = await api.dio.get('/ingredients');
        final prdRes = await api.dio.get('/products');
        final prtRes = await api.dio.get('/prototypes');
        final tstRes = await api.dio.get('/testers');

        final ingredients = (ingRes.data as List)
            .map((e) => IngredientModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final products = (prdRes.data as List)
            .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final prototypes = (prtRes.data as List)
            .map((e) => PrototypeModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final testers = (tstRes.data as List)
            .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        final assignmentsByProto = <String, List<AssignmentModel>>{};
        final analyticsByProto = <String, PrototypeAnalyticsModel>{};
        for (final proto in prototypes) {
          final aRes = await api.dio.get('/prototypes/${proto.id}/assignments');
          assignmentsByProto[proto.id] = (aRes.data as List)
              .map((e) => AssignmentModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
          final anRes = await api.dio.get('/prototypes/${proto.id}/analytics');
          analyticsByProto[proto.id] =
              PrototypeAnalyticsModel.fromJson(Map<String, dynamic>.from(anRes.data as Map));
        }

        await db.importServerSnapshot(
          ingredients: ingredients,
          products: products,
          prototypes: prototypes,
          testers: testers,
          assignmentsByPrototype: assignmentsByProto,
          analyticsByPrototype: analyticsByProto,
        );
      }

      final nowIso = DateTime.now().toIso8601String();
      await db.setSetting('last_synced_at', nowIso);
      _invalidateAllLocalProviders();

      state = state.copyWith(
        isSyncing: false,
        accountSynced: true,
        pendingCount: remaining.length,
        lastSyncedAt: nowIso,
        statusMessage: accountCreated
            ? 'Compte créé sur le serveur et $pushedCount donnée(s) synchronisée(s) !'
            : 'Synchronisation réussie : $pushedCount donnée(s) transférée(s) vers le serveur.',
      );
      return true;
    } catch (e) {
      await refreshStatus();
      state = state.copyWith(
        isSyncing: false,
        errorMessage: ApiClient.formatError(e),
      );
      return false;
    }
  }

  SyncQueueItem _rewriteOp(SyncQueueItem op, Map<String, String> replacements) {
    if (replacements.isEmpty) return op;
    String path = op.path;
    String? bodyStr = op.body != null ? jsonEncode(op.body) : null;
    for (final entry in replacements.entries) {
      path = path.replaceAll(entry.key, entry.value);
      if (bodyStr != null) {
        bodyStr = bodyStr.replaceAll(entry.key, entry.value);
      }
    }
    return SyncQueueItem(
      id: op.id,
      method: op.method,
      path: path,
      body: bodyStr != null ? Map<String, dynamic>.from(jsonDecode(bodyStr) as Map) : null,
      label: op.label,
      tempId: op.tempId,
      createdAt: op.createdAt,
    );
  }

  Future<Response<dynamic>> _dispatch(ApiClient api, SyncQueueItem op) {
    switch (op.method.toUpperCase()) {
      case 'POST':
        return api.dio.post(op.path, data: op.body);
      case 'PUT':
        return api.dio.put(op.path, data: op.body);
      case 'PATCH':
        return api.dio.patch(op.path, data: op.body);
      case 'DELETE':
        return api.dio.delete(op.path, data: op.body);
      default:
        return api.dio.post(op.path, data: op.body);
    }
  }

  void _invalidateAllLocalProviders() {
    ref.invalidate(ingredientsProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(validatedProductsProvider);
    ref.invalidate(prototypesProvider);
    ref.invalidate(testersProvider);
    ref.invalidate(myAssignmentsProvider);
    ref.invalidate(allReviewsProvider);
    ref.invalidate(pendingSyncQueueProvider);
  }
}

final syncManagerProvider =
    NotifierProvider<SyncManager, ManualSyncState>(SyncManager.new);
