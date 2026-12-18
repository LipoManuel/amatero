import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../data/models/models.dart';
import '../l10n/app_localizations.dart';

extension PermissionLevelLabel on PermissionLevel {
  String label(AppLocalizations l) => switch (this) {
    PermissionLevel.admin => l.levelAdmin,
    PermissionLevel.coach => l.levelCoach,
    PermissionLevel.captain => l.levelCaptain,
    PermissionLevel.player => l.levelPlayer,
    PermissionLevel.staff => l.levelStaff,
    PermissionLevel.spectator => l.levelSpectator,
  };

  Color get color => switch (this) {
    PermissionLevel.admin => AppColors.blueDark,
    PermissionLevel.coach => AppColors.blue,
    PermissionLevel.captain => AppColors.danger,
    PermissionLevel.player => AppColors.muted,
    PermissionLevel.staff => AppColors.success,
    PermissionLevel.spectator => AppColors.muted,
  };
}

extension PositionLabel on Position {
  String label(AppLocalizations l) => switch (this) {
    Position.goalkeeper => l.positionGoalkeeper,
    Position.defender => l.positionDefender,
    Position.centreBack => l.positionCentreBack,
    Position.fullBack => l.positionFullBack,
    Position.midfielder => l.positionMidfielder,
    Position.defensiveMidfielder => l.positionDefensiveMidfielder,
    Position.centralMidfielder => l.positionCentralMidfielder,
    Position.attackingMidfielder => l.positionAttackingMidfielder,
    Position.forward => l.positionForward,
    Position.winger => l.positionWinger,
    Position.striker => l.positionStriker,
  };

  /// Short label for the pitch map (of [Position.pitchSpot]).
  String abbreviation(AppLocalizations l) => switch (pitchSpot) {
    Position.goalkeeper => l.posAbbrGoalkeeper,
    Position.centreBack => l.posAbbrCentreBack,
    Position.fullBack => l.posAbbrFullBack,
    Position.defensiveMidfielder => l.posAbbrDefensiveMidfielder,
    Position.centralMidfielder => l.posAbbrCentralMidfielder,
    Position.attackingMidfielder => l.posAbbrAttackingMidfielder,
    Position.winger => l.posAbbrWinger,
    _ => l.posAbbrStriker,
  };
}

extension PreferredFootLabel on PreferredFoot {
  String label(AppLocalizations l) => switch (this) {
    PreferredFoot.right => l.footRight,
    PreferredFoot.left => l.footLeft,
    PreferredFoot.both => l.footBoth,
  };
}

extension PositionGroupLabel on PositionGroup {
  String label(AppLocalizations l) => switch (this) {
    PositionGroup.goalkeepers => l.positionGoalkeepers,
    PositionGroup.defenders => l.positionDefenders,
    PositionGroup.midfielders => l.positionMidfielders,
    PositionGroup.forwards => l.positionForwards,
  };
}

extension MemberTagLabel on MemberTag {
  String label(AppLocalizations l) => switch (this) {
    MemberTag.captain => l.tagCaptain,
    MemberTag.injured => l.tagInjured,
    MemberTag.suspended => l.tagSuspended,
  };

  Color get color => switch (this) {
    MemberTag.captain => AppColors.blue,
    MemberTag.injured => AppColors.danger,
    MemberTag.suspended => AppColors.danger,
  };
}

extension CompetitionLabel on Competition {
  String label(AppLocalizations l) => switch (this) {
    Competition.league => l.competitionLeague,
    Competition.cup => l.competitionCup,
  };
}

extension CupPhaseLabel on CupPhase {
  String label(AppLocalizations l) => switch (this) {
    CupPhase.phaseA => l.cupPhaseA,
    CupPhase.phaseB => l.cupPhaseB,
    CupPhase.finalFour => l.cupFinalFour,
  };
}

extension AudienceLabel on Audience {
  String label(AppLocalizations l) => switch (this) {
    Audience.all => l.audienceAll,
    Audience.players => l.audiencePlayers,
  };
}

extension CardTypeLabel on CardType {
  String label(AppLocalizations l) => switch (this) {
    CardType.yellow => l.cardYellow,
    CardType.red => l.cardRed,
  };

  Color get color => switch (this) {
    CardType.yellow => AppColors.yellowCard,
    CardType.red => AppColors.redCard,
  };
}

extension MatchResultLabel on MatchResult {
  String label(AppLocalizations l) => switch (this) {
    MatchResult.win => l.resultWin,
    MatchResult.draw => l.resultDraw,
    MatchResult.loss => l.resultLoss,
  };

  Color get color => switch (this) {
    MatchResult.win => AppColors.success,
    MatchResult.draw => AppColors.neutral,
    MatchResult.loss => AppColors.danger,
  };
}

extension ExerciseCategoryLabel on ExerciseCategory {
  String label(AppLocalizations l) => switch (this) {
    ExerciseCategory.warmup => l.catWarmup,
    ExerciseCategory.technique => l.catTechnique,
    ExerciseCategory.tactics => l.catTactics,
    ExerciseCategory.fitness => l.catFitness,
    ExerciseCategory.setPieces => l.catSetPieces,
    ExerciseCategory.goalkeepers => l.catGoalkeepers,
    ExerciseCategory.cooldown => l.catCooldown,
  };

  IconData get icon => switch (this) {
    ExerciseCategory.warmup => Icons.local_fire_department_outlined,
    ExerciseCategory.technique => Icons.sports_soccer_rounded,
    ExerciseCategory.tactics => Icons.account_tree_outlined,
    ExerciseCategory.fitness => Icons.directions_run_rounded,
    ExerciseCategory.setPieces => Icons.flag_outlined,
    ExerciseCategory.goalkeepers => Icons.sports_handball_outlined,
    ExerciseCategory.cooldown => Icons.self_improvement_rounded,
  };
}

extension ExerciseIntensityLabel on ExerciseIntensity {
  String label(AppLocalizations l) => switch (this) {
    ExerciseIntensity.low => l.intensityLow,
    ExerciseIntensity.medium => l.intensityMedium,
    ExerciseIntensity.high => l.intensityHigh,
  };

  Color get color => switch (this) {
    ExerciseIntensity.low => AppColors.success,
    ExerciseIntensity.medium => AppColors.blue,
    ExerciseIntensity.high => AppColors.danger,
  };
}
