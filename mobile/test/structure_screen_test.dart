import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/structure_content.dart';
import 'package:mobile/screens/structure_screen.dart';
import 'package:mobile/theme/app_theme.dart';

import 'support/atlas_assets.dart';

Widget _structure() =>
    DefaultAssetBundle(bundle: AtlasAssets(), child: const StructureScreen());

void main() {
  test('each country has five sourced questions with one valid answer', () {
    for (final country in structureCountries) {
      expect(country.quizzes, hasLength(5), reason: country.name);
      final sourceUrls = country.sources.map((source) => source.url).toSet();
      for (final quiz in country.quizzes) {
        expect(quiz.answers.length, greaterThanOrEqualTo(3));
        expect(quiz.correct, inInclusiveRange(0, quiz.answers.length - 1));
        expect(quiz.explanation, isNotEmpty);
        expect(sourceUrls, contains(quiz.sourceUrl));
        expect(Uri.parse(quiz.sourceUrl).scheme, 'https');
      }
    }
  });

  testWidgets(
    'structure fits a 320 px screen with enlarged text and reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: _structure(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lexique + quiz'));
      await tester.tap(find.text('Lexique + quiz'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Qui vote les lois en France ?'));
      await tester.ensureVisible(find.text('Le Président seul'));
      await tester.tap(find.text('Le Président seul'));
      await tester.pumpAndSettle();
      expect(
        find.text('Pas tout à fait. La bonne réponse est en vert.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Question suivante'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('country, law journey and quiz update without layout errors', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: _structure()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Qui décide en France ?'), findsOneWidget);

    await tester.tap(find.text('États-Unis').first);
    await tester.pumpAndSettle();
    expect(find.text('Qui décide aux États-Unis ?'), findsOneWidget);

    await tester.ensureVisible(find.text('Une loi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Une loi'));
    await tester.pumpAndSettle();
    expect(find.text('Le voyage d’une loi'), findsOneWidget);
    await tester.ensureVisible(find.text('Deuxième chambre').first);
    await tester.tap(find.text('Deuxième chambre').first);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Même texte dans les deux chambres'),
      findsWidgets,
    );

    await tester.ensureVisible(find.text('Lexique + quiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lexique + quiz'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Quelles institutions forment le Congrès ?'),
    );
    expect(
      find.text('Quelles institutions forment le Congrès ?'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Territoires'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Territoires'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Comté').first);
    await tester.tap(find.text('Comté').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('comtés du Colorado'), findsOneWidget);
    await tester.ensureVisible(find.text('Ville').first);
    await tester.tap(find.text('Ville').first);
    await tester.pumpAndSettle();
    final denver = find.byKey(const ValueKey('us-city'));
    await tester.ensureVisible(denver);
    await tester.pumpAndSettle();
    await tester.tap(denver);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Fermer la carte'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('five answers produce a score, restart, and reset by country', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: _structure()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lexique + quiz'));
    await tester.tap(find.text('Lexique + quiz'));
    await tester.pumpAndSettle();

    final questions = structureCountries.first.quizzes;
    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      await tester.ensureVisible(find.text(question.question));
      expect(find.text('QUESTION ${i + 1} / 5'), findsOneWidget);
      await tester.ensureVisible(find.text(question.answers[question.correct]));
      await tester.tap(find.text(question.answers[question.correct]));
      await tester.pumpAndSettle();
      expect(find.text('Bravo, c’est juste !'), findsOneWidget);
      expect(find.text('Source : ${question.sourceLabel}'), findsOneWidget);
      final action = i == questions.length - 1
          ? 'Voir mon résultat'
          : 'Question suivante';
      await tester.ensureVisible(find.text(action));
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }
    expect(find.text('5 / 5 bonnes réponses'), findsOneWidget);
    await tester.ensureVisible(find.text('Recommencer'));
    await tester.tap(find.text('Recommencer'));
    await tester.pumpAndSettle();
    expect(find.text('QUESTION 1 / 5'), findsOneWidget);

    await tester.ensureVisible(find.text('États-Unis').first);
    await tester.tap(find.text('États-Unis').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Quelles institutions forment le Congrès ?'),
    );
    expect(find.text('QUESTION 1 / 5'), findsOneWidget);
    expect(
      find.text('Quelles institutions forment le Congrès ?'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
