import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../tester/tester_home_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isRegisterMode = false;
  String _selectedRole = 'CREATOR';

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _loadingCode = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = _phoneCtrl.text.trim();
    final pass = _passCtrl.text;
    if (phone.isEmpty || pass.isEmpty) return;

    if (_isRegisterMode) {
      if (_nameCtrl.text.trim().isEmpty) return;
      await ref.read(authProvider.notifier).registerLocal(
            fullName: _nameCtrl.text.trim(),
            phone: phone,
            password: pass,
            role: _selectedRole,
          );
    } else {
      await ref.read(authProvider.notifier).loginLocal(
            phone: phone,
            password: pass,
          );
    }
  }

  Future<void> _openByAccessCode() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _loadingCode = true);
    try {
      final db = ref.read(localDbProvider);
      final assignment = await db.getAssignmentByAccessCode(code);
      if (!mounted) return;
      if (assignment == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Code introuvable dans la base locale.')),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TesterAssignmentDetailScreen(assignment: assignment),
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingCode = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipOval(
                      child: Container(
                        color: AppTheme.parchment,
                        padding: const EdgeInsets.all(6),
                        child: Image.asset(
                          'assets/images/matyka_logo.png',
                          height: 140,
                          width: 140,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'MATYKA Épices',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.matykaGold,
                          letterSpacing: 1.2,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Saveurs authentiques • Mode local',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.espresso.withValues(alpha: 0.78),
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('Connexion')),
                              ButtonSegment(value: true, label: Text('Créer un compte')),
                            ],
                            selected: {_isRegisterMode},
                            onSelectionChanged: (s) =>
                                setState(() => _isRegisterMode = s.first),
                          ),
                          const SizedBox(height: 16),
                          if (_isRegisterMode) ...[
                            TextField(
                              controller: _nameCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Nom complet',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Numéro de téléphone',
                              hintText: 'Ex: 0700000000',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Mot de passe',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                          if (_isRegisterMode) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: _selectedRole,
                              decoration: const InputDecoration(
                                labelText: 'Profil',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'CREATOR', child: Text('Créateur / M. Maty')),
                                DropdownMenuItem(
                                    value: 'SUPERVISOR', child: Text('Superviseur')),
                                DropdownMenuItem(value: 'TESTER', child: Text('Testeur')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _selectedRole = v ?? 'CREATOR'),
                            ),
                          ],
                          if (auth.error != null) ...[
                            const SizedBox(height: 12),
                            Text(auth.error!,
                                style: const TextStyle(color: Colors.red, fontSize: 13)),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: auth.loading ? null : _submit,
                            child: auth.loading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(_isRegisterMode
                                    ? 'Créer mon compte local'
                                    : 'Se connecter'),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Toutes vos données sont sauvegardées localement sur l\'appareil. '
                            'Vous pourrez synchroniser avec le serveur dans Configuration.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.espresso.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Accès testeur par code',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _codeCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    hintText: 'Code MTY-XXXXXX',
                                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              FilledButton.tonal(
                                onPressed: _loadingCode ? null : _openByAccessCode,
                                child: _loadingCode
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Text('Ouvrir'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
