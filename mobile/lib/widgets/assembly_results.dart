import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/assembly_result.dart';
import '../theme/app_theme.dart';
import 'hemicycle_chart.dart';

class AssemblyResults extends StatefulWidget {
  const AssemblyResults({super.key, required this.id});
  final String id;
  @override
  State<AssemblyResults> createState() => _AssemblyResultsState();
}

class _AssemblyResultsState extends State<AssemblyResults> {
  AssemblyResult? _result;
  bool _assemblyUnavailable = false;
  bool _isLoadingVotes = true;
  String? _hemicycleFilter, _selectedGroup;
  List<Map<String, dynamic>> get _individualVotes => _result?.seats ?? const [];
  List<Map<String, dynamic>> get _groups => _result?.groups ?? const [];
  Map<String, dynamic> get _voteSummary => _result?.summary ?? const {};

  @override
  void initState() {
    super.initState();
    _fetchAssemblyVotes();
  }

  Future<void> _fetchAssemblyVotes() async {
    if (!_isLoadingVotes) setState(() => _isLoadingVotes = true);
    final response = await ApiService.getAssemblyVotes(
      widget.id,
      compact: true,
    );
    if (!mounted) return;
    _assemblyUnavailable = !response.success && response.statusCode != 404;
    if (response.success) {
      try {
        _result = AssemblyResult.fromJson(response.data!);
      } on FormatException {
        _assemblyUnavailable = true;
      } on TypeError {
        _assemblyUnavailable = true;
      }
    }
    setState(() => _isLoadingVotes = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingVotes) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: AppColors.frBlue),
      );
    }
    if (_assemblyUnavailable) {
      return Column(
        children: [
          const Text('Le résultat du scrutin n’a pas pu être chargé.'),
          TextButton(
            onPressed: _fetchAssemblyVotes,
            child: const Text('Réessayer'),
          ),
        ],
      );
    }
    if (_individualVotes.isEmpty && _voteSummary.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.query_stats_rounded,
              size: 48,
              color: AppColors.frBlue.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            const Text(
              'Les résultats ne sont pas encore disponibles pour ce texte.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.black54),
            ),
          ],
        ),
      );
    }

    int dpour = _voteSummary['pour'] ?? 0;
    int dcontre = _voteSummary['contre'] ?? 0;
    int dabst = _voteSummary['abstentions'] ?? 0;
    int totalVotants = _voteSummary['votants'] ?? 1;
    String sort = _voteSummary['sort'] ?? '';

    return Column(
      children: [
        // --- Main hemicycle card ---
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              // Sort badge
              if (sort.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: sort == 'adopté'
                        ? AppColors.accentGreen.withValues(alpha: 0.1)
                        : AppColors.frRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: sort == 'adopté'
                          ? AppColors.accentGreen.withValues(alpha: 0.3)
                          : AppColors.frRed.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sort == 'adopté'
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: sort == 'adopté'
                            ? AppColors.accentGreen
                            : AppColors.frRed,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          sort == 'adopté'
                              ? 'Adopté à l’Assemblée'
                              : sort == 'rejeté'
                              ? 'Rejeté à l’Assemblée'
                              : 'Résultat : $sort',
                          style: TextStyle(
                            color: sort == 'adopté'
                                ? AppColors.accentGreen
                                : AppColors.frRed,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Filter chips
              Row(
                children: [
                  _buildFilterChip(
                    'Pour',
                    'pour',
                    dpour,
                    totalVotants,
                    const Color(0xFF10B981),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Contre',
                    'contre',
                    dcontre,
                    totalVotants,
                    const Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    'Abst.',
                    'abstention',
                    dabst,
                    totalVotants,
                    const Color(0xFF94A3B8),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => setState(
                  () => _hemicycleFilter = _hemicycleFilter == 'non_votant'
                      ? null
                      : 'non_votant',
                ),
                child: const Text('Afficher les sièges sans vote'),
              ),
              const Text(
                'Pourcentages calculés sur les votants officiels.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),

              // Hemicycle
              HemicycleChart(
                votesList: _individualVotes,
                activeFilter: _hemicycleFilter,
                selectedGroup: _selectedGroup,
              ),

              const SizedBox(height: 8),
              Text(
                '${_voteSummary['seatsWithoutVote'] ?? _voteSummary['nonVotants'] ?? 0} sièges sans vote • distincts des abstentions',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              if (_voteSummary['declaredNonVoters'] case final int declared)
                Text(
                  declared == 1
                      ? '1 non-votant déclaré dans la synthèse officielle'
                      : '$declared non-votants déclarés dans la synthèse officielle',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              Text(
                _hemicycleFilter == null
                    ? '${_voteSummary['totalSeats'] ?? _individualVotes.length} sièges • Colorés par groupe'
                    : 'Filtre actif — Appuyez à nouveau pour tout voir',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted.withValues(alpha: 0.6),
                  fontSize: 11,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // --- Group legend card ---
        if (_groups.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.groups_rounded,
                      size: 16,
                      color: AppColors.textMuted.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Groupes parlementaires',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted.withValues(alpha: 0.7),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _groups
                      .where((g) {
                        int gp = g['pour'] ?? 0;
                        int gc = g['contre'] ?? 0;
                        int ga = g['abstentions'] ?? 0;
                        return (gp + gc + ga) > 0;
                      })
                      .map<Widget>((g) {
                        final color = _parseColor(g['color'] ?? '#808080');
                        final abbr = g['abbreviation'] ?? '?';
                        final gTotal =
                            (g['pour'] ?? 0) +
                            (g['contre'] ?? 0) +
                            (g['abstentions'] ?? 0);
                        final bool isSelected = _selectedGroup == abbr;
                        return GestureDetector(
                          onTap: () => setState(() {
                            _selectedGroup = isSelected ? null : abbr;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? color.withValues(alpha: 0.18)
                                  : color.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? color
                                    : color.withValues(alpha: 0.12),
                                width: isSelected ? 1.5 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.2),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  abbr,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: isSelected
                                        ? color
                                        : color.withValues(alpha: 0.8),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '($gTotal)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: isSelected
                                        ? color.withValues(alpha: 0.7)
                                        : AppColors.textMuted.withValues(
                                            alpha: 0.5,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      })
                      .toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Color _parseColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.tryParse(hex, radix: 16) ?? 0xFF808080);
  }

  Widget _buildFilterChip(
    String label,
    String filterId,
    int count,
    int total,
    Color c,
  ) {
    final bool isActive = _hemicycleFilter == filterId;
    final double pct = total > 0 ? (count / total * 100) : 0;

    return Expanded(
      child: GestureDetector(
        onTap: () =>
            setState(() => _hemicycleFilter = isActive ? null : filterId),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? c.withValues(alpha: 0.12) : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? c.withValues(alpha: 0.4) : AppColors.border,
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                count.toString(),
                style: TextStyle(
                  color: isActive ? c : AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${pct.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: isActive
                      ? c.withValues(alpha: 0.7)
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? c : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
