import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/civic_alert.dart';
import '../widgets/civic_components.dart';
import 'login_screen.dart';

/// Show only for a user-initiated action, never for optional background reads.
Future<void> requestSignIn(BuildContext context, String message) async {
  if (ModalRoute.isCurrentOf(context) == false) return;
  final signIn = await CivicAlert.show(
    context,
    title: 'Connexion requise',
    message: message,
    icon: Icons.lock_outline_rounded,
    action: 'Se connecter',
    cancel: 'Plus tard',
  );
  if (!signIn || !context.mounted) return;
  await Navigator.of(
    context,
  ).push(CivicPageRoute(context: context, builder: (_) => const LoginScreen()));
}

/// Leave the previous account's private screens before offering a new session.
bool handlePrivateAccess(BuildContext context, ApiResponse response) {
  if (response.statusCode != 401) return false;
  final navigator = Navigator.of(context);
  final route = ModalRoute.of(context);
  if (route != null && route.isCurrent && !route.isFirst) {
    navigator.pop();
  }
  requestSignIn(
    navigator.overlay!.context,
    'Connectez-vous à nouveau pour accéder à votre espace personnel.',
  );
  return true;
}
