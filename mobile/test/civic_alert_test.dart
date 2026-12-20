import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/models/law.dart';
import 'package:mobile/screens/law_detail_screen.dart';
import 'package:mobile/screens/login_screen.dart';
import 'package:mobile/screens/privacy_screen.dart';
import 'package:mobile/screens/saved_laws_screen.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/widgets/civic_alert.dart';
import 'package:mobile/widgets/civic_components.dart';
import 'support/design_fixtures.dart';

void main() {
  const detail = LawDetailScreen(
    law: Law(
      id: '1',
      title: 'Accès aux soins',
      description: 'Résumé',
      category: 'Santé',
      status: 'pending',
    ),
  );
  Future<void> tap(WidgetTester t, String label) async {
    final button = find.text(label);
    await t.ensureVisible(button);
    await t.tap(button);
    await t.pumpAndSettle();
  }

  testWidgets(
    'Lecture libre et demande de connexion centrée pour les actions privées',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final fixture = DesignFixtures();
      ApiService.setHttpClient(fixture.client);
      await t.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: detail));
      await t.pumpAndSettle();
      expect(find.byType(CivicAlert), findsNothing);
      for (final action in ['Favoris', 'Archiver', 'Voter Pour']) {
        await tap(t, action);
        expect(find.text('Connexion requise'), findsOneWidget);
        expect(find.byType(CivicWordmark), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          t.getCenter(find.byType(SingleChildScrollView).last),
          t.getCenter(find.byType(Scaffold)),
        );
        await tap(t, 'Plus tard');
        expect(find.byType(CivicAlert), findsNothing);
      }
      expect(fixture.requests, isEmpty);
      await tap(t, 'Favoris');
      await tap(t, 'Se connecter');
      expect(find.byType(LoginScreen), findsOneWidget);
      await t.enterText(
        find.byType(TextFormField).first,
        'camille@example.test',
      );
      await t.enterText(find.byType(TextFormField).last, 'secret-pass');
      final submit = find.widgetWithText(CivicButton, 'Se connecter');
      await t.ensureVisible(submit);
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(find.byType(LawDetailScreen), findsOneWidget);
      expect(find.text('Vous êtes connecté.'), findsOneWidget);
      expect(fixture.requests.where((r) => r.method == 'PATCH'), isEmpty);
      await t.pump(const Duration(seconds: 3));
      await t.pump();
      expect(find.text('Vous êtes connecté.'), findsNothing);
    },
  );

  testWidgets(
    'Une session expirée pendant le vote ouvre une seule invitation',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({'access_token': 'expired'});
      ApiService.setHttpClient(
        MockClient(
          (r) async =>
              http.Response('{"opinions":true}', r.method == 'PUT' ? 401 : 200),
        ),
      );
      await t.pumpWidget(const MaterialApp(home: detail));
      await t.pumpAndSettle();
      await tap(t, 'Voter Pour');
      expect(find.text('Connexion requise'), findsOneWidget);
      expect(find.text('Votre avis a été enregistré.'), findsNothing);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(CivicAlert), findsNothing);
      expect(find.byType(LawDetailScreen), findsOneWidget);
    },
  );

  for (final page in [
    const SavedLawsScreen(),
    const PrivacyScreen(admin: false),
  ]) {
    testWidgets('La session expirée ferme la page privée ${page.runtimeType}', (
      t,
    ) async {
      FlutterSecureStorage.setMockInitialValues({'access_token': 'expired'});
      ApiService.setHttpClient(
        MockClient((r) async => http.Response('{}', 401)),
      );
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => page)),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
      );
      await tap(t, 'Ouvrir');
      expect(find.byType(page.runtimeType), findsNothing);
      expect(find.text('Connexion requise'), findsOneWidget);
      await tap(t, 'Se connecter');
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  }

  testWidgets('Une erreur de sauvegarde reste distincte de la connexion', (
    t,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'token'});
    ApiService.setHttpClient(
      MockClient(
        (r) async => http.Response('{}', r.method == 'PATCH' ? 500 : 200),
      ),
    );
    await t.pumpWidget(const MaterialApp(home: detail));
    await t.pumpAndSettle();
    await tap(t, 'Archiver');
    expect(find.text('Action impossible'), findsOneWidget);
    expect(find.text('Se connecter'), findsNothing);
    await tap(t, 'Fermer');
    expect(find.text('Archiver'), findsOneWidget);
  });

  testWidgets(
    'La confirmation reste accessible en grand texte sur petit écran',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 540);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      bool? accepted;
      await t.pumpWidget(
        MaterialApp(
          builder: (_, child) => MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 540),
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    accepted = await consentToOpinions(context),
                child: const Text('Avis'),
              ),
            ),
          ),
        ),
      );
      await tap(t, 'Avis');
      expect(t.takeException(), isNull);
      await tap(t, 'Annuler');
      expect(accepted, isFalse);
    },
  );
}
