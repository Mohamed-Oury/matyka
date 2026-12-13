import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Modale Bottom Sheet pleine largeur aux couleurs MATYKA Épices.
/// Remplace les AlertDialog étroits par une expérience mobile moderne et aérée.
Future<T?> showMatykaFormSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}

class MatykaFormSheet extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final Widget child;
  final String submitLabel;
  final IconData submitIcon;
  final VoidCallback? onSubmit;
  final VoidCallback? onCancel;

  const MatykaFormSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.accentColor = AppTheme.matykaGold,
    required this.child,
    required this.submitLabel,
    this.submitIcon = Icons.check_rounded,
    required this.onSubmit,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          // Poignée de glissement
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: AppTheme.matykaGold.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          // En-tête stylisé
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.espresso,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.espresso.withValues(alpha: 0.68),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer',
                  onPressed: onCancel ?? () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded,
                      color: AppTheme.espresso.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppTheme.matykaGold.withValues(alpha: 0.18)),

          // Contenu scrollable avec gestion du clavier
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
              child: child,
            ),
          ),

          // Barre d'actions fixe en bas
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: AppTheme.parchment,
              border: Border(
                top: BorderSide(color: AppTheme.matykaGold.withValues(alpha: 0.18)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.espresso,
                        side: BorderSide(color: AppTheme.matykaGold.withValues(alpha: 0.45)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: onCancel ?? () => Navigator.of(context).pop(),
                      child: const Text('Annuler',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: onSubmit,
                      icon: Icon(submitIcon, size: 19),
                      label: Text(
                        submitLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MatykaSectionLabel extends StatelessWidget {
  final String text;
  const MatykaSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: AppTheme.matykaGold.withValues(alpha: 0.92),
        ),
      ),
    );
  }
}
