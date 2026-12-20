import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

typedef LawReading = ({
  String id,
  String? label,
  String? result,
  String url,
  DateTime day,
});

/// Stable database identity, official vote identity and status are independent.
class Law {
  final List<LawReading> readings;
  final String id;
  final String? scrutinId;
  final String title;
  final String officialTitle;
  final String description;
  final DateTime? voteDate;
  final DateTime? publishedAt;
  final String category;
  final String status;
  final String? stage;
  final DateTime? stageDate;
  final String? scheduledEvent;
  final DateTime? scheduledDate;
  final String? sourceUrl;
  final String? descriptionSourceUrl;

  const Law({
    this.readings = const [],
    required this.id,
    this.scrutinId,
    required this.title,
    this.officialTitle = '',
    required this.description,
    this.voteDate,
    this.publishedAt,
    required this.category,
    this.status = 'unknown',
    this.stage,
    this.stageDate,
    this.scheduledEvent,
    this.scheduledDate,
    this.sourceUrl,
    this.descriptionSourceUrl,
  });

  factory Law.fromJson(Map<String, dynamic> json) {
    return Law(
      id: json['id'].toString(),
      readings: [
        for (final row in json['readings'] as List? ?? const [])
          (
            id: row['scrutin_id'] as String,
            label: row['label'] as String?,
            result: row['result'] as String?,
            url: row['source_url'] as String,
            day: DateTime.parse(row['date']),
          ),
      ],
      scrutinId: json['scrutin_id'] as String?,
      title: json['title'] as String? ?? 'Êtes-vous favorable à ce texte ?',
      officialTitle: json['official_title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      voteDate: DateTime.tryParse(json['vote_date']?.toString() ?? ''),
      publishedAt: DateTime.tryParse(json['published_at']?.toString() ?? ''),
      category: json['category'] as String? ?? 'Législation',
      status: json['status'] as String? ?? 'unknown',
      stage: json['stage'] as String?,
      stageDate: DateTime.tryParse(json['stage_date']?.toString() ?? ''),
      scheduledEvent: json['scheduled_event'] as String?,
      scheduledDate: DateTime.tryParse(
        json['scheduled_date']?.toString() ?? '',
      ),
      sourceUrl: json['source_url'] as String?,
      descriptionSourceUrl: json['description_source_url'] as String?,
    );
  }

  bool get isPending => status == 'pending';
  bool get isVoted => ['adopted', 'rejected', 'promulgated'].contains(status);
  bool get hasResults => scrutinId != null && scrutinId!.startsWith('VTAN');

  // Offline snapshots can outlive a scheduled sitting.
  String? get upcomingEvent {
    final day = scheduledDate;
    if (!isPending ||
        day == null ||
        DateUtils.dateOnly(day).isBefore(DateUtils.dateOnly(DateTime.now()))) {
      return null;
    }
    return scheduledEvent;
  }

  String? get stageLabel => switch (stage) {
    'filed' => 'Texte déposé',
    'transmitted' => 'Texte transmis',
    'committee_referred' => 'Renvoyé en commission',
    'rapporteur' => 'Rapporteur désigné',
    'committee' => 'Examen en commission',
    'report' => 'Rapport déposé',
    'plenary' => 'Discussion en séance',
    'joint_committee' => 'Commission mixte paritaire',
    'assembly_decision' => 'Décision de l’Assemblée',
    'senate_decision' => 'Décision du Sénat',
    'constitutional_review' => 'Conseil constitutionnel saisi',
    'constitutional_decision' => 'Décision du Conseil constitutionnel',
    _ => null,
  };

  String? get currentReading {
    for (final reading in readings) {
      if (reading.id == scrutinId) return reading.label;
    }
    return null;
  }

  String get statusLabel => switch (status) {
    'pending' => switch (upcomingEvent) {
      'vote' => 'Vote programmé',
      'plenary' => 'Inscrit à l’ordre du jour',
      'committee' => 'Commission prévue',
      _ => stageLabel ?? 'Étape à confirmer',
    },
    'adopted' when stage == 'adoption_49_3' => 'Adopté par 49.3',
    'ordinance' => 'Ordonnance',
    'adopted' when currentReading != null => 'Adopté en $currentReading',
    'rejected' when currentReading != null => 'Rejeté en $currentReading',
    'adopted' => 'Adopté à l’Assemblée',
    'rejected' => 'Rejeté à l’Assemblée',
    'promulgated' => 'Loi promulguée',
    'withdrawn' => 'Texte retiré',
    _ => 'Statut à vérifier',
  };

  int? get daysUntilVote {
    if (voteDate == null) return null;
    final now = DateTime.now();
    // Compare calendar dates without DST or time-of-day rounding.
    return DateTime.utc(
      voteDate!.year,
      voteDate!.month,
      voteDate!.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }

  /// A sitting, committee meeting or publication is not a ballot.
  String? get voteDateLabel {
    if (isVoted && voteDate != null) {
      return 'Vote du ${_formattedDate(voteDate!)}';
    }
    if (!isPending) return null;
    if (upcomingEvent == 'vote') {
      return 'Vote prévu le ${_formattedDate(scheduledDate!)}';
    }
    if ((daysUntilVote ?? -1) >= 0) {
      return 'Vote prévu le ${_formattedDate(voteDate!)}';
    }
    return null;
  }

  String? get milestoneLabel {
    if (status == 'ordinance' && stageDate != null) {
      return 'Ordonnance du ${_formattedDate(stageDate!)}';
    }
    final event = upcomingEvent;
    if (event == 'plenary') {
      return 'Séance publique le ${_formattedDate(scheduledDate!)}';
    }
    if (event == 'committee') {
      return 'Examen en commission le ${_formattedDate(scheduledDate!)}';
    }
    if (event == 'vote' || voteDate != null) return null;
    if (isPending && stageLabel != null && stageDate != null) {
      return 'Dernière étape le ${_formattedDate(stageDate!)}';
    }
    if (isVoted && stage == 'adoption_49_3' && stageDate != null) {
      return 'Adoption le ${_formattedDate(stageDate!)}';
    }
    if (isVoted && stage == 'assembly_decision' && stageDate != null) {
      return 'Décision le ${_formattedDate(stageDate!)}';
    }
    if (publishedAt != null) {
      return 'Publication le ${_formattedDate(publishedAt!)}';
    }
    return null;
  }

  String? get date => voteDateLabel ?? milestoneLabel;

  static String _formattedDate(DateTime value) {
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  String get urgencyLabel {
    if (!isPending) return statusLabel;
    final days = daysUntilVote;
    if (days == null) return statusLabel;
    if (days < 0) return 'Calendrier à confirmer';
    if (days == 0) return 'Vote prévu aujourd’hui';
    return 'Vote prévu dans $days jour${days == 1 ? '' : 's'}';
  }

  Color get urgencyColor {
    if (status == 'rejected') return AppColors.frRed;
    if (isVoted) return AppColors.accentGreen;
    final days = daysUntilVote;
    if (days != null && days >= 0 && days <= 21) return AppColors.accentOrange;
    return AppColors.frBlue;
  }
}
