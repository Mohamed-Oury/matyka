import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/matyka_form_sheet.dart';

String buildTesterInvitationMessage(AssignmentModel a) {
  final sampleList = a.samples.map((s) => '• ${s.displayName}').join('\n');
  return 'Bonjour ${a.testerName},\n\n'
      'MATYKA Épices vous invite à évaluer le prototype :\n'
      '« ${a.prototypeName} (v${a.prototypeVersion}) »\n\n'
      'Échantillons à tester :\n$sampleList\n\n'
      'Votre code personnel d\'accès : ${a.accessCode}\n'
      'Ouvrez l\'application MATYKA Épices puis saisissez ce code dans « Accès testeur par code ».\n\n'
      'Merci pour votre retour précieux !';
}

Future<void> shareViaWhatsApp(BuildContext context, AssignmentModel a) async {
  final message = buildTesterInvitationMessage(a);
  final cleanPhone = a.testerPhone.replaceAll(RegExp(r'[^0-9+]'), '').replaceFirst('+', '');
  final uri = Uri.parse(
    cleanPhone.isNotEmpty
        ? 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}'
        : 'https://wa.me/?text=${Uri.encodeComponent(message)}',
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    await Share.share(message, subject: 'Invitation test MATYKA — ${a.accessCode}');
  }
}

/// Bottom Sheet QR Code & Étiquette Échantillon + Partage WhatsApp / SMS.
Future<void> showTesterQrShareSheet(BuildContext context, AssignmentModel a) async {
  final message = buildTesterInvitationMessage(a);

  await showMatykaFormSheet<void>(
    context: context,
    builder: (ctx) => MatykaFormSheet(
      title: 'QR Code & Partage Testeur',
      subtitle: '${a.testerName} • ${a.testerPhone}',
      icon: Icons.qr_code_2_rounded,
      accentColor: AppTheme.matykaGold,
      submitLabel: 'Envoyer sur WhatsApp',
      submitIcon: Icons.chat_rounded,
      onSubmit: () => shareViaWhatsApp(ctx, a),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppTheme.matykaGold, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    'MATYKA ÉPICES — ÉTIQUETTE TEST',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: AppTheme.matykaGold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${a.prototypeName} (v${a.prototypeVersion})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  QrImageView(
                    data: a.accessCode,
                    version: QrVersions.auto,
                    size: 190,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: AppTheme.espresso,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppTheme.espresso,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.parchment,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      a.accessCode,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: AppTheme.espresso,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: a.samples
                        .map((s) => Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(s.displayName, style: const TextStyle(fontSize: 11.5)),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copier le code'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: a.accessCode));
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Code ${a.accessCode} copié !')),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text('Partager (SMS/...)'),
                  onPressed: () => Share.share(
                    message,
                    subject: 'Invitation test MATYKA — ${a.accessCode}',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
