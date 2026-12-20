import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/law.dart';
import 'package:mobile/widgets/law_card.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  test(
    'Unknown date remains unknown and status determines the presentation',
    () {
      final law = Law.fromJson({
        'id': 42,
        'scrutin_id': 'VTANR5L17V123',
        'title': 'Êtes-vous favorable au logement étudiant ?',
        'status': 'adopted',
        'description': '',
        'vote_date': null,
      });
      expect(law.id, '42');
      expect(law.scrutinId, 'VTANR5L17V123');
      expect(law.voteDate, isNull);
      expect(law.isPending, isFalse);
      expect(law.isVoted, isTrue);
      expect(law.date, isNull);
    },
  );
  test('A past date does not silently close an examination', () {
    final law = Law(
      id: '1',
      title: 'Question',
      description: '',
      category: 'Logement',
      status: 'pending',
      voteDate: DateTime(2020),
    );
    expect(law.isPending, isTrue);
    expect(law.isVoted, isFalse);
    expect(law.urgencyLabel, 'Calendrier à confirmer');
    expect(law.voteDateLabel, isNull);
  });
  testWidgets(
    'La date du scrutin apparaît une seule fois à côté de la catégorie',
    (tester) async {
      for (final (data, label) in [
        (
          {
            'status': 'promulgated',
            'vote_date': '2026-11-24',
            'published_at': '2026-12-07',
          },
          'Vote du 24 novembre 2026',
        ),
        (
          {
            'status': 'pending',
            'scheduled_event': 'vote',
            'scheduled_date': '2099-01-08',
          },
          'Vote prévu le 8 janvier 2099',
        ),
        (
          {'status': 'pending', 'vote_date': '2099-05-15'},
          'Vote prévu le 15 mai 2099',
        ),
      ]) {
        final law = Law.fromJson({
          'id': 1,
          'title': 'Accès aux soins',
          'category': 'Santé',
          ...data,
        });
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(width: 560, child: LawCard(law: law)),
            ),
          ),
        );
        expect(find.text(label), findsOneWidget);
        expect(find.textContaining('7 décembre 2026'), findsNothing);
        final category = tester.getRect(find.text(law.category));
        final date = tester.getRect(find.text(label));
        expect(date.left, greaterThan(category.right));
        expect(date.center.dy, closeTo(category.center.dy, 1));
        expect(
          date.bottom,
          lessThan(tester.getTopLeft(find.text(law.title)).dy),
        );
      }
    },
  );
  testWidgets('Category badges stay distinct and readable on white cards', (
    tester,
  ) async {
    final colors = <Color>{};
    for (final category in [
      'Législation',
      'Éducation',
      'Santé',
      'Écologie',
      'Numérique',
      'Logement',
      'Travail',
      'Économie',
      'Intérieur',
      'Transports',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LawCard(
              law: Law(
                id: '1',
                title: 'Texte',
                description: '',
                category: category,
              ),
            ),
          ),
        ),
      );
      final label = find.text(category);
      final tag = tester.widget<Container>(
        find.ancestor(of: label, matching: find.byType(Container)).first,
      );
      final decoration = tag.decoration! as BoxDecoration;
      final border = decoration.border! as Border;
      final fill = decoration.color!;
      expect(colors.add(fill), isTrue, reason: category);
      expect(fill.a, inExclusiveRange(.15, border.top.color.a));
      expect(border.top.color.a, greaterThan(.7));
      final background = Color.alphaBlend(fill, Colors.white);
      final text = tester.widget<Text>(label).style!.color!;
      final contrast =
          (background.computeLuminance() + .05) /
          (text.computeLuminance() + .05);
      expect(contrast, greaterThanOrEqualTo(4.5), reason: category);
    }
  });
  testWidgets('Featured law keeps its category and blue results bar', (
    tester,
  ) async {
    const law = Law(
      id: '2',
      title: 'Accès aux soins',
      category: 'Santé',
      description: 'Résumé réservé à la fiche détaillée.',
      status: 'adopted',
      scrutinId: 'VTANR5L17V123',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LawCard(law: law, featured: true)),
      ),
    );
    expect(find.text(law.description), findsNothing);
    expect(find.text(law.statusLabel), findsOneWidget);
    expect(find.text(law.category), findsOneWidget);
    final action = find.ancestor(
      of: find.text('Voir les votes'),
      matching: find.byType(Ink),
    );
    expect(
      (tester.widget<Ink>(action).decoration as BoxDecoration).color,
      AppColors.frBlue,
    );
    expect(
      find.descendant(
        of: action,
        matching: find.byIcon(Icons.arrow_forward_rounded),
      ),
      findsOneWidget,
    );
  });
  for (final width in [320.0, 360.0, 390.0, 600.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Card fits width $width and text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var taps = 0;
        const law = Law(
          id: '1',
          title:
              'Êtes-vous favorable à une loi visant à protéger et accompagner les étudiants ?',
          description: 'Un résumé pédagogique avec des explications utiles.',
          category: 'Société et Débat Public',
          status: 'pending',
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: LawCard(law: law, onTap: () => taps++),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(law.description), findsNothing);
        expect(find.text(law.category), findsOneWidget);
        expect(find.text('Comprendre et donner mon avis'), findsOneWidget);
        expect(find.text('Date de vote non annoncée'), findsNothing);
        expect(find.byIcon(Icons.calendar_today_rounded), findsNothing);
        await tester.tap(find.text(law.title));
        expect(taps, 1);
      });
    }
  }
}
