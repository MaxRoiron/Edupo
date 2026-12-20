import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/political_party.dart';
import 'package:mobile/repositories/political_repository.dart';
import 'package:mobile/screens/programs_screen.dart';
import 'package:mobile/screens/program_detail_screen.dart';
import 'package:mobile/screens/politician_detail_screen.dart';
import 'package:mobile/screens/text_reader_screen.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/political_identity.dart';
import 'package:mobile/widgets/political_components.dart';

void main() {
  final raw = File(
    'assets/data/political_parties_2027.json',
  ).readAsStringSync();
  final catalog = PoliticalCatalog.fromJson(jsonDecode(raw));
  final party = catalog.parties.singleWhere((p) => p.id == 'lfi');
  Future<void> show(
    WidgetTester tester,
    Widget page, {
    double width = 390,
    double scale = 1,
    bool reduced = false,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduced,
          ),
          child: child!,
        ),
        home: page,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  ProgramsScreen feed() => ProgramsScreen(
    repository: PoliticalRepository(loadAsset: () async => raw),
  );

  test('les libellés restent lisibles sur les 26 fonds de parti', () {
    for (final entry in politicalIdentities.entries) {
      final identity = entry.value;
      final icon = identity.onColor.computeLuminance() + .05;
      final background = identity.color.computeLuminance() + .05;
      expect(
        icon > background ? icon / background : background / icon,
        greaterThanOrEqualTo(3),
        reason: entry.key,
      );
      final flagContrast =
          (identity.flagSurface.computeLuminance() + .05) /
          (identity.ink.computeLuminance() + .05);
      expect(flagContrast, greaterThanOrEqualTo(3), reason: entry.key);
      for (final color in [
        identity.ink,
        AppColors.textSecondary,
        AppColors.frBlue,
      ]) {
        final contrast =
            (identity.surface.computeLuminance() + .05) /
            (color.computeLuminance() + .05);
        expect(contrast, greaterThanOrEqualTo(4.5), reason: entry.key);
      }
    }
  });

  testWidgets('recherche, aucun résultat, réinitialisation et vue mesures', (
    tester,
  ) async {
    await show(tester, feed());
    await tester.enterText(find.byType(TextField), 'Mélenchon');
    await tester.pumpAndSettle();
    expect(find.text('La France insoumise'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zz-introuvable');
    await tester.pumpAndSettle();
    expect(find.text('Aucun résultat pour ces critères.'), findsOneWidget);
    await tester.tap(find.text('Réinitialiser les filtres'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await tester.tap(find.text('Mesures'));
    await tester.enterText(find.byType(TextField), 'Mélenchon');
    await tester.pumpAndSettle();
    expect(find.byType(ProposalCard), findsWidgets);
    await tester.enterText(find.byType(TextField), 'nucléaire');
    await tester.pumpAndSettle();
    expect(find.byType(ProposalCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('candidature hors parti et recherche par mesure', (tester) async {
    await show(tester, feed());
    await tester.enterText(find.byType(TextField), 'Platret');
    await tester.pumpAndSettle();
    expect(find.text('Gilles Platret'), findsOneWidget);
    expect(find.text('Aucun résultat pour ces critères.'), findsNothing);
    await tester.tap(find.text('Mesures'));
    await tester.enterText(find.byType(TextField), 'semaine de 39 heures');
    await tester.pumpAndSettle();
    expect(find.text('Revenir à une semaine de 39 heures'), findsOneWidget);
    expect(find.text('Porter l’âge de la retraite à 65 ans'), findsNothing);
  });

  testWidgets(
    'le comparateur indique les thèmes documentés pour les deux partis',
    (tester) async {
      await show(tester, feed());
      final compare = find.widgetWithText(FilledButton, 'Comparer deux partis');
      expect(tester.getSize(compare).width, 390 - 2 * 24);
      expect(tester.getSize(compare).height, greaterThanOrEqualTo(64));
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(find.text('Un thème, deux partis.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.expand_more_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Choisir un thème'), findsOneWidget);
      expect(find.text('Mesures des deux partis'), findsWidgets);
    },
  );

  testWidgets('cartes compactes, couleur et drapeau politique visibles', (
    tester,
  ) async {
    await show(tester, feed());
    final card = find.byKey(const ValueKey('party-card-dlf'));
    expect(card, findsOneWidget);
    expect(tester.getSize(card).height, lessThan(250));
    expect(find.byType(PoliticalPositionFlag), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le portrait ne repousse pas les informations sous le logo', (
    tester,
  ) async {
    await show(tester, feed(), width: 570);
    await tester.enterText(find.byType(TextField), 'Bompard');
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('party-card-lfi'));
    Finder inside(Finder child) => find.descendant(of: card, matching: child);
    expect(politicalIdentity('lfi').color, const Color(0xFFD1271C));
    expect(
      tester.widget<Material>(card).color,
      politicalIdentity('lfi').surface,
    );
    final logo = tester.getRect(inside(find.byType(PartyMark)));
    final flag = tester.getRect(inside(find.byType(PoliticalPositionFlag)));
    final photo = tester.getRect(
      inside(find.byKey(const ValueKey('candidate-portrait'))),
    );
    expect(flag.top - logo.bottom, inInclusiveRange(0, 14));
    expect(flag.center.dy, inInclusiveRange(photo.top, photo.bottom));
    expect(tester.getSize(card).height, lessThan(180));
  });

  testWidgets('les portraits ouvrent les crédits dans chaque onglet', (
    tester,
  ) async {
    await show(tester, feed());
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('party-card-debout')),
        matching: find.byKey(const ValueKey('candidate-portrait')),
      ),
      findsNothing,
    );
    await tester.enterText(find.byType(TextField), 'Bompard');
    await tester.pumpAndSettle();
    final declaredCard = find.byKey(const ValueKey('party-card-lfi'));
    final photo = find.descendant(
      of: declaredCard,
      matching: find.byKey(const ValueKey('candidate-portrait')),
    );
    expect(photo, findsOneWidget);
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(find.text('Crédits photo'), findsOneWidget);
    expect(find.text('Jean-Luc Mélenchon'), findsWidgets);
    await tester.tapAt(const Offset(10, 100));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Autres'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'MoDem');
    await tester.pumpAndSettle();
    final uncertainCard = find.byKey(const ValueKey('party-card-modem'));
    expect(uncertainCard, findsOneWidget);
    expect(
      find.descendant(
        of: uncertainCard,
        matching: find.byKey(const ValueKey('candidate-portrait')),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'les retraits affichent motif, portrait, sources et mesures séparées',
    (tester) async {
      await show(tester, feed());
      await tester.enterText(find.byType(TextField), 'Ruffin');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('party-card-debout')), findsNothing);
      await tester.tap(find.text('Retraits'));
      await tester.pumpAndSettle();
      for (final party
          in catalog.forSection(CampaignSection.withdrawals).parties) {
        final withdrawal = party.election2027.withdrawal!;
        await tester.enterText(find.byType(TextField), withdrawal.name);
        await tester.pumpAndSettle();
        final card = find.byKey(ValueKey('party-card-${party.id}'));
        expect(card, findsOneWidget);
        expect(
          find.descendant(of: card, matching: find.text(withdrawal.name)),
          findsOneWidget,
        );
        expect(find.text(withdrawal.outcome), findsOneWidget);
        expect(find.text(party.election2027.summary), findsOneWidget);
        expect(
          find.descendant(
            of: card,
            matching: find.byKey(const ValueKey('candidate-portrait')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.byType(SourcesButton)),
          findsOneWidget,
        );
      }
      await tester.enterText(find.byType(TextField), 'Ruffin');
      await tester.tap(find.text('Mesures'));
      await tester.pumpAndSettle();
      expect(find.byType(ProposalCard), findsWidgets);
      expect(
        tester
            .widgetList<ProposalCard>(find.byType(ProposalCard))
            .every((card) => card.party.id == 'debout'),
        isTrue,
      );
      await tester.tap(find.text('En lice'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('party-card-debout')), findsNothing);
      expect(find.byKey(const ValueKey('party-card-dlf')), findsOneWidget);
    },
  );

  testWidgets('filtre des candidatures, liste paresseuse, recherche épinglée', (
    tester,
  ) async {
    await show(tester, feed());
    expect(
      find.byType(PartyMark).evaluate().length,
      lessThan(catalog.parties.length),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(TextField)).dy, lessThan(40));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.enterText(find.byType(TextField), 'Bompard');
    await tester.pumpAndSettle();
    final resultMark = find.byWidgetPredicate(
      (w) => w is PartyMark && w.party.id == 'lfi',
    );
    expect(
      tester.getTopLeft(resultMark).dy,
      greaterThan(tester.getBottomLeft(find.byType(TextField)).dy),
    );
    tester.view.resetViewInsets();
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('En lice'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'MoDem');
    await tester.pumpAndSettle();
    expect(find.text('Aucun résultat pour ces critères.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(TextField)).dy,
      greaterThanOrEqualTo(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('chargement, erreur et véritable réessai du catalogue', (
    tester,
  ) async {
    final pending = Completer<String>();
    await show(
      tester,
      ProgramsScreen(
        repository: PoliticalRepository(loadAsset: () => pending.future),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    var reads = 0;
    await show(
      tester,
      ProgramsScreen(
        key: const ValueKey('retry'),
        repository: PoliticalRepository(
          loadAsset: () async {
            if (++reads == 1) throw const FormatException('test');
            return raw;
          },
        ),
      ),
    );
    expect(find.text('Le dossier n’a pas pu être chargé.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('La politique,\nen clair.'), findsOneWidget);
    expect(reads, 2);
  });

  testWidgets('parti → personnes → retour, proposition et sources', (
    tester,
  ) async {
    await show(tester, ProgramDetailScreen(party: party));
    await tester.ensureVisible(find.text('Qui dirige ce parti ?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qui dirige ce parti ?'));
    await tester.pumpAndSettle();
    expect(find.text('Manuel Bompard'), findsOneWidget);
    expect(find.text('La direction du parti'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('portrait-image-Manuel Bompard')),
      findsOneWidget,
    );
    await tester.tap(find.text('Crédit photo').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Wikimedia Commons'), findsWidgets);
    await tester.tap(find.byTooltip('Fermer le crédit photo'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(ProposalCard).first, 300);
    final first = find.byType(ProposalCard).first;
    expect(tester.widget<ProposalCard>(first).party.id, party.id);
    expect(
      find.descendant(
        of: first,
        matching: find.text(
          '${party.abbreviation} · ${party.proposals.first.theme}',
        ),
      ),
      findsOneWidget,
    );
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.byType(TextReaderScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (w) =>
            w is SourceTile &&
            w.source.id == party.proposals.first.sourceIds.first,
      ),
      450,
      scrollable: find
          .descendant(
            of: find.byType(TextReaderScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('Consulté le'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtrer les propositions par thème', (tester) async {
    await show(tester, ProgramDetailScreen(party: party));
    final themeChip = find.byWidgetPredicate(
      (w) => w is PoliticalChoiceChip && w.label == 'Retraites',
    );
    await tester.ensureVisible(themeChip);
    await tester.pumpAndSettle();
    await tester.tap(themeChip);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(find.byType(ProposalCard), findsOneWidget);
    expect(
      tester.widget<ProposalCard>(find.byType(ProposalCard)).proposal.theme,
      'Retraites',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('la fiche de Selma Labib affiche son portrait et son crédit', (
    tester,
  ) async {
    final npa = catalog.parties.singleWhere(
      (party) => party.id == 'npa-revolutionnaires',
    );
    await show(tester, PoliticianDetailScreen(party: npa));
    expect(find.text('Selma Labib'), findsWidgets);
    expect(
      find.byKey(const ValueKey('portrait-image-Selma Labib')),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  for (final screen in ['feed', 'party', 'people', 'proposal']) {
    testWidgets('$screen : largeur 320, texte 200 %, mouvement réduit', (
      tester,
    ) async {
      final page = switch (screen) {
        'feed' => feed(),
        'party' => ProgramDetailScreen(party: party),
        'people' => PoliticianDetailScreen(party: party),
        _ => TextReaderScreen(party: party, proposal: party.proposals.first),
      };
      await show(tester, page, width: 320, scale: 2, reduced: true);
      for (var i = 0; i < 6; i++) {
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -650));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'contrôles accessibles : libellés, contraste et cibles tactiles',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await show(tester, feed());
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await show(tester, ProgramDetailScreen(party: party));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('échec ouverture de source : lien copiable', (tester) async {
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openPoliticalSource(context, 'invalid-source'),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Impossible d’ouvrir cette source.'), findsOneWidget);
    expect(find.text('Copier le lien'), findsOneWidget);
  });

  testWidgets('lecture publique, catalogue vide et sources en feuille', (
    tester,
  ) async {
    final empty = jsonDecode(raw) as Map<String, dynamic>;
    empty['parties'] = [];
    empty['additionalCandidates'] = [];
    await show(
      tester,
      ProgramsScreen(
        repository: PoliticalRepository(
          loadAsset: () async => jsonEncode(empty),
        ),
      ),
    );
    expect(find.text('Le dossier est encore vide.'), findsOneWidget);
    await show(tester, Scaffold(body: SourcesButton(sources: party.sources)));
    await tester.tap(find.byType(SourcesButton));
    await tester.pumpAndSettle();
    expect(find.text('Les sources'), findsOneWidget);
    expect(find.textContaining('Consulté le'), findsWidgets);
    await tester.tap(find.byTooltip('Fermer les sources'));
    await tester.pumpAndSettle();
    expect(find.text('Les sources'), findsNothing);
  });
}
