// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AMATERO · CLUB';

  @override
  String get ourTeamName => 'Club';

  @override
  String get founded => 'Est. 1936';

  @override
  String get langEl => 'ΕΛ';

  @override
  String get langEn => 'EN';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get loginSubtitle => 'The team app';

  @override
  String get loginEmailLabel => 'Email';

  @override
  String get loginInvalidEmail => 'Enter a valid email';

  @override
  String get loginFailed => 'Wrong email or password';

  @override
  String get loginInactive =>
      'Your account isn\'t active. Talk to the club\'s administration.';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String get resetPasswordBody =>
      'We\'ll email you a link to choose a new password.';

  @override
  String get resetPasswordSend => 'Send';

  @override
  String get resetPasswordSent =>
      'If an account exists for that email, we\'ve sent you a link.';

  @override
  String get setPasswordTitle => 'Choose a password';

  @override
  String get setPasswordIntro =>
      'Welcome! Choose the password you\'ll use to sign in to the app.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get passwordTooShort => 'At least 8 characters';

  @override
  String get passwordsDontMatch => 'The passwords don\'t match';

  @override
  String get setPasswordButton => 'Save password';

  @override
  String get rulesMustAccept => 'To continue, read and accept the team rules.';

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginRememberMe => 'Remember me';

  @override
  String get loginForgotPassword => 'Forgot your password?';

  @override
  String get loginForgotPasswordInfo =>
      'Contact the club\'s administration to get a new password.';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginAccountsNote =>
      'Accounts are created by the club. If you don\'t have one, talk to the club\'s administration.';

  @override
  String get loginRequiredField => 'Please fill in this field';

  @override
  String get navHome => 'Home';

  @override
  String get navTeam => 'Team';

  @override
  String get navTraining => 'Training';

  @override
  String get navMatches => 'Matches';

  @override
  String get navProfile => 'Profile';

  @override
  String homeGreeting(String name, String title) {
    return 'Hi, $name · $title';
  }

  @override
  String get announcements => 'Announcements';

  @override
  String get announcementsEmpty => 'No announcements';

  @override
  String get audienceAll => 'Everyone';

  @override
  String get audiencePlayers => 'Players';

  @override
  String get nextMatch => 'Next match';

  @override
  String get nextTraining => 'Next training';

  @override
  String get noUpcomingMatch => 'No match scheduled';

  @override
  String get noUpcomingTraining => 'No training scheduled';

  @override
  String get noUpcomingSessions => 'No sessions scheduled';

  @override
  String get noPastSessions => 'No past sessions';

  @override
  String get noStandings => 'The league table hasn\'t been entered yet';

  @override
  String get noCupMatches => 'No cup matches yet';

  @override
  String get noRules => 'The rules haven\'t been published yet';

  @override
  String get configMissingTitle => 'Connection settings missing';

  @override
  String get configMissingBody =>
      'The app can\'t find the Supabase address and key. The administrator must set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY and rebuild the app.';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String get competitionLeague => 'League';

  @override
  String get competitionCup => 'Cup';

  @override
  String meetTime(String time) {
    return 'Meet at $time';
  }

  @override
  String get coachNote => 'Coach\'s note';

  @override
  String attendanceSummary(int yes, int no, int none) {
    return '$yes coming · $no not · $none no reply';
  }

  @override
  String get rsvpYes => 'I\'m coming';

  @override
  String get rsvpNo => 'Can\'t make it';

  @override
  String get teamSearchHint => 'Search members';

  @override
  String get filterAll => 'All';

  @override
  String get filterStaff => 'Management';

  @override
  String get filterPlayers => 'Players';

  @override
  String get sectionStaff => 'Management & coaching staff';

  @override
  String get noMembersFound => 'No members found';

  @override
  String get positionGoalkeepers => 'Goalkeepers';

  @override
  String get positionDefenders => 'Defenders';

  @override
  String get positionMidfielders => 'Midfielders';

  @override
  String get positionForwards => 'Forwards';

  @override
  String get positionNone => 'No position';

  @override
  String get positionGoalkeeper => 'Goalkeeper';

  @override
  String get positionDefender => 'Defender';

  @override
  String get positionMidfielder => 'Midfielder';

  @override
  String get positionForward => 'Forward';

  @override
  String get positionCentreBack => 'Centre-back';

  @override
  String get positionFullBack => 'Full-back';

  @override
  String get positionDefensiveMidfielder => 'Defensive midfielder';

  @override
  String get positionCentralMidfielder => 'Central midfielder';

  @override
  String get positionAttackingMidfielder => 'Attacking midfielder';

  @override
  String get positionWinger => 'Winger';

  @override
  String get positionStriker => 'Striker';

  @override
  String get levelAdmin => 'Admin';

  @override
  String get levelCoach => 'Coach';

  @override
  String get levelCaptain => 'Captain';

  @override
  String get levelPlayer => 'Player';

  @override
  String get levelStaff => 'Staff';

  @override
  String get levelSpectator => 'Spectator';

  @override
  String get spectatorBanner =>
      'Spectator mode · view only, changes are not saved';

  @override
  String get spectatorReadOnly =>
      'Spectator mode: you can see everything, but no change is saved.';

  @override
  String get tagCaptain => 'Captain';

  @override
  String get tagInjured => 'Injured';

  @override
  String get tagSuspended => 'Suspended';

  @override
  String playerStatsLine(int matches, int goals) {
    return '$matches matches · $goals goals';
  }

  @override
  String get callMember => 'Call';

  @override
  String callingNumber(String phone) {
    return 'Calling $phone';
  }

  @override
  String get legendTraining => 'Training';

  @override
  String get legendMatch => 'Match';

  @override
  String get myAttendance => 'My attendance';

  @override
  String attendedOf(int attended, int total) {
    return '$attended of $total sessions';
  }

  @override
  String get notCountedInAttendance =>
      'Management and staff members are not counted in attendance.';

  @override
  String get upcomingSessions => 'Upcoming sessions';

  @override
  String get pastSessions => 'Past sessions';

  @override
  String get newSession => 'New';

  @override
  String get present => 'Present';

  @override
  String get absent => 'Absent';

  @override
  String presentCount(int count) {
    return '$count present';
  }

  @override
  String get whoIsComing => 'Who\'s coming';

  @override
  String get sendReminder => 'Remind';

  @override
  String reminderSent(int count) {
    return 'Reminder sent to $count members';
  }

  @override
  String timeRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get inSquad => 'You\'re in the squad';

  @override
  String get notInSquad => 'You\'re not in the squad';

  @override
  String get squadNotAnnounced => 'The squad hasn\'t been announced yet';

  @override
  String get standings => 'Standings';

  @override
  String get standingsPos => '#';

  @override
  String get standingsTeam => 'TEAM';

  @override
  String get standingsPlayed => 'P';

  @override
  String get standingsWon => 'W';

  @override
  String get standingsDrawn => 'D';

  @override
  String get standingsLost => 'L';

  @override
  String get standingsPoints => 'Pts';

  @override
  String get results => 'Results';

  @override
  String get noResults => 'No results yet';

  @override
  String get resultWin => 'W';

  @override
  String get resultDraw => 'D';

  @override
  String get resultLoss => 'L';

  @override
  String get cupRun => 'Cup run';

  @override
  String get teamCards => 'Team cards';

  @override
  String get addCard => 'Add';

  @override
  String get noCards => 'No cards';

  @override
  String minuteShort(int minute) {
    return '$minute\'';
  }

  @override
  String get cardFormTitle => 'New card';

  @override
  String get cardPlayer => 'Player';

  @override
  String get cardMatch => 'Match';

  @override
  String get cardMinute => 'Minute';

  @override
  String get cardType => 'Type';

  @override
  String get cardYellow => 'Yellow';

  @override
  String get cardRed => 'Red';

  @override
  String get cardReason => 'Reason';

  @override
  String get cardNote => 'Note (optional)';

  @override
  String get cardMinuteInvalid => 'Enter a minute from 1 to 130';

  @override
  String get cardSaved => 'Card recorded';

  @override
  String versus(String opponent) {
    return 'vs $opponent';
  }

  @override
  String get statMatches => 'Matches';

  @override
  String get statGoals => 'Goals';

  @override
  String get statCards => 'Cards';

  @override
  String get statAttendance => 'Attendance';

  @override
  String get latestAnnouncements => 'Latest announcements';

  @override
  String get myCards => 'My cards';

  @override
  String get cleanRecord => 'No cards. Well done!';

  @override
  String suspensionWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more yellows = suspension',
      one: '1 more yellow = suspension',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Settings';

  @override
  String get teamRules => 'Team rules';

  @override
  String get rulesAccepted => 'Accepted';

  @override
  String get rulesPending => 'Pending';

  @override
  String get notifications => 'Notifications';

  @override
  String get language => 'Language';

  @override
  String get changePassword => 'Change password';

  @override
  String get manageMembers => 'Manage members and roles';

  @override
  String get logout => 'Log out';

  @override
  String get debugSwitchRole => 'Switch role (debug)';

  @override
  String shirtAndPosition(int number, String position) {
    return '#$number · $position';
  }

  @override
  String rulesVersion(String version, String date) {
    return 'Version $version · $date';
  }

  @override
  String get rulesAcceptCheckbox => 'I have read and accept';

  @override
  String get rulesAcceptButton => 'Accept';

  @override
  String rulesAcceptedOn(String date) {
    return 'You accepted the rules on $date';
  }

  @override
  String get manage => 'Management';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get saved => 'Saved';

  @override
  String get deleted => 'Deleted';

  @override
  String get invalidNumber => 'Invalid number';

  @override
  String get confirmDeleteTitle => 'Delete?';

  @override
  String confirmDeleteBody(String name) {
    return 'Delete \"$name\"? This can\'t be undone.';
  }

  @override
  String get tileMembersCoach => 'Players';

  @override
  String get tileOpponents => 'Opponents';

  @override
  String get membersNew => 'New member';

  @override
  String get playersNew => 'New player';

  @override
  String get memberEdit => 'Edit member';

  @override
  String get fieldFullName => 'Full name';

  @override
  String get fieldTitle => 'Title (e.g. President, Player)';

  @override
  String get fieldLevel => 'Role in the app';

  @override
  String get fieldShirtNumber => 'Shirt number';

  @override
  String get fieldPosition => 'Position';

  @override
  String get fieldPhone => 'Phone';

  @override
  String get fieldInjured => 'Injured';

  @override
  String get shirtNumberRange => 'From 1 to 99';

  @override
  String get sendInvite => 'Send an invite email';

  @override
  String get sendInviteHint =>
      'Instead of a temporary password. Needs email (SMTP) set up in Supabase.';

  @override
  String get coachCreatesPlayersOnly =>
      'As a coach you create and edit players only.';

  @override
  String get tempPasswordTitle => 'Temporary password';

  @override
  String tempPasswordBody(String name) {
    return 'Give this password to $name. It is shown only now. They\'ll choose their own at first login.';
  }

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get done => 'Done';

  @override
  String inviteSent(String email) {
    return 'Invite sent to $email';
  }

  @override
  String get resetPassword => 'New temporary password';

  @override
  String resetPasswordConfirm(String name) {
    return '$name\'s current password will stop working.';
  }

  @override
  String get deactivate => 'Deactivate';

  @override
  String get reactivate => 'Reactivate';

  @override
  String get inactive => 'Inactive';

  @override
  String get showInactive => 'Show inactive';

  @override
  String deleteMemberBody(String name) {
    return '$name\'s account will be deleted together with their attendance, cards and goals. To keep their history, deactivate them instead.';
  }

  @override
  String get noPosition => 'No position';

  @override
  String get mustChangePasswordBadge => 'Awaiting new password';

  @override
  String get trainingNew => 'New training';

  @override
  String get trainingEdit => 'Edit training';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldStart => 'Start';

  @override
  String get fieldEnd => 'End';

  @override
  String get fieldPlace => 'Place';

  @override
  String get fieldFocus => 'Focus';

  @override
  String get endBeforeStart => 'The end must be after the start';

  @override
  String get cancelSession => 'Cancel session';

  @override
  String get restoreSession => 'Restore';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get markPresence => 'Attendance';

  @override
  String get presenceUnknown => 'Not recorded';

  @override
  String get matchNew => 'New match';

  @override
  String get matchEdit => 'Edit match';

  @override
  String get fieldCompetition => 'Competition';

  @override
  String get fieldRound => 'Round';

  @override
  String get fieldOpponent => 'Opponent';

  @override
  String get homeGame => 'Home game';

  @override
  String get fieldVenue => 'Venue';

  @override
  String get fieldMeetTime => 'Meeting time';

  @override
  String get fieldSeason => 'Season';

  @override
  String get noOpponentsYet => 'Add opponents first (Management → Opponents).';

  @override
  String get squad => 'Squad';

  @override
  String get squadEdit => 'Pick the squad';

  @override
  String get squadPublish => 'Publish';

  @override
  String get squadUnpublish => 'Unpublish';

  @override
  String get squadPublishedBadge => 'Published';

  @override
  String get squadDraftBadge => 'Draft';

  @override
  String squadCount(int count) {
    return '$count players';
  }

  @override
  String get playedLabel => 'Played';

  @override
  String get score => 'Score';

  @override
  String get ourGoals => 'Us';

  @override
  String get theirGoals => 'Opponent';

  @override
  String get clearScore => 'Clear score';

  @override
  String get goalsAssists => 'Goals & assists';

  @override
  String get eventGoal => 'Goal';

  @override
  String get eventAssist => 'Assist';

  @override
  String get noEvents => 'No goals recorded';

  @override
  String get editCard => 'Edit card';

  @override
  String get minuteOptional => 'Minute (optional)';

  @override
  String get opponentNew => 'New opponent';

  @override
  String get opponentEdit => 'Edit opponent';

  @override
  String get fieldTeamName => 'Team name';

  @override
  String get fieldShortName => 'Short name (optional)';

  @override
  String get teamCrest => 'Team crest';

  @override
  String get teamCrestChange => 'Change image';

  @override
  String get teamCrestRemove => 'Remove';

  @override
  String get teamCrestHint =>
      'PNG or JPG. A square image with a transparent or white background works best. Without an image the team\'s initial is shown.';

  @override
  String get ourTeamBadge => 'Our team';

  @override
  String get standingNew => 'Add team';

  @override
  String get standingEdit => 'Edit row';

  @override
  String get fieldGoalsFor => 'Goals for';

  @override
  String get fieldGoalsAgainst => 'Goals against';

  @override
  String get fieldStandingPosition => 'Table position';

  @override
  String pointsAuto(int points) {
    return 'Points: $points (3 × wins + draws)';
  }

  @override
  String get playedMismatch => 'Played must equal wins + draws + losses';

  @override
  String get allTeamsInTable => 'Every team is already in the table';

  @override
  String get announcementNew => 'New announcement';

  @override
  String get fieldAnnTitle => 'Title';

  @override
  String get fieldAnnBody => 'Text';

  @override
  String get fieldAudience => 'For';

  @override
  String get sectionNew => 'New section';

  @override
  String get sectionEdit => 'Edit section';

  @override
  String get fieldSectionTitle => 'Section title';

  @override
  String get fieldSectionBody => 'Text';

  @override
  String get moveUp => 'Move up';

  @override
  String get moveDown => 'Move down';

  @override
  String get publishVersion => 'Publish a new version';

  @override
  String get publishVersionBody =>
      'Every member will have to accept the rules again.';

  @override
  String get fieldVersion => 'Version (e.g. 2.0)';

  @override
  String get rulesEditHint =>
      'Changes here fix the current version. To ask everyone to accept again, publish a new version.';

  @override
  String versionPublished(String version) {
    return 'Version $version published';
  }

  @override
  String get yellowsSetting => 'Yellow cards for a suspension';

  @override
  String get yellowsSettingHint =>
      'After this many yellows a player misses the next match.';

  @override
  String get details => 'Details';

  @override
  String get tabSchedule => 'Schedule';

  @override
  String get tabNext => 'Next';

  @override
  String get tabExercises => 'Exercises';

  @override
  String get tabPlayers => 'Players';

  @override
  String get tabMyStats => 'My stats';

  @override
  String get viewWeek => 'Week';

  @override
  String get viewMonth => 'Months';

  @override
  String weekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get thisWeek => 'This week';

  @override
  String get noSessionsThisWeek => 'No training this week';

  @override
  String get weeklyTemplates => 'Weekly schedule';

  @override
  String get templateNew => 'New weekly slot';

  @override
  String get templateEdit => 'Edit weekly slot';

  @override
  String get fieldWeekday => 'Day';

  @override
  String get fieldValidFrom => 'Valid from';

  @override
  String get fieldValidTo => 'Valid until (optional)';

  @override
  String get templateActive => 'Active';

  @override
  String get noTemplates => 'No weekly slots yet. Add e.g. Monday 19:30.';

  @override
  String get generateSchedule => 'Create schedule';

  @override
  String get generateScheduleBody =>
      'Creates the sessions of every weekly slot in the range you choose. Existing ones (including moved, cancelled or deleted) are left alone.';

  @override
  String generatedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions created',
      one: '1 session created',
      zero: 'No new sessions needed',
    );
    return '$_temp0';
  }

  @override
  String get moveSession => 'Move';

  @override
  String get moveSessionTitle => 'Move training';

  @override
  String movedFrom(String date) {
    return 'Moved from $date';
  }

  @override
  String get cancelReasonTitle => 'Cancel training';

  @override
  String get cancelReasonField => 'Reason (players will see it)';

  @override
  String cancelledWithReason(String reason) {
    return 'Cancelled: $reason';
  }

  @override
  String get playersNotified => 'Players were notified with an announcement';

  @override
  String get sessionPlan => 'Session plan';

  @override
  String get planNotPublished => 'The plan hasn\'t been published yet';

  @override
  String get planEmpty => 'No exercises in the plan';

  @override
  String get addExercise => 'Add exercise';

  @override
  String get copyPlan => 'Copy plan from a previous session';

  @override
  String get noPreviousPlans => 'No previous session with a plan';

  @override
  String planTotal(int planned, int length) {
    return 'Total $planned of $length minutes';
  }

  @override
  String get planTooLong => 'The plan is longer than the session';

  @override
  String get publishPlan => 'Publish to players';

  @override
  String get planPublishedBadge => 'Published';

  @override
  String get planDraftBadge => 'Draft';

  @override
  String expectedPlayers(int count) {
    return '$count expected';
  }

  @override
  String needsPlayers(int min, int expected) {
    return 'Needs $min+, $expected expected';
  }

  @override
  String tooManyPlayers(int max, int expected) {
    return 'Up to $max players, $expected expected';
  }

  @override
  String get alternatives => 'Alternatives:';

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String get durationOverride => 'Duration (minutes)';

  @override
  String get planNotes => 'Notes';

  @override
  String get noNextSession => 'No upcoming training';

  @override
  String get exerciseNew => 'New exercise';

  @override
  String get exerciseEdit => 'Edit exercise';

  @override
  String get exerciseSearch => 'Search exercises';

  @override
  String get allCategories => 'All';

  @override
  String get noExercises => 'No exercises yet';

  @override
  String get showArchived => 'Show archived';

  @override
  String get archived => 'Archived';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Restore from archive';

  @override
  String get exerciseArchivedInstead =>
      'The exercise is used in plans, so it was archived instead of deleted';

  @override
  String get fieldExerciseName => 'Exercise name';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldDescription => 'How to run it';

  @override
  String get fieldPurpose => 'Why we do it';

  @override
  String get fieldBenefits => 'Where it helps us';

  @override
  String get fieldDuration => 'Duration (minutes)';

  @override
  String get fieldMinPlayers => 'Min players';

  @override
  String get fieldMaxPlayers => 'Max (optional)';

  @override
  String get fieldIntensity => 'Intensity';

  @override
  String get fieldEquipment => 'Equipment';

  @override
  String get fieldMedia => 'Video or image';

  @override
  String get mediaNone => 'None';

  @override
  String get mediaYoutube => 'YouTube';

  @override
  String get mediaImage => 'Image';

  @override
  String get fieldYoutubeUrl => 'YouTube link';

  @override
  String get invalidYoutube => 'Not a valid YouTube link';

  @override
  String get pickImage => 'Choose image';

  @override
  String get changeImage => 'Change image';

  @override
  String get imageRequired => 'Choose an image';

  @override
  String get watchOnYoutube => 'Watch on YouTube';

  @override
  String players(int min, String max) {
    return '$min–$max players';
  }

  @override
  String get intensityLow => 'Low';

  @override
  String get intensityMedium => 'Medium';

  @override
  String get intensityHigh => 'High';

  @override
  String get catWarmup => 'Warm-up';

  @override
  String get catTechnique => 'Technique';

  @override
  String get catTactics => 'Tactics';

  @override
  String get catFitness => 'Fitness';

  @override
  String get catSetPieces => 'Set pieces';

  @override
  String get catGoalkeepers => 'Goalkeepers';

  @override
  String get catCooldown => 'Cool-down';

  @override
  String get playersViewSession => 'Session';

  @override
  String get playersViewPlayers => 'Players';

  @override
  String get playersViewTeam => 'Team';

  @override
  String get comingList => 'Coming';

  @override
  String get notComingList => 'Not coming';

  @override
  String get noReplyList => 'No reply';

  @override
  String get reminderTitle => 'Training reminder';

  @override
  String reminderBody(String date) {
    return 'Let us know if you\'re coming to training on $date.';
  }

  @override
  String get reminderPosted => 'The reminder was posted as an announcement';

  @override
  String get sortByName => 'Name';

  @override
  String get sortBySeason => 'Season %';

  @override
  String get sortByLast4 => '4 wks %';

  @override
  String get statSeason => 'Season';

  @override
  String get statLast4 => 'Last 4 weeks';

  @override
  String get statStreak => 'Current streak';

  @override
  String get statLastAbsence => 'Last absence';

  @override
  String get statResponseRate => 'Answers on time';

  @override
  String get statNoShows => 'Said yes, didn\'t come';

  @override
  String get statMatchesPlayed => 'Matches played';

  @override
  String attendedOfTotal(int attended, int total) {
    return '$attended/$total';
  }

  @override
  String get noStatsYet => 'No completed training sessions this season yet';

  @override
  String get teamAverage => 'Average attendance per session';

  @override
  String get weeklyTrend => 'Weekly trend';

  @override
  String get byWeekday => 'By weekday';

  @override
  String get leaderboard => 'Top attendance';

  @override
  String get atRisk => 'At risk (<50% over 4 weeks)';

  @override
  String get nobodyAtRisk => 'Nobody at risk 👍';

  @override
  String percent(String value) {
    return '$value%';
  }

  @override
  String get notAPlayerStats =>
      'Statistics are for players with a shirt number only.';

  @override
  String get rsvpLate => 'I\'ll be late';

  @override
  String get lateEtaTitle => 'Roughly what time will you arrive?';

  @override
  String get lateEtaSkip => 'No time';

  @override
  String lateEtaShort(String time) {
    return 'around $time';
  }

  @override
  String get absenceTitle => 'Why can\'t you come?';

  @override
  String get reasonInjury => 'Injury';

  @override
  String get reasonWork => 'Work';

  @override
  String get reasonSchool => 'School / studies';

  @override
  String get reasonPersonal => 'Personal';

  @override
  String get reasonOther => 'Other';

  @override
  String get absenceComment => 'Comment (optional)';

  @override
  String get absenceVisibleTo => 'Only the coach and the admin see the reason.';

  @override
  String rsvpLocked(int hours) {
    return 'Answers closed $hours hours before the start. Contact the coach.';
  }

  @override
  String get answerYes => 'Coming';

  @override
  String get answerLate => 'Late';

  @override
  String get answerNo => 'Not coming';

  @override
  String get answerNone => 'No answer';

  @override
  String get myAnswer => 'My answer';

  @override
  String get whatToBring => 'What to bring';

  @override
  String get fieldBringNotes => 'What players should bring';

  @override
  String get planComing => 'The coach will announce the plan';

  @override
  String countdownHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count hours',
      one: 'in 1 hour',
    );
    return '$_temp0';
  }

  @override
  String get addToCalendar => 'Add to calendar';

  @override
  String get exportAllIcs => 'Whole schedule to calendar';

  @override
  String get icsCopied => 'Calendar copied. Paste it into an .ics file.';

  @override
  String get icsDownloaded => 'Calendar file downloaded';

  @override
  String get usedInSessions => 'In which sessions';

  @override
  String get notInUpcoming => 'Not in an upcoming session\'s plan';

  @override
  String teamComparison(String value) {
    return 'Team: $value';
  }

  @override
  String get bestStreak => 'Best streak';

  @override
  String get mySeason => 'My season';

  @override
  String get legendPresent => 'Present';

  @override
  String get legendAbsent => 'Absent';

  @override
  String get legendExcused => 'Excused';

  @override
  String get legendCancelled => 'Cancelled';

  @override
  String get legendUpcoming => 'Upcoming';

  @override
  String get myGoalsAssists => 'Goals / assists';

  @override
  String get badgesTitle => 'Badges';

  @override
  String get badgeStreak10 => '10 in a row';

  @override
  String get badgeFullMonth => '100% in a month';

  @override
  String get badgeAlwaysAnswers => 'Always answers';

  @override
  String get badgeIronMan => '30 sessions';

  @override
  String get noBadgesYet => 'Badges come with your attendance';

  @override
  String get rsvpLockSetting => 'Answers close';

  @override
  String get rsvpLockHint =>
      'How many hours before a session players can no longer answer.';

  @override
  String hoursValue(int count) {
    return '$count hours';
  }

  @override
  String get lockNeeds0007 => 'Needs SQL 0007 in Supabase.';

  @override
  String get watchVideo => 'Watch the video';

  @override
  String get playerProfileTitle => 'Player profile';

  @override
  String get myPlayerCard => 'My player card';

  @override
  String get heightLabel => 'Height';

  @override
  String get weightLabel => 'Weight';

  @override
  String get heightUnit => 'cm';

  @override
  String get weightUnit => 'kg';

  @override
  String get preferredFootLabel => 'Preferred foot';

  @override
  String get footRight => 'Right';

  @override
  String get footLeft => 'Left';

  @override
  String get footBoth => 'Both';

  @override
  String get memberSinceLabel => 'At the club since';

  @override
  String yearsAtClub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
      zero: 'less than a year',
    );
    return '$_temp0';
  }

  @override
  String get positionsTitle => 'Positions';

  @override
  String get favouritePositions => 'Favourite positions';

  @override
  String get alternativePositions => 'Alternative positions';

  @override
  String get noPositionsSet => 'None';

  @override
  String get playerStatsTitle => 'Statistics';

  @override
  String seasonLabel(String season) {
    return 'Season $season';
  }

  @override
  String get allTimeLabel => 'All time';

  @override
  String get statAssists => 'Assists';

  @override
  String get goalsPerMatch => 'Goals per match';

  @override
  String get goalContributions => 'Goal contributions';

  @override
  String get yellowCards => 'Yellow cards';

  @override
  String get redCards => 'Red cards';

  @override
  String get editPlayerProfile => 'Edit profile';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get photoUpdated => 'Photo updated';

  @override
  String heightInvalid(int min, int max) {
    return 'Enter a height from $min to $max cm';
  }

  @override
  String weightInvalid(int min, int max) {
    return 'Enter a weight from $min to $max kg';
  }

  @override
  String get footNotSet => 'Not set';

  @override
  String get pickJoinDate => 'Pick a date';

  @override
  String get positionsEditHint =>
      'Tap a position on the pitch: once for favourite, again for alternative, a third time to clear it.';

  @override
  String get clubFieldsCoachOnly =>
      'Positions and the date joined are set by the coach.';

  @override
  String get positionStateFavourite => 'favourite';

  @override
  String get positionStateAlternative => 'alternative';

  @override
  String get positionStateNone => 'not selected';

  @override
  String get posAbbrGoalkeeper => 'GK';

  @override
  String get posAbbrCentreBack => 'CB';

  @override
  String get posAbbrFullBack => 'FB';

  @override
  String get posAbbrDefensiveMidfielder => 'DM';

  @override
  String get posAbbrCentralMidfielder => 'CM';

  @override
  String get posAbbrAttackingMidfielder => 'AM';

  @override
  String get posAbbrWinger => 'W';

  @override
  String get posAbbrStriker => 'ST';

  @override
  String get playerNotFound => 'Player not found';

  @override
  String get lineup => 'Lineup';

  @override
  String get lineupEditTitle => 'Match lineup';

  @override
  String get lineupViewTitle => 'Match squad';

  @override
  String get lineupStarting => 'Starting eleven';

  @override
  String get lineupSubstitutes => 'Substitutes';

  @override
  String get lineupNotInSquad => 'Not in the squad';

  @override
  String get lineupFormation => 'Formation';

  @override
  String get lineupResetPositions => 'Formation positions';

  @override
  String get lineupResetPositionsHint =>
      'The cards go back to the formation\'s positions';

  @override
  String get lineupPublish => 'Publish to the players';

  @override
  String get lineupUpdatePublished => 'Update the published lineup';

  @override
  String get lineupSaveDraft => 'Save draft';

  @override
  String get lineupStatusDraft => 'Draft · the players can\'t see it';

  @override
  String get lineupStatusUnsavedDraft => 'Draft · unsaved changes';

  @override
  String get lineupStatusPublished => 'Published · the players can see it';

  @override
  String get lineupStatusUnpublishedChanges => 'Changes not published yet';

  @override
  String lineupOnPitch(int count) {
    return '$count/11';
  }

  @override
  String get lineupDragHint =>
      'Drag a card to move it, or drop it on another player to swap them. Two taps work too: tap one card, then the other.';

  @override
  String get lineupAddHint =>
      'Drag a player to the substitutes or to an empty place, or tap them to add them to the substitutes.';

  @override
  String get lineupBenchEmpty => 'Drag players here';

  @override
  String get lineupNobodyOut => 'Every player is in the squad';

  @override
  String get lineupFitFavourite => 'Favourite position';

  @override
  String get lineupFitAlternative => 'Alternative position';

  @override
  String get lineupFitOther => 'Other position';

  @override
  String get lineupPitchFull =>
      'The eleven is full. Drop the card on a player to swap them.';

  @override
  String get lineupPublished => 'The lineup is published';

  @override
  String get lineupShortTitle => 'Fewer than 11';

  @override
  String lineupShortBody(int count) {
    return 'The starting eleven has $count players. Publish it like this?';
  }

  @override
  String get lineupDiscardTitle => 'Discard the changes?';

  @override
  String get lineupDiscardBody => 'The lineup has changes that weren\'t saved.';

  @override
  String get lineupDiscard => 'Leave without saving';

  @override
  String get lineupYouStart => 'You\'re in the starting eleven';

  @override
  String get lineupYouSub => 'You\'re on the bench';

  @override
  String get lineupYouOut => 'You\'re not in the squad this time';

  @override
  String lineupYourPosition(String position) {
    return 'Position: $position';
  }

  @override
  String get lineupNoPitch =>
      'The coach announced the squad without a starting eleven.';

  @override
  String get lineupSquadTitle => 'Squad';

  @override
  String get lineupSee => 'See the squad';

  @override
  String get lineupCaptainAbbr => 'C';

  @override
  String get cupPhaseA => 'Phase A';

  @override
  String get cupPhaseB => 'Phase B';

  @override
  String get cupFinalFour => 'Final 4';

  @override
  String get cupTable => 'Cup table';

  @override
  String get cupTableHint =>
      'Phases A and B together, one round. The top 3 go to the Final 4.';

  @override
  String get cupOurMatches => 'Our matches';

  @override
  String get cupOtherResults => 'Other matches';

  @override
  String get cupNoMatchesInPhase => 'No matches in this phase yet';

  @override
  String get finalFourSeeded => 'Already in the Final 4';

  @override
  String finalFourPlace(int position) {
    return 'No. $position in the table';
  }

  @override
  String get finalFourTbd => 'To be decided';

  @override
  String get finalFourProvisional =>
      'Based on the current table, until phase B ends.';

  @override
  String get fieldCupPhase => 'Phase';

  @override
  String get manageCup => 'Cup';

  @override
  String get cupResultNew => 'New result';

  @override
  String get cupResultEdit => 'Result';

  @override
  String get fieldHomeTeam => 'Home team';

  @override
  String get fieldAwayTeam => 'Away team';

  @override
  String get fieldHomeScore => 'Home goals';

  @override
  String get fieldAwayScore => 'Away goals';

  @override
  String get cupResultsHint =>
      'Enter the matches between other teams here. Our own matches go in Matches, with a cup phase. The table is worked out from all of them.';

  @override
  String get finalFourSeedField => 'Team already in the Final 4';

  @override
  String get noneOption => 'None';

  @override
  String get cupSameTeam => 'Pick two different teams';

  @override
  String get cupScoreBoth => 'Enter both scores or neither';

  @override
  String get noCupResults => 'No results yet';

  @override
  String get navEquipment => 'Kit';

  @override
  String get equipmentByPlayer => 'By player';

  @override
  String get equipmentByItem => 'By item';

  @override
  String get equipmentItems => 'Kinds of kit';

  @override
  String get equipmentItemNew => 'New item';

  @override
  String get equipmentItemEdit => 'Edit item';

  @override
  String get equipmentItemName => 'Name (e.g. Windbreaker, Bag)';

  @override
  String get equipmentItemDescription => 'Description (optional)';

  @override
  String get equipmentItemArchived =>
      'Players have received this item, so it was kept as \"No longer handed out\".';

  @override
  String get equipmentArchivedBadge => 'No longer handed out';

  @override
  String get equipmentArchivedSection => 'No longer handed out';

  @override
  String get equipmentRestore => 'Restore';

  @override
  String get equipmentNoItems =>
      'No items yet. Add the first one, e.g. \"Bag\".';

  @override
  String get equipmentNoItemsCoach => 'The admin hasn\'t added any kit yet.';

  @override
  String get equipmentMineEmpty => 'No kit has been recorded for you yet.';

  @override
  String get equipmentNone => 'Nothing received yet';

  @override
  String get equipmentGive => 'Hand out';

  @override
  String get equipmentGiveTitle => 'Hand out kit';

  @override
  String get equipmentEditIssue => 'Edit hand-out';

  @override
  String get equipmentFieldItem => 'Item';

  @override
  String get equipmentFieldPlayers => 'Players';

  @override
  String get equipmentFieldSize => 'Size (e.g. M, XL, 42)';

  @override
  String get equipmentFieldQuantity => 'Quantity';

  @override
  String get equipmentFieldGivenOn => 'Date given';

  @override
  String get equipmentFieldNote => 'Note (optional)';

  @override
  String get equipmentPickAtLeastOne => 'Pick at least one player';

  @override
  String get equipmentSelectAll => 'All';

  @override
  String get equipmentSelectNone => 'None';

  @override
  String equipmentGivenOn(String date) {
    return 'Given $date';
  }

  @override
  String equipmentReturnedOn(String date) {
    return 'Returned $date';
  }

  @override
  String get equipmentMarkReturned => 'Mark as returned';

  @override
  String get equipmentUndoReturn => 'Still has it';

  @override
  String get equipmentHasNow => 'Has now';

  @override
  String get equipmentReturnedSection => 'Returned';

  @override
  String get equipmentSearch => 'Search player';

  @override
  String equipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'Nothing',
    );
    return '$_temp0';
  }

  @override
  String equipmentHolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players have it',
      one: '1 player has it',
      zero: 'Nobody has it',
    );
    return '$_temp0';
  }

  @override
  String equipmentGivenToCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recorded for $count players',
      one: 'Recorded for 1 player',
    );
    return '$_temp0';
  }

  @override
  String get matchAttendance => 'Match attendance';

  @override
  String matchRsvpDeadline(String when) {
    return 'Answer by $when';
  }

  @override
  String matchRsvpLocked(int hours) {
    return 'Answers closed $hours hours before kickoff. Contact the coach.';
  }

  @override
  String get matchRsvpPrompt => 'Are you coming? Tap to answer';

  @override
  String matchMyAnswer(String answer) {
    return 'Your answer: $answer';
  }

  @override
  String get attendancePrivateNote =>
      'Only the coach, the management and the captain see who is coming.';

  @override
  String get attendanceNames => 'Names';

  @override
  String get leagueCountTitle => 'Keep counting from here';

  @override
  String get leagueCountOffHint =>
      'The table is now typed in by hand. Turn this on to enter starting points (e.g. after the first round) and have new results added automatically.';

  @override
  String get leagueCountOnHint =>
      'The numbers below are the starting table. League matches after the date are added automatically: ours from Matches, the other teams\' from the rounds further down.';

  @override
  String get leagueCountedUntil => 'The starting table counts matches up to';

  @override
  String get leagueBaselineHeader => 'Starting table';

  @override
  String get leagueResultTooEarly =>
      'This date is inside the starting table: the matches will show in the results but won\'t count in the points again.';

  @override
  String get leagueTablePreview => 'The table as everyone sees it';

  @override
  String get fieldPlayed => 'Played';

  @override
  String get fieldPoints => 'Points';

  @override
  String get playedTooFew => 'Fewer than W + D + L';

  @override
  String get standingBreakdownHint =>
      'If you don\'t know the wins, draws, losses and goals, leave them at 0 and fill in only played and points.';

  @override
  String get leagueRoundsHeader => 'Rounds';

  @override
  String get leagueRoundNew => 'New round';

  @override
  String get leagueRoundEdit => 'Edit';

  @override
  String get leagueRoundsHint =>
      'Create the round with the other teams\' matches, without scores if they haven\'t been played yet. Once played, tap each match, type the score and tap Save: the points are added automatically. «Edit» changes the whole round.';

  @override
  String get leagueRoundAddMatch => 'Add match';

  @override
  String get leagueRoundTeamTwice => 'This team already plays in another match';

  @override
  String get leagueRoundEmpty => 'Add at least one match';

  @override
  String leagueRoundMatch(int n) {
    return 'Match $n';
  }

  @override
  String roundLabelDefault(int n) {
    return 'Round $n';
  }

  @override
  String get roundResults => 'Round results';

  @override
  String get roundMatchHeader => 'MATCH';

  @override
  String get roundScoreHeader => 'SCORE';

  @override
  String get scoreEditTitle => 'Match score';

  @override
  String get scoreEditHint =>
      'Leave both empty if the match hasn\'t been played. Saving updates the table.';

  @override
  String get scoreEditTapHint => 'Tap a match to enter or change its score.';

  @override
  String get teamViewList => 'List view';

  @override
  String get teamViewCards => 'Card view';

  @override
  String cardHeightMeters(String meters) {
    return '$meters m';
  }

  @override
  String cardWeightKg(int kg) {
    return '$kg kg';
  }
}
