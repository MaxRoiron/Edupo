import 'package:flutter/material.dart';
import '../models/law.dart';
import '../theme/app_theme.dart';
import '../theme/civic_theme.dart';
import 'civic_components.dart';

class LawCard extends StatelessWidget {
  const LawCard({
    super.key,
    required this.law,
    this.onTap,
    this.featured = false,
  });
  final Law law;
  final VoidCallback? onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    const radius = 20.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: CivicPress(
          onTap: onTap,
          radius: radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Ink(
                decoration: BoxDecoration(
                  border: Border.all(color: featured ? Civic.blue : Civic.line),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(radius),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _labels(),
                    const SizedBox(height: 10),
                    Text(
                      law.title,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: Civic.heading(19),
                    ),
                  ],
                ),
              ),
              _actionBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _labels() {
    final categoryColor = AppColors.getCategoryColor(law.category);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: categoryColor.withValues(alpha: .22),
            border: Border.all(
              color: categoryColor.withValues(alpha: .85),
              width: 1.25,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            law.category,
            style: TextStyle(
              color: Color.lerp(categoryColor, Colors.black, .42),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (law.voteDateLabel case final date?)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: Civic.muted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  date,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Civic.muted,
                  ),
                ),
              ),
            ],
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: law.isVoted ? const Color(0xFFECF5EF) : Civic.pale,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            law.statusLabel,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: law.isVoted ? Civic.green : Civic.blue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionBar() => Ink(
    color: Civic.blue,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                law.hasResults
                    ? 'Voir les votes'
                    : law.isPending
                    ? 'Comprendre et donner mon avis'
                    : 'Consulter le texte',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (law.milestoneLabel case final milestone?) ...[
                const SizedBox(height: 2),
                Text(
                  milestone,
                  style: const TextStyle(
                    color: Civic.pale,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        const CircleAvatar(
          radius: 16,
          backgroundColor: Color(0x29FFFFFF),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 19,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}
