import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'pitch_view.dart';
import 'player_photo.dart';
import 'player_profile_edit_screen.dart';
import 'player_providers.dart';

/// A player's card: photo, body details, time at the club, positions on the
/// pitch and match statistics.
class PlayerProfileScreen extends ConsumerWidget {
  const PlayerProfileScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final me = ref.watch(authControllerProvider);
    final members = ref.watch(membersProvider);
    Member? member;
    for (final m in members.value ?? const <Member>[]) {
      if (m.id == memberId) member = m;
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.blueDark,
        foregroundColor: AppColors.white,
        title: Text(
          l.playerProfileTitle,
          style: const TextStyle(color: AppColors.white),
        ),
        actions: [
          if (member != null && canEditPlayerProfile(me, member))
            IconButton(
              key: const Key('editPlayerProfile'),
              tooltip: l.editPlayerProfile,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => PlayerProfileEditScreen(member: member!),
                ),
              ),
            ),
        ],
      ),
      body: AsyncValueView(
        value: members,
        builder: (_) {
          final m = member;
          if (m == null) return Center(child: EmptyNote(l.playerNotFound));
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _Hero(member: m),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final positions = _PositionsCard(member: m);
                        final stats = _StatsCard(member: m);
                        if (constraints.maxWidth < 760) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              positions,
                              const SizedBox(height: 16),
                              stats,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: positions),
                            const SizedBox(width: 16),
                            Expanded(child: stats),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _Hero extends StatelessWidget {
  const _Hero({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final number = member.shirtNumber;
    final tags = member.tags.toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1A3CFF), AppColors.blue, AppColors.blueDark],
        ),
      ),
      child: Stack(
        children: [
          // The crest's star, large and faint.
          Positioned(
            right: -70,
            top: -60,
            child: Icon(
              Icons.star_rounded,
              size: 340,
              color: AppColors.white.withValues(alpha: 0.08),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 600;
                    final identity = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              if (number != null)
                                TextSpan(
                                  text: '$number ',
                                  style: const TextStyle(
                                    color: Color(0xFFFFC9C9),
                                  ),
                                ),
                              TextSpan(text: member.fullName),
                            ],
                          ),
                          style:
                              (wide
                                      ? context.text.headlineLarge
                                      : context.text.headlineSmall)
                                  ?.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w900,
                                    height: 1.05,
                                  ),
                        ),
                        if (member.position != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            member.position!.label(l),
                            style: context.text.bodyLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final t in tags) _HeroTag(label: t.label(l)),
                            ],
                          ),
                        ],
                      ],
                    );
                    final facts = _Facts(member: member);
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          PlayerPhoto(member: member, width: 170),
                          const SizedBox(width: 28),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                identity,
                                const SizedBox(height: 18),
                                facts,
                              ],
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            PlayerPhoto(member: member, width: 112),
                            const SizedBox(width: 16),
                            Expanded(child: identity),
                          ],
                        ),
                        const SizedBox(height: 18),
                        facts,
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.red,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(
          color: AppColors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Height, weight, foot and time at the club.
class _Facts extends StatelessWidget {
  const _Facts({required this.member});

  final Member member;

  static const _dash = '–';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final joined = member.joinedOn;
    final foot = member.preferredFoot;
    final tiles = [
      _FactTile(
        label: l.heightLabel,
        value: member.heightCm?.toString() ?? _dash,
        unit: member.heightCm == null ? null : l.heightUnit,
      ),
      _FactTile(
        label: l.weightLabel,
        value: member.weightKg?.toString() ?? _dash,
        unit: member.weightKg == null ? null : l.weightUnit,
      ),
      _FactTile(
        label: l.preferredFootLabel,
        valueWidget: _Feet(foot: foot),
        sub: foot?.label(l) ?? _dash,
      ),
      _FactTile(
        label: l.memberSinceLabel,
        value: joined == null ? _dash : context.formatMonthYear(joined),
        sub: joined == null ? null : l.yearsAtClub(_yearsSince(joined)),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 4 : 2;
        const gap = 10.0;
        final tileWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final t in tiles) SizedBox(width: tileWidth, child: t),
          ],
        );
      },
    );
  }

  static int _yearsSince(DateTime joined) {
    final now = DateTime.now();
    var years = now.year - joined.year;
    if (now.month < joined.month ||
        (now.month == joined.month && now.day < joined.day)) {
      years--;
    }
    return years < 0 ? 0 : years;
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({
    required this.label,
    this.value,
    this.unit,
    this.valueWidget,
    this.sub,
  });

  final String label;
  final String? value;
  final String? unit;
  final Widget? valueWidget;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final soft = Colors.white.withValues(alpha: 0.8);
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.text.labelMedium?.copyWith(color: soft)),
          const SizedBox(height: 4),
          valueWidget ??
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: value),
                    if (unit != null)
                      TextSpan(
                        text: ' $unit',
                        style: context.text.labelLarge?.copyWith(color: soft),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleLarge?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
          if (sub != null)
            Text(sub!, style: context.text.labelMedium?.copyWith(color: soft)),
        ],
      ),
    );
  }
}

