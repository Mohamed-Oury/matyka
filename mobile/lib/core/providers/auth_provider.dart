import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../db/local_database.dart';
import '../models/models.dart';

final localDbProvider = Provider<LocalDatabase>((ref) => LocalDatabase());
final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

class AuthState {
  final bool loading;
  final UserModel? user;
  final String? error;

  const AuthState({
    this.loading = false,
    this.user,
    this.error,
  });

  bool get isAuthenticated => user != null;
}

/// Authentification 100% locale dans SQLite (numéro de téléphone + mot de passe).
/// Aucun appel serveur n'est effectué tant que l'utilisateur ne clique pas sur Synchroniser.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    _restoreLocalSession();
    return const AuthState(loading: true);
  }

  Future<void> _restoreLocalSession() async {
    try {
      final db = ref.read(localDbProvider);
      await ref.read(apiClientProvider).initBaseUrl();
      final user = await db.getCurrentUser();
      state = AuthState(user: user);
    } catch (_) {
      state = const AuthState();
    }
  }

  Future<bool> loginLocal({
    required String phone,
    required String password,
  }) async {
    state = const AuthState(loading: true);
    try {
      final db = ref.read(localDbProvider);
      final user = await db.loginLocalUser(phone: phone, password: password);
      state = AuthState(user: user);
      return true;
    } catch (e) {
      state = AuthState(error: e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  Future<bool> registerLocal({
    required String fullName,
    required String phone,
    required String password,
    String role = 'CREATOR',
  }) async {
    state = const AuthState(loading: true);
    try {
      final db = ref.read(localDbProvider);
      final user = await db.registerLocalUser(
        fullName: fullName,
        phone: phone,
        password: password,
        role: role,
      );
      state = AuthState(user: user);
      return true;
    } catch (e) {
      state = AuthState(error: e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(localDbProvider).logoutLocal();
    ref.read(apiClientProvider).setToken(null);
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
