import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/law.dart';
import 'package:mobile/widgets/law_card.dart';

void main() {
  test('Deux lectures du texte sur le logement restent distinctes', () {
    Law vote(int number) => Law.fromJson({
      'id': 123,
      'readings': [
        for (final n in [10102, 10502])
          {
            'scrutin_id': 'VTANR5L17V$n',
            'date': '2025-02-01',
            'source_url': 'https://example.org/$n',
            'label': n == 10102 ? 'première lecture' : 'nouvelle lecture',
          },
      ],
      'status': 'adopted',
      'scrutin_id': 'VTANR5L17V$number',
    });
    expect(vote(10102).statusLabel, 'Adopté en première lecture');
    expect(vote(10502).statusLabel, 'Adopté en nouvelle lecture');
    expect(vote(10502).hasResults, isTrue);
  });

  Law fromApi({
    String? event,
    String? date,
    String status = 'pending',
    String? stage = 'report',
  }) => Law.fromJson({
    'id': 42,
    'title': 'Logement étudiant',
    'status': status,
    'stage': stage,
    'stage_date': '2026-10-02',
    'scheduled_event': event,
    'scheduled_date': date,
  });

  test('Un rapport ou une séance ne constitue pas un vote', () {
    final law = fromApi();
    expect(law.statusLabel, 'Rapport déposé');
    expect(law.date, 'Dernière étape le 2 octobre 2026');
    final sitting = fromApi(event: 'plenary', date: '2099-01-08');
    expect(sitting.statusLabel, 'Inscrit à l’ordre du jour');
    expect(sitting.date, 'Séance publique le 8 janvier 2099');
    expect(sitting.voteDate, isNull);
    expect(sitting.voteDateLabel, isNull);
    expect(sitting.hasResults, isFalse);
    expect(sitting.isPending, isTrue);
    expect(
      fromApi(event: 'committee', date: '2099-01-08').statusLabel,
      'Commission prévue',
    );
    expect(
      fromApi(event: 'vote', date: '2099-01-08').statusLabel,
      'Vote programmé',
    );
  });

  test('Un agenda périmé ou incomplet ne masque pas la dernière étape', () {
    expect(fromApi(event: 'vote', date: '2001-01-01').voteDateLabel, isNull);
    expect(
      fromApi(event: 'vote', date: '2001-01-01').statusLabel,
      'Rapport déposé',
    );
    expect(fromApi(event: 'vote').statusLabel, 'Rapport déposé');
    expect(fromApi(stage: null).statusLabel, 'Étape à confirmer');
    expect(
      fromApi(stage: 'committee_referred').statusLabel,
      'Renvoyé en commission',
    );
  });

  testWidgets('Une décision sans scrutin nominatif ne propose pas de voter', (
    tester,
  ) async {
    final law = fromApi(
      status: 'adopted',
      stage: 'assembly_decision',
      event: 'vote',
      date: '2099-01-08',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LawCard(law: law)),
      ),
    );
    expect(find.text('Adopté à l’Assemblée'), findsOneWidget);
    expect(find.text('Date de vote indisponible'), findsNothing);
    expect(find.text('Décision le 2 octobre 2026'), findsOneWidget);
    expect(find.text('Consulter le texte'), findsOneWidget);
    expect(find.text('Voir les votes'), findsNothing);
    expect(find.text('Comprendre et donner mon avis'), findsNothing);
  });
}