/// Two soles; the preferred one is bright.
class _Feet extends StatelessWidget {
  const _Feet({required this.foot});

  final PreferredFoot? foot;

  @override
  Widget build(BuildContext context) {
    Widget sole(bool on) => Container(
      width: 11,
      height: 24,
      decoration: BoxDecoration(
        color: on ? AppColors.white : Colors.white.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(6),
      ),
    );
    final left = foot == PreferredFoot.left || foot == PreferredFoot.both;
    final right = foot == PreferredFoot.right || foot == PreferredFoot.both;
    return ExcludeSemantics(
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [sole(left), const SizedBox(width: 4), sole(right)],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Positions
// ---------------------------------------------------------------------------

class _PositionsCard extends StatelessWidget {
  const _PositionsCard({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final favourites = member.shownFavouritePositions;
    final alternatives = member.alternativePositions;
    return PaddedCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(context.l10n.positionsTitle),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final pitch = PitchView(
                favourites: favourites,
                alternatives: alternatives,
              );
              final legend = PositionsLegend(
                favourites: favourites,
                alternatives: alternatives,
              );
              if (constraints.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: SizedBox(width: 240, child: pitch)),
                    const SizedBox(height: 14),
                    legend,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 190, child: pitch),
                  const SizedBox(width: 18),
                  Expanded(child: legend),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Statistics
// ---------------------------------------------------------------------------

class _StatsCard extends ConsumerStatefulWidget {
  const _StatsCard({required this.member});

  final Member member;

  @override
  ConsumerState<_StatsCard> createState() => _StatsCardState();
}

class _StatsCardState extends ConsumerState<_StatsCard> {
  var _allTime = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final season = seasonOf(DateTime.now());
    final rows = ref.watch(playerSeasonStatsProvider(widget.member.id));

    return PaddedCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              _CardTitle(l.playerStatsTitle),
              SegmentedButton<bool>(
                key: const Key('statsPeriod'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(l.seasonLabel(season)),
                  ),
                  ButtonSegment(value: true, label: Text(l.allTimeLabel)),
                ],
                selected: {_allTime},
                onSelectionChanged: (s) => setState(() => _allTime = s.first),
              ),
            ],
          ),
          const SizedBox(height: 14),
          rows.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) =>
                EmptyNote(e is AppFailure ? e.message : l.genericError),
            data: (rows) => _StatsBody(
              stats: _allTime
                  ? PlayerSeasonStats.total(rows)
                  : PlayerSeasonStats.of(rows, season),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.stats});

  final PlayerSeasonStats stats;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final perMatch = NumberFormat('0.00', locale).format(stats.goalsPerMatch);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (i, (value, label)) in [
              (stats.matchesPlayed, l.statMatches),
              (stats.goals, l.statGoals),
              (stats.assists, l.statAssists),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$value',
                        style: context.text.headlineMedium?.copyWith(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        label,
                        style: context.text.labelMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        _StatRow(label: l.goalsPerMatch, value: perMatch),
        _StatRow(
          label: l.goalContributions,
          value: '${stats.goalContributions}',
        ),
        _StatRow(
          label: l.yellowCards,
          value: '${stats.yellowCards}',
          leading: const CardIcon(type: CardType.yellow, height: 18),
        ),
        _StatRow(
          label: l.redCards,
          value: '${stats.redCards}',
          leading: const CardIcon(type: CardType.red, height: 18),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value, this.leading});

  final String label;
  final String value;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(child: Text(label, style: context.text.bodyLarge)),
          Text(
            value,
            style: context.text.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    );
  }
}
