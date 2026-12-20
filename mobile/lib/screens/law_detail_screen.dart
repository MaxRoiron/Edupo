import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/civic_alert.dart';
import 'sign_in_prompt.dart';
import '../services/law_detail_controller.dart';
import 'privacy_screen.dart';
import '../models/law.dart';
import '../theme/app_theme.dart';
import '../widgets/assembly_results.dart';

class LawDetailScreen extends StatefulWidget {
  final Law law;

  const LawDetailScreen({super.key, required this.law});

  @override
  State<LawDetailScreen> createState() => _LawDetailScreenState();
}

class _LawDetailScreenState extends State<LawDetailScreen>
    with SingleTickerProviderStateMixin {
  late final LawDetailController _detail;
  bool get _savingVote => _detail.savingVote;
  bool get _savingSaved => _detail.savingSaved;
  bool get _favorite => _detail.favorite;
  bool get _archived => _detail.archived;
  String? get _vote => _detail.vote;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
    _detail = LawDetailController(widget.law.id)..addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _detail.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _toggleSaved({required bool favorite}) async {
    final next = favorite ? !_favorite : !_archived;
    final response = await _detail.toggleSaved(isFavorite: favorite);
    if (!mounted || response == null) return;
    if (response.statusCode == 401) {
      return requestSignIn(
        context,
        favorite
            ? 'Connectez-vous pour retrouver cette loi dans vos favoris.'
            : 'Connectez-vous pour conserver cette loi dans vos archives.',
      );
    }
    if (!response.success) {
      return CivicAlert.error(
        context,
        response.message ?? 'Enregistrement impossible.',
      );
    }
    CivicAlert.success(
      context,
      favorite
          ? (next ? 'Ajouté aux favoris.' : 'Retiré des favoris.')
          : (next ? 'Ajouté à vos archives.' : 'Retiré des archives.'),
    );
  }

  Future<void> _handleVote(String vote) async {
    final response = await _detail.submit(
      vote,
      (edition) => consentToOpinions(context, edition),
    );
    if (!mounted || response == null) return;
    if (response.statusCode == 401) {
      return requestSignIn(
        context,
        'Connectez-vous pour donner votre avis et retrouver vos votes dans votre compte.',
      );
    }
    if (!response.success) {
      return CivicAlert.error(
        context,
        response.message ?? 'Enregistrement impossible.',
      );
    }
    CivicAlert.success(context, 'Votre avis a été enregistré.');
  }

  Future<void> _openSource([String? url]) async {
    final uri = Uri.tryParse(url ?? widget.law.sourceUrl ?? '');
    try {
      if (uri != null &&
          ['http', 'https'].contains(uri.scheme) &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // The device may have no application that can open this link.
    }
    if (mounted) {
      await CivicAlert.error(context, 'Impossible d’ouvrir la source.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header
          _buildHeader(),

          // Content
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(widget.law.statusLabel)),
                        Chip(label: Text(widget.law.category)),
                      ],
                    ),
                    if (widget.law.date case final date?) ...[
                      const SizedBox(height: 10),
                      Text(
                        date,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                    if (widget.law.upcomingEvent != null &&
                        widget.law.stageLabel != null)
                      Text(
                        'Dernière étape connue · ${widget.law.stageLabel}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    if (widget.law.hasResults ||
                        widget.law.sourceUrl?.contains(
                              'assemblee-nationale.fr',
                            ) ==
                            true)
                      const Text(
                        'Source : Assemblée nationale, données ouvertes.',
                        style: TextStyle(fontSize: 12),
                      ),
                    if (widget.law.sourceUrl != null)
                      TextButton.icon(
                        onPressed: _openSource,
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Consulter la source officielle'),
                      ),
                    if (widget.law.readings.length > 1 ||
                        (!widget.law.hasResults &&
                            widget.law.readings.isNotEmpty)) ...[
                      const Text(
                        'Historique des scrutins',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      for (final reading in widget.law.readings)
                        TextButton.icon(
                          onPressed: () => _openSource(reading.url),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(
                            [
                              reading.label ?? 'Scrutin',
                              if (reading.result != null) reading.result!,
                              '${reading.day.day}/${reading.day.month}/${reading.day.year}',
                            ].join(' · '),
                          ),
                        ),
                    ],
                    if (widget.law.officialTitle.isNotEmpty &&
                        widget.law.officialTitle != widget.law.title)
                      Text(
                        widget.law.officialTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 20),

                    if (widget.law.descriptionSourceUrl != null &&
                        widget.law.descriptionSourceUrl != widget.law.sourceUrl)
                      TextButton(
                        onPressed: () =>
                            _openSource(widget.law.descriptionSourceUrl),
                        child: const Text('Source de cette explication'),
                      ),
                    // Title
                    Text(
                      widget.law.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          label: Text(
                            _favorite ? 'Dans mes favoris' : 'Favoris',
                          ),
                          avatar: Icon(
                            _favorite
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 19,
                          ),
                          selected: _favorite,
                          showCheckmark: false,
                          onSelected: _savingSaved
                              ? null
                              : (_) => _toggleSaved(favorite: true),
                        ),
                        FilterChip(
                          label: Text(
                            _archived ? 'Dans mes archives' : 'Archiver',
                          ),
                          avatar: Icon(
                            _archived
                                ? Icons.inventory_2_rounded
                                : Icons.inventory_2_outlined,
                            size: 18,
                          ),
                          selected: _archived,
                          showCheckmark: false,
                          onSelected: _savingSaved
                              ? null
                              : (_) => _toggleSaved(favorite: false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Divider
                    Divider(
                      color: AppColors.border.withValues(alpha: 0.6),
                      thickness: 1,
                    ),
                    const SizedBox(height: 20),

                    // Section: Explications
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.accentPurple.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.accentPurple,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Comprendre ce texte',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Description
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.law.description,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              height: 1.8,
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Divider(color: AppColors.border),
                          const SizedBox(height: 8),
                          Text(
                            switch (widget.law.status) {
                              'pending' when widget.law.upcomingEvent != null =>
                                'Le calendrier parlementaire peut évoluer. Consultez la source officielle pour vérifier la date.',
                              'pending' when widget.law.stageLabel == null =>
                                'La source ne précise pas la dernière étape parlementaire de ce texte.',
                              'pending' =>
                                'Ce texte peut encore changer au cours de son examen.',
                              'adopted'
                                  when widget.law.stage == 'adoption_49_3' =>
                                'Le Gouvernement a engagé sa responsabilité. Le texte a été considéré comme adopté sans vote direct sur le texte à cette étape.',
                              'ordinance' =>
                                'Cette ordonnance est un acte du Gouvernement. Sa ratification éventuelle fait l’objet d’un texte distinct.',
                              'adopted' =>
                                'Le vote à l’Assemblée nationale ne termine pas à lui seul le parcours de la loi.',
                              'rejected' =>
                                'Ce texte a été rejeté à l’Assemblée nationale.',
                              'promulgated' =>
                                'La loi est promulguée. La source officielle précise ses modalités d’application.',
                              'withdrawn' =>
                                'Ce texte a été retiré de la procédure.',
                              _ =>
                                'Vérifiez le statut et la source officielle de ce texte.',
                            },
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),

                    if (widget.law.status != 'ordinance') ...[
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.frBlue.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              widget.law.isPending && !widget.law.hasResults
                                  ? Icons.how_to_vote_rounded
                                  : Icons.bar_chart_rounded,
                              color: AppColors.frBlue,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.law.hasResults
                                  ? 'Résultat des votes'
                                  : widget.law.isPending
                                  ? 'Votre avis citoyen'
                                  : 'Décision parlementaire',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Vote buttons or Results
                      if (widget.law.hasResults)
                        AssemblyResults(
                          key: ValueKey(widget.law.scrutinId),
                          id: widget.law.scrutinId!,
                        )
                      else if (widget.law.isPending) ...[
                        const Text(
                          'Cette consultation citoyenne est distincte du vote parlementaire.',
                        ),
                        const SizedBox(height: 12),
                        if (_savingVote) const LinearProgressIndicator(),
                        _buildVoteButtons(),
                      ] else
                        const Text(
                          'Aucun scrutin nominatif disponible pour ce texte.',
                        ),
                    ],
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 8,
        16,
        16,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0036B3),
            AppColors.frBlue,
            AppColors.frBlue,
            Color(0xFF0036B3),
          ],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.frBlue.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              'Détail du texte',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          // Invisible spacer for centering
          const SizedBox(width: 36),
        ],
      ),
    );
  }

  Widget _buildVoteButtons() {
    return Column(
      children: [
        // Oui / Non row
        Row(
          children: [
            // Voter Oui
            Expanded(
              child: _buildVoteButton(
                label: 'Voter Pour',
                icon: Icons.thumb_up_rounded,
                color: AppColors.accentGreen,
                voteValue: 'oui',
              ),
            ),
            const SizedBox(width: 14),
            // Voter Non
            Expanded(
              child: _buildVoteButton(
                label: 'Voter Contre',
                icon: Icons.thumb_down_rounded,
                color: AppColors.frRed,
                voteValue: 'non',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // S'abstenir
        _buildAbstainButton(),
      ],
    );
  }

  Widget _buildVoteButton({
    required String label,
    required IconData icon,
    required Color color,
    required String voteValue,
  }) {
    final isSelected = _vote == voteValue;
    final isOtherSelected = _vote != null && _vote != voteValue;

    return GestureDetector(
      onTap: () => _handleVote(voteValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isSelected
              ? color
              : isOtherSelected
              ? color.withValues(alpha: 0.06)
              : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? color
                : isOtherSelected
                ? color.withValues(alpha: 0.1)
                : color.withValues(alpha: 0.25),
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : color,
                size: 26,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : isOtherSelected
                    ? color.withValues(alpha: 0.4)
                    : color,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Text(
                '✓ Votre choix',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAbstainButton() {
    final isSelected = _vote == 'abstention';
    final isOtherSelected = _vote != null && _vote != 'abstention';

    return GestureDetector(
      onTap: () => _handleVote('abstention'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF9CA3AF)
              : isOtherSelected
              ? const Color(0xFFF0F0F0)
              : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF9CA3AF)
                : isOtherSelected
                ? const Color(0xFFE5E5E5)
                : const Color(0xFFDDDDDD),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.front_hand_rounded,
              color: isSelected
                  ? Colors.white
                  : isOtherSelected
                  ? AppColors.textMuted.withValues(alpha: 0.4)
                  : AppColors.textMuted,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              isSelected ? 'Abstention ✓' : 'S\'abstenir',
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : isOtherSelected
                    ? AppColors.textMuted.withValues(alpha: 0.4)
                    : AppColors.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
