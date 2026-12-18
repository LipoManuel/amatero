// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class AppLocalizationsEl extends AppLocalizations {
  AppLocalizationsEl([String locale = 'el']) : super(locale);

  @override
  String get appTitle => 'AMATERO · ΣΩΜΑΤΕΙΟ';

  @override
  String get ourTeamName => 'Σωματείο';

  @override
  String get founded => 'Ιδρ. 1936';

  @override
  String get langEl => 'ΕΛ';

  @override
  String get langEn => 'EN';

  @override
  String get comingSoon => 'Έρχεται σύντομα';

  @override
  String get save => 'Αποθήκευση';

  @override
  String get cancel => 'Άκυρο';

  @override
  String get genericError => 'Κάτι πήγε στραβά. Δοκίμασε ξανά.';

  @override
  String get loginSubtitle => 'Η εφαρμογή της ομάδας';

  @override
  String get loginEmailLabel => 'Email';

  @override
  String get loginInvalidEmail => 'Γράψε ένα έγκυρο email';

  @override
  String get loginFailed => 'Λάθος email ή κωδικός';

  @override
  String get loginInactive =>
      'Ο λογαριασμός σου δεν είναι ενεργός. Μίλα με τη διοίκηση.';

  @override
  String get resetPasswordTitle => 'Επαναφορά κωδικού';

  @override
  String get resetPasswordBody =>
      'Θα σου στείλουμε email με σύνδεσμο για να ορίσεις νέο κωδικό.';

  @override
  String get resetPasswordSend => 'Αποστολή';

  @override
  String get resetPasswordSent =>
      'Αν υπάρχει λογαριασμός με αυτό το email, σου στείλαμε σύνδεσμο.';

  @override
  String get setPasswordTitle => 'Όρισε κωδικό';

  @override
  String get setPasswordIntro =>
      'Καλώς ήρθες! Διάλεξε τον κωδικό με τον οποίο θα συνδέεσαι στην εφαρμογή.';

  @override
  String get newPasswordLabel => 'Νέος κωδικός';

  @override
  String get confirmPasswordLabel => 'Επιβεβαίωση κωδικού';

  @override
  String get passwordTooShort => 'Τουλάχιστον 8 χαρακτήρες';

  @override
  String get passwordsDontMatch => 'Οι κωδικοί δεν ταιριάζουν';

  @override
  String get setPasswordButton => 'Αποθήκευση κωδικού';

  @override
  String get rulesMustAccept =>
      'Για να συνεχίσεις, διάβασε και αποδέξου τον κανονισμό της ομάδας.';

  @override
  String get loginPasswordLabel => 'Κωδικός';

  @override
  String get loginRememberMe => 'Να με θυμάσαι';

  @override
  String get loginForgotPassword => 'Ξέχασες τον κωδικό;';

  @override
  String get loginForgotPasswordInfo =>
      'Επικοινώνησε με τη διοίκηση του συλλόγου για νέο κωδικό.';

  @override
  String get loginButton => 'Σύνδεση';

  @override
  String get loginAccountsNote =>
      'Τους λογαριασμούς τους δημιουργεί ο σύλλογος. Αν δεν έχεις, μίλα με τη διοίκηση.';

  @override
  String get loginRequiredField => 'Συμπλήρωσε αυτό το πεδίο';

  @override
  String get navHome => 'Αρχική';

  @override
  String get navTeam => 'Ομάδα';

  @override
  String get navTraining => 'Προπονήσεις';

  @override
  String get navMatches => 'Αγώνες';

  @override
  String get navProfile => 'Προφίλ';

  @override
  String homeGreeting(String name, String title) {
    return 'Γεια σου, $name · $title';
  }

  @override
  String get announcements => 'Ανακοινώσεις';

  @override
  String get announcementsEmpty => 'Δεν υπάρχουν ανακοινώσεις';

  @override
  String get audienceAll => 'Όλοι';

  @override
  String get audiencePlayers => 'Παίκτες';

  @override
  String get nextMatch => 'Επόμενος αγώνας';

  @override
  String get nextTraining => 'Επόμενη προπόνηση';

  @override
  String get noUpcomingMatch => 'Δεν έχει προγραμματιστεί αγώνας';

  @override
  String get noUpcomingTraining => 'Δεν έχει προγραμματιστεί προπόνηση';

  @override
  String get noUpcomingSessions => 'Δεν έχουν προγραμματιστεί προπονήσεις';

  @override
  String get noPastSessions => 'Δεν υπάρχουν προηγούμενες προπονήσεις';

  @override
  String get noStandings => 'Η βαθμολογία δεν έχει καταχωριστεί ακόμα';

  @override
  String get noCupMatches => 'Δεν υπάρχουν αγώνες Κυπέλλου ακόμα';

  @override
  String get noRules => 'Ο κανονισμός δεν έχει δημοσιευτεί ακόμα';

  @override
  String get configMissingTitle => 'Λείπουν οι ρυθμίσεις σύνδεσης';

  @override
  String get configMissingBody =>
      'Η εφαρμογή δεν βρίσκει τη διεύθυνση και το κλειδί του Supabase. Ο διαχειριστής πρέπει να ορίσει τα SUPABASE_URL και SUPABASE_PUBLISHABLE_KEY και να ξαναχτίσει την εφαρμογή.';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'σε $count μέρες',
      one: 'Αύριο',
      zero: 'Σήμερα',
    );
    return '$_temp0';
  }

  @override
  String get competitionLeague => 'Πρωτάθλημα';

  @override
  String get competitionCup => 'Κύπελλο';

  @override
  String meetTime(String time) {
    return 'Συγκέντρωση $time';
  }

  @override
  String get coachNote => 'Σημείωση προπονητή';

  @override
  String attendanceSummary(int yes, int no, int none) {
    return '$yes έρχονται · $no όχι · $none δεν απάντησαν';
  }

  @override
  String get rsvpYes => 'Θα έρθω';

  @override
  String get rsvpNo => 'Δεν μπορώ';

  @override
  String get teamSearchHint => 'Αναζήτηση μέλους';

  @override
  String get filterAll => 'Όλοι';

  @override
  String get filterStaff => 'Διοίκηση';

  @override
  String get filterPlayers => 'Παίκτες';

  @override
  String get sectionStaff => 'Διοίκηση & τεχνικό επιτελείο';

  @override
  String get noMembersFound => 'Δεν βρέθηκαν μέλη';

  @override
  String get positionGoalkeepers => 'Τερματοφύλακες';

  @override
  String get positionDefenders => 'Αμυντικοί';

  @override
  String get positionMidfielders => 'Μέσοι';

  @override
  String get positionForwards => 'Επιθετικοί';

  @override
  String get positionNone => 'Χωρίς θέση';

  @override
  String get positionGoalkeeper => 'Τερματοφύλακας';

  @override
  String get positionDefender => 'Αμυντικός';

  @override
  String get positionMidfielder => 'Μέσος';

  @override
  String get positionForward => 'Επιθετικός';

  @override
  String get positionCentreBack => 'Κεντρικός αμυντικός';

  @override
  String get positionFullBack => 'Πλάγιος αμυντικός';

  @override
  String get positionDefensiveMidfielder => 'Αμυντικός μέσος';

  @override
  String get positionCentralMidfielder => 'Κεντρικός μέσος';

  @override
  String get positionAttackingMidfielder => 'Επιθετικός μέσος';

  @override
  String get positionWinger => 'Εξτρέμ';

  @override
  String get positionStriker => 'Κεντρικός επιθετικός (Σέντερ φορ)';

  @override
  String get levelAdmin => 'Διαχειριστής';

  @override
  String get levelCoach => 'Προπονητής';

  @override
  String get levelCaptain => 'Αρχηγός';

  @override
  String get levelPlayer => 'Παίκτης';

  @override
  String get levelStaff => 'Στέλεχος';

  @override
  String get levelSpectator => 'Θεατής';

  @override
  String get spectatorBanner =>
      'Λειτουργία θεατή · μόνο προβολή, οι αλλαγές δεν αποθηκεύονται';

  @override
  String get spectatorReadOnly =>
      'Λειτουργία θεατή: μπορείς να δεις τα πάντα, αλλά δεν αποθηκεύεται καμία αλλαγή.';

  @override
  String get tagCaptain => 'Αρχηγός';

  @override
  String get tagInjured => 'Τραυματίας';

  @override
  String get tagSuspended => 'Τιμωρία';

  @override
  String playerStatsLine(int matches, int goals) {
    return '$matches αγώνες · $goals γκολ';
  }

  @override
  String get callMember => 'Κλήση';

  @override
  String callingNumber(String phone) {
    return 'Κλήση προς $phone';
  }

  @override
  String get legendTraining => 'Προπόνηση';

  @override
  String get legendMatch => 'Αγώνας';

  @override
  String get myAttendance => 'Η παρουσία μου';

  @override
  String attendedOf(int attended, int total) {
    return '$attended από $total προπονήσεις';
  }

  @override
  String get notCountedInAttendance =>
      'Τα μέλη της διοίκησης και του επιτελείου δεν μετράνε στις παρουσίες.';

  @override
  String get upcomingSessions => 'Επόμενες προπονήσεις';

  @override
  String get pastSessions => 'Προηγούμενες προπονήσεις';

  @override
  String get newSession => 'Νέα';

  @override
  String get present => 'Παρών';

  @override
  String get absent => 'Απών';

  @override
  String presentCount(int count) {
    return '$count παρόντες';
  }

  @override
  String get whoIsComing => 'Ποιοι έρχονται';

  @override
  String get sendReminder => 'Υπενθύμιση';

  @override
  String reminderSent(int count) {
    return 'Στάλθηκε υπενθύμιση σε $count μέλη';
  }

  @override
  String timeRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get inSquad => 'Είσαι στην αποστολή';

  @override
  String get notInSquad => 'Δεν είσαι στην αποστολή';

  @override
  String get squadNotAnnounced => 'Η αποστολή δεν έχει ανακοινωθεί ακόμα';

  @override
  String get standings => 'Βαθμολογία';

  @override
  String get standingsPos => '#';

  @override
  String get standingsTeam => 'ΟΜΑΔΑ';

  @override
  String get standingsPlayed => 'Α';

  @override
  String get standingsWon => 'Ν';

  @override
  String get standingsDrawn => 'Ι';

  @override
  String get standingsLost => 'Η';

  @override
  String get standingsPoints => 'Β';

  @override
  String get results => 'Αποτελέσματα';

  @override
  String get noResults => 'Δεν υπάρχουν αποτελέσματα ακόμα';

  @override
  String get resultWin => 'Ν';

  @override
  String get resultDraw => 'Ι';

  @override
  String get resultLoss => 'Η';

  @override
  String get cupRun => 'Πορεία στο Κύπελλο';

  @override
  String get teamCards => 'Κάρτες ομάδας';

  @override
  String get addCard => 'Καταχώρηση';

  @override
  String get noCards => 'Δεν υπάρχουν κάρτες';

  @override
  String minuteShort(int minute) {
    return '$minute΄';
  }

  @override
  String get cardFormTitle => 'Νέα κάρτα';

  @override
  String get cardPlayer => 'Παίκτης';

  @override
  String get cardMatch => 'Αγώνας';

  @override
  String get cardMinute => 'Λεπτό';

  @override
  String get cardType => 'Τύπος';

  @override
  String get cardYellow => 'Κίτρινη';

  @override
  String get cardRed => 'Κόκκινη';

  @override
  String get cardReason => 'Αιτία';

  @override
  String get cardNote => 'Σημείωση (προαιρετικά)';

  @override
  String get cardMinuteInvalid => 'Γράψε λεπτό από 1 έως 130';

  @override
  String get cardSaved => 'Η κάρτα καταχωρήθηκε';

  @override
  String versus(String opponent) {
    return 'vs $opponent';
  }

  @override
  String get statMatches => 'Αγώνες';

  @override
  String get statGoals => 'Γκολ';

  @override
  String get statCards => 'Κάρτες';

  @override
  String get statAttendance => 'Παρουσίες';

  @override
  String get latestAnnouncements => 'Τελευταίες ανακοινώσεις';

  @override
  String get myCards => 'Οι κάρτες μου';

  @override
  String get cleanRecord => 'Καμία κάρτα. Μπράβο!';

  @override
  String suspensionWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count κίτρινες ακόμα = τιμωρία',
      one: '1 κίτρινη ακόμα = τιμωρία',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Ρυθμίσεις';

  @override
  String get teamRules => 'Κανονισμός ομάδας';

  @override
  String get rulesAccepted => 'Αποδεκτός';

  @override
  String get rulesPending => 'Εκκρεμεί';

  @override
  String get notifications => 'Ειδοποιήσεις';

  @override
  String get language => 'Γλώσσα';

  @override
  String get changePassword => 'Αλλαγή κωδικού';

  @override
  String get manageMembers => 'Διαχείριση μελών και ρόλων';

  @override
  String get logout => 'Αποσύνδεση';

  @override
  String get debugSwitchRole => 'Αλλαγή ρόλου (debug)';

  @override
  String shirtAndPosition(int number, String position) {
    return '#$number · $position';
  }

  @override
  String rulesVersion(String version, String date) {
    return 'Έκδοση $version · $date';
  }

  @override
  String get rulesAcceptCheckbox => 'Διάβασα και αποδέχομαι';

  @override
  String get rulesAcceptButton => 'Αποδοχή';

  @override
  String rulesAcceptedOn(String date) {
    return 'Αποδέχτηκες τον κανονισμό στις $date';
  }

  @override
  String get manage => 'Διαχείριση';

  @override
  String get add => 'Προσθήκη';

  @override
  String get edit => 'Επεξεργασία';

  @override
  String get delete => 'Διαγραφή';

  @override
  String get saved => 'Αποθηκεύτηκε';

  @override
  String get deleted => 'Διαγράφηκε';

  @override
  String get invalidNumber => 'Μη έγκυρος αριθμός';

  @override
  String get confirmDeleteTitle => 'Διαγραφή;';

  @override
  String confirmDeleteBody(String name) {
    return 'Να διαγραφεί «$name»; Αυτό δεν αναιρείται.';
  }

  @override
  String get tileMembersCoach => 'Παίκτες';

  @override
  String get tileOpponents => 'Αντίπαλοι';

  @override
  String get membersNew => 'Νέο μέλος';

  @override
  String get playersNew => 'Νέος παίκτης';

  @override
  String get memberEdit => 'Επεξεργασία μέλους';

  @override
  String get fieldFullName => 'Ονοματεπώνυμο';

  @override
  String get fieldTitle => 'Τίτλος (π.χ. Πρόεδρος, Ποδοσφαιριστής)';

  @override
  String get fieldLevel => 'Ρόλος στην εφαρμογή';

  @override
  String get fieldShirtNumber => 'Αριθμός φανέλας';

  @override
  String get fieldPosition => 'Θέση';

  @override
  String get fieldPhone => 'Τηλέφωνο';

  @override
  String get fieldInjured => 'Τραυματίας';

  @override
  String get shirtNumberRange => 'Από 1 έως 99';

  @override
  String get sendInvite => 'Αποστολή πρόσκλησης με email';

  @override
  String get sendInviteHint =>
      'Αντί για προσωρινό κωδικό. Χρειάζεται ρύθμιση email (SMTP) στο Supabase.';

  @override
  String get coachCreatesPlayersOnly =>
      'Ως προπονητής δημιουργείς και επεξεργάζεσαι μόνο παίκτες.';

  @override
  String get tempPasswordTitle => 'Προσωρινός κωδικός';

  @override
  String tempPasswordBody(String name) {
    return 'Δώσε αυτόν τον κωδικό στον/στην $name. Εμφανίζεται μόνο τώρα. Στην πρώτη σύνδεση θα ορίσει δικό του/της.';
  }

  @override
  String get copy => 'Αντιγραφή';

  @override
  String get copied => 'Αντιγράφηκε';

  @override
  String get done => 'Έγινε';

  @override
  String inviteSent(String email) {
    return 'Στάλθηκε πρόσκληση στο $email';
  }

  @override
  String get resetPassword => 'Νέος προσωρινός κωδικός';

  @override
  String resetPasswordConfirm(String name) {
    return 'Ο τωρινός κωδικός του/της $name θα σταματήσει να ισχύει.';
  }

  @override
  String get deactivate => 'Απενεργοποίηση';

  @override
  String get reactivate => 'Επανενεργοποίηση';

  @override
  String get inactive => 'Ανενεργό';

  @override
  String get showInactive => 'Εμφάνιση ανενεργών';

  @override
  String deleteMemberBody(String name) {
    return 'Θα διαγραφούν ο λογαριασμός του/της $name και οι παρουσίες, οι κάρτες και τα γκολ του/της. Για να κρατήσεις το ιστορικό, προτίμησε απενεργοποίηση.';
  }

  @override
  String get noPosition => 'Χωρίς θέση';

  @override
  String get mustChangePasswordBadge => 'Περιμένει νέο κωδικό';

  @override
  String get trainingNew => 'Νέα προπόνηση';

  @override
  String get trainingEdit => 'Επεξεργασία προπόνησης';

  @override
  String get fieldDate => 'Ημερομηνία';

  @override
  String get fieldStart => 'Έναρξη';

  @override
  String get fieldEnd => 'Λήξη';

  @override
  String get fieldPlace => 'Τόπος';

  @override
  String get fieldFocus => 'Αντικείμενο';

  @override
  String get endBeforeStart => 'Η λήξη πρέπει να είναι μετά την έναρξη';

  @override
  String get cancelSession => 'Ακύρωση προπόνησης';

  @override
  String get restoreSession => 'Επαναφορά';

  @override
  String get cancelled => 'Ακυρώθηκε';

  @override
  String get markPresence => 'Παρουσίες';

  @override
  String get presenceUnknown => 'Δεν καταγράφηκε';

  @override
  String get matchNew => 'Νέος αγώνας';

  @override
  String get matchEdit => 'Επεξεργασία αγώνα';

  @override
  String get fieldCompetition => 'Διοργάνωση';

  @override
  String get fieldRound => 'Αγωνιστική / φάση';

  @override
  String get fieldOpponent => 'Αντίπαλος';

  @override
  String get homeGame => 'Εντός έδρας';

  @override
  String get fieldVenue => 'Γήπεδο';

  @override
  String get fieldMeetTime => 'Ώρα συγκέντρωσης';

  @override
  String get fieldSeason => 'Σεζόν';

  @override
  String get noOpponentsYet =>
      'Πρόσθεσε πρώτα αντιπάλους (Διαχείριση → Αντίπαλοι).';

  @override
  String get squad => 'Αποστολή';

  @override
  String get squadEdit => 'Επιλογή αποστολής';

  @override
  String get squadPublish => 'Ανακοίνωση';

  @override
  String get squadUnpublish => 'Απόσυρση';

  @override
  String get squadPublishedBadge => 'Ανακοινώθηκε';

  @override
  String get squadDraftBadge => 'Πρόχειρη';

  @override
  String squadCount(int count) {
    return '$count παίκτες';
  }

  @override
  String get playedLabel => 'Έπαιξε';

  @override
  String get score => 'Σκορ';

  @override
  String get ourGoals => 'Εμείς';

  @override
  String get theirGoals => 'Αντίπαλος';

  @override
  String get clearScore => 'Χωρίς σκορ';

  @override
  String get goalsAssists => 'Γκολ & ασίστ';

  @override
  String get eventGoal => 'Γκολ';

  @override
  String get eventAssist => 'Ασίστ';

  @override
  String get noEvents => 'Δεν έχουν καταχωριστεί γκολ';

  @override
  String get editCard => 'Επεξεργασία κάρτας';

  @override
  String get minuteOptional => 'Λεπτό (προαιρετικά)';

  @override
  String get opponentNew => 'Νέος αντίπαλος';

  @override
  String get opponentEdit => 'Επεξεργασία αντιπάλου';

  @override
  String get fieldTeamName => 'Όνομα ομάδας';

  @override
  String get fieldShortName => 'Σύντομο όνομα (προαιρετικά)';

  @override
  String get teamCrest => 'Σήμα ομάδας';

  @override
  String get teamCrestChange => 'Αλλαγή εικόνας';

  @override
  String get teamCrestRemove => 'Αφαίρεση';

  @override
  String get teamCrestHint =>
      'PNG ή JPG. Καλύτερα τετράγωνη εικόνα με διάφανο ή λευκό φόντο. Χωρίς εικόνα φαίνεται το αρχικό γράμμα της ομάδας.';

  @override
  String get ourTeamBadge => 'Η ομάδα μας';

  @override
  String get standingNew => 'Προσθήκη ομάδας';

  @override
  String get standingEdit => 'Επεξεργασία γραμμής';

  @override
  String get fieldGoalsFor => 'Γκολ υπέρ';

  @override
  String get fieldGoalsAgainst => 'Γκολ κατά';

  @override
  String get fieldStandingPosition => 'Θέση στη βαθμολογία';

  @override
  String pointsAuto(int points) {
    return 'Βαθμοί: $points (3 × νίκες + ισοπαλίες)';
  }

  @override
  String get playedMismatch =>
      'Οι αγώνες πρέπει να είναι νίκες + ισοπαλίες + ήττες';

  @override
  String get allTeamsInTable => 'Όλες οι ομάδες είναι ήδη στη βαθμολογία';

  @override
  String get announcementNew => 'Νέα ανακοίνωση';

  @override
  String get fieldAnnTitle => 'Τίτλος';

  @override
  String get fieldAnnBody => 'Κείμενο';

  @override
  String get fieldAudience => 'Για';

  @override
  String get sectionNew => 'Νέα ενότητα';

  @override
  String get sectionEdit => 'Επεξεργασία ενότητας';

  @override
  String get fieldSectionTitle => 'Τίτλος ενότητας';

  @override
  String get fieldSectionBody => 'Κείμενο';

  @override
  String get moveUp => 'Πάνω';

  @override
  String get moveDown => 'Κάτω';

  @override
  String get publishVersion => 'Δημοσίευση νέας έκδοσης';

  @override
  String get publishVersionBody =>
      'Όλα τα μέλη θα πρέπει να αποδεχτούν ξανά τον κανονισμό.';

  @override
  String get fieldVersion => 'Έκδοση (π.χ. 2.0)';

  @override
  String get rulesEditHint =>
      'Οι αλλαγές εδώ διορθώνουν την τρέχουσα έκδοση. Για να ξαναζητηθεί αποδοχή από όλους, δημοσίευσε νέα έκδοση.';

  @override
  String versionPublished(String version) {
    return 'Δημοσιεύτηκε η έκδοση $version';
  }

  @override
  String get yellowsSetting => 'Κίτρινες κάρτες για τιμωρία';

  @override
  String get yellowsSettingHint =>
      'Μετά από τόσες κίτρινες ο παίκτης χάνει τον επόμενο αγώνα.';

  @override
  String get details => 'Λεπτομέρειες';

  @override
  String get tabSchedule => 'Πρόγραμμα';

  @override
  String get tabNext => 'Επόμενη';

  @override
  String get tabExercises => 'Ασκήσεις';

  @override
  String get tabPlayers => 'Παίκτες';

  @override
  String get tabMyStats => 'Στατιστικά';

  @override
  String get viewWeek => 'Εβδομάδα';

  @override
  String get viewMonth => 'Μήνες';

  @override
  String weekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get thisWeek => 'Αυτή η εβδομάδα';

  @override
  String get noSessionsThisWeek => 'Καμία προπόνηση αυτή την εβδομάδα';

  @override
  String get weeklyTemplates => 'Εβδομαδιαίο πρόγραμμα';

  @override
  String get templateNew => 'Νέα σταθερή προπόνηση';

  @override
  String get templateEdit => 'Επεξεργασία σταθερής προπόνησης';

  @override
  String get fieldWeekday => 'Ημέρα';

  @override
  String get fieldValidFrom => 'Ισχύει από';

  @override
  String get fieldValidTo => 'Ισχύει έως (προαιρετικά)';

  @override
  String get templateActive => 'Ενεργή';

  @override
  String get noTemplates =>
      'Δεν έχεις ορίσει σταθερές προπονήσεις. Πρόσθεσε π.χ. Δευτέρα 19:30.';

  @override
  String get generateSchedule => 'Δημιουργία προγράμματος';

  @override
  String get generateScheduleBody =>
      'Δημιουργούνται οι προπονήσεις για τις σταθερές ημέρες στο διάστημα που θα επιλέξεις. Όσες υπάρχουν ήδη (ή έχεις μεταφέρει/ακυρώσει/διαγράψει) δεν αλλάζουν.';

  @override
  String generatedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Δημιουργήθηκαν $count προπονήσεις',
      one: 'Δημιουργήθηκε 1 προπόνηση',
      zero: 'Δεν χρειάστηκε νέα προπόνηση',
    );
    return '$_temp0';
  }

  @override
  String get moveSession => 'Μεταφορά';

  @override
  String get moveSessionTitle => 'Μεταφορά προπόνησης';

  @override
  String movedFrom(String date) {
    return 'Μεταφέρθηκε από $date';
  }

  @override
  String get cancelReasonTitle => 'Ακύρωση προπόνησης';

  @override
  String get cancelReasonField => 'Αιτία (θα τη δουν οι παίκτες)';

  @override
  String cancelledWithReason(String reason) {
    return 'Ακυρώθηκε: $reason';
  }

  @override
  String get playersNotified => 'Οι παίκτες ενημερώθηκαν με ανακοίνωση';

  @override
  String get sessionPlan => 'Πλάνο προπόνησης';

  @override
  String get planNotPublished => 'Το πλάνο δεν έχει δημοσιευτεί ακόμα';

  @override
  String get planEmpty => 'Δεν υπάρχουν ασκήσεις στο πλάνο';

  @override
  String get addExercise => 'Προσθήκη άσκησης';

  @override
  String get copyPlan => 'Αντιγραφή πλάνου από προηγούμενη';

  @override
  String get noPreviousPlans => 'Δεν βρέθηκε προηγούμενη προπόνηση με πλάνο';

  @override
  String planTotal(int planned, int length) {
    return 'Σύνολο $planned από $length λεπτά';
  }

  @override
  String get planTooLong => 'Το πλάνο ξεπερνά τη διάρκεια της προπόνησης';

  @override
  String get publishPlan => 'Δημοσίευση στους παίκτες';

  @override
  String get planPublishedBadge => 'Δημοσιευμένο';

  @override
  String get planDraftBadge => 'Πρόχειρο';

  @override
  String expectedPlayers(int count) {
    return 'Αναμένονται $count';
  }

  @override
  String needsPlayers(int min, int expected) {
    return 'Χρειάζεται $min+, αναμένονται $expected';
  }

  @override
  String tooManyPlayers(int max, int expected) {
    return 'Έως $max παίκτες, αναμένονται $expected';
  }

  @override
  String get alternatives => 'Εναλλακτικές:';

  @override
  String minutesShort(int count) {
    return '$count΄';
  }

  @override
  String get durationOverride => 'Διάρκεια (λεπτά)';

  @override
  String get planNotes => 'Σημειώσεις';

  @override
  String get noNextSession => 'Δεν υπάρχει επόμενη προπόνηση';

  @override
  String get exerciseNew => 'Νέα άσκηση';

  @override
  String get exerciseEdit => 'Επεξεργασία άσκησης';

  @override
  String get exerciseSearch => 'Αναζήτηση άσκησης';

  @override
  String get allCategories => 'Όλες';

  @override
  String get noExercises => 'Δεν υπάρχουν ασκήσεις ακόμα';

  @override
  String get showArchived => 'Εμφάνιση αρχειοθετημένων';

  @override
  String get archived => 'Αρχειοθετημένη';

  @override
  String get archive => 'Αρχειοθέτηση';

  @override
  String get unarchive => 'Επαναφορά από αρχείο';

  @override
  String get exerciseArchivedInstead =>
      'Η άσκηση χρησιμοποιείται σε πλάνα, οπότε αρχειοθετήθηκε αντί να διαγραφεί';

  @override
  String get fieldExerciseName => 'Όνομα άσκησης';

  @override
  String get fieldCategory => 'Κατηγορία';

  @override
  String get fieldDescription => 'Πώς γίνεται';

  @override
  String get fieldPurpose => 'Γιατί την κάνουμε';

  @override
  String get fieldBenefits => 'Πού μας βοηθάει';

  @override
  String get fieldDuration => 'Διάρκεια (λεπτά)';

  @override
  String get fieldMinPlayers => 'Ελάχιστοι παίκτες';

  @override
  String get fieldMaxPlayers => 'Μέγιστοι (προαιρετικά)';

  @override
  String get fieldIntensity => 'Ένταση';

  @override
  String get fieldEquipment => 'Εξοπλισμός';

  @override
  String get fieldMedia => 'Βίντεο ή εικόνα';

  @override
  String get mediaNone => 'Κανένα';

  @override
  String get mediaYoutube => 'YouTube';

  @override
  String get mediaImage => 'Εικόνα';

  @override
  String get fieldYoutubeUrl => 'Σύνδεσμος YouTube';

  @override
  String get invalidYoutube => 'Δεν είναι έγκυρος σύνδεσμος YouTube';

  @override
  String get pickImage => 'Επιλογή εικόνας';

  @override
  String get changeImage => 'Αλλαγή εικόνας';

  @override
  String get imageRequired => 'Επίλεξε μια εικόνα';

  @override
  String get watchOnYoutube => 'Δες το στο YouTube';

  @override
  String players(int min, String max) {
    return '$min–$max παίκτες';
  }

  @override
  String get intensityLow => 'Χαμηλή';

  @override
  String get intensityMedium => 'Μέτρια';

  @override
  String get intensityHigh => 'Υψηλή';

  @override
  String get catWarmup => 'Προθέρμανση';

  @override
  String get catTechnique => 'Τεχνική';

  @override
  String get catTactics => 'Τακτική';

  @override
  String get catFitness => 'Φυσική κατάσταση';

  @override
  String get catSetPieces => 'Στημένες φάσεις';

  @override
  String get catGoalkeepers => 'Τερματοφύλακες';

  @override
  String get catCooldown => 'Αποθεραπεία';

  @override
  String get playersViewSession => 'Προπόνηση';

  @override
  String get playersViewPlayers => 'Παίκτες';

  @override
  String get playersViewTeam => 'Ομάδα';

  @override
  String get comingList => 'Έρχονται';

  @override
  String get notComingList => 'Δεν έρχονται';

  @override
  String get noReplyList => 'Χωρίς απάντηση';

  @override
  String get reminderTitle => 'Υπενθύμιση προπόνησης';

  @override
  String reminderBody(String date) {
    return 'Δήλωσε αν θα έρθεις στην προπόνηση της $date.';
  }

  @override
  String get reminderPosted => 'Η υπενθύμιση δημοσιεύτηκε ως ανακοίνωση';

  @override
  String get sortByName => 'Όνομα';

  @override
  String get sortBySeason => 'Σεζόν %';

  @override
  String get sortByLast4 => '4 εβδ. %';

  @override
  String get statSeason => 'Σεζόν';

  @override
  String get statLast4 => 'Τελευταίες 4 εβδομάδες';

  @override
  String get statStreak => 'Σερί παρουσιών';

  @override
  String get statLastAbsence => 'Τελευταία απουσία';

  @override
  String get statResponseRate => 'Απαντά εγκαίρως';

  @override
  String get statNoShows => 'Είπε ναι, δεν ήρθε';

  @override
  String get statMatchesPlayed => 'Αγώνες που έπαιξε';

  @override
  String attendedOfTotal(int attended, int total) {
    return '$attended/$total';
  }

  @override
  String get noStatsYet =>
      'Δεν υπάρχουν ακόμα ολοκληρωμένες προπονήσεις αυτή τη σεζόν';

  @override
  String get teamAverage => 'Μέση προσέλευση ανά προπόνηση';

  @override
  String get weeklyTrend => 'Πορεία ανά εβδομάδα';

  @override
  String get byWeekday => 'Ανά ημέρα';

  @override
  String get leaderboard => 'Πρώτοι σε παρουσίες';

  @override
  String get atRisk => 'Σε κίνδυνο (<50% στις 4 εβδομάδες)';

  @override
  String get nobodyAtRisk => 'Κανείς σε κίνδυνο 👍';

  @override
  String percent(String value) {
    return '$value%';
  }

  @override
  String get notAPlayerStats =>
      'Τα στατιστικά αφορούν μόνο παίκτες με αριθμό φανέλας.';

  @override
  String get rsvpLate => 'Θα αργήσω';

  @override
  String get lateEtaTitle => 'Τι ώρα περίπου θα έρθεις;';

  @override
  String get lateEtaSkip => 'Χωρίς ώρα';

  @override
  String lateEtaShort(String time) {
    return 'περίπου στις $time';
  }

  @override
  String get absenceTitle => 'Γιατί δεν μπορείς;';

  @override
  String get reasonInjury => 'Τραυματισμός';

  @override
  String get reasonWork => 'Δουλειά';

  @override
  String get reasonSchool => 'Σχολή';

  @override
  String get reasonPersonal => 'Προσωπικό';

  @override
  String get reasonOther => 'Άλλο';

  @override
  String get absenceComment => 'Σχόλιο (προαιρετικά)';

  @override
  String get absenceVisibleTo =>
      'Τον λόγο τον βλέπουν μόνο ο προπονητής και ο διαχειριστής.';

  @override
  String rsvpLocked(int hours) {
    return 'Οι απαντήσεις έκλεισαν $hours ώρες πριν την έναρξη. Επικοινώνησε με τον προπονητή.';
  }

  @override
  String get answerYes => 'Έρχομαι';

  @override
  String get answerLate => 'Αργώ';

  @override
  String get answerNo => 'Δεν έρχομαι';

  @override
  String get answerNone => 'Δεν απάντησα';

  @override
  String get myAnswer => 'Η απάντησή μου';

  @override
  String get whatToBring => 'Τι να φέρω';

  @override
  String get fieldBringNotes => 'Τι να φέρουν οι παίκτες';

  @override
  String get planComing => 'Το πλάνο θα ανακοινωθεί από τον προπονητή';

  @override
  String countdownHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'σε $count ώρες',
      one: 'σε 1 ώρα',
    );
    return '$_temp0';
  }

  @override
  String get addToCalendar => 'Στο ημερολόγιο';

  @override
  String get exportAllIcs => 'Όλο το πρόγραμμα στο ημερολόγιο';

  @override
  String get icsCopied =>
      'Το ημερολόγιο αντιγράφηκε. Επικόλλησέ το σε αρχείο .ics.';

  @override
  String get icsDownloaded => 'Κατέβηκε το αρχείο ημερολογίου';

  @override
  String get usedInSessions => 'Σε ποιες προπονήσεις';

  @override
  String get notInUpcoming => 'Δεν είναι στο πλάνο επόμενης προπόνησης';

  @override
  String teamComparison(String value) {
    return 'Ομάδα: $value';
  }

  @override
  String get bestStreak => 'Καλύτερο σερί';

  @override
  String get mySeason => 'Η σεζόν μου';

  @override
  String get legendPresent => 'Παρών';

  @override
  String get legendAbsent => 'Απών';

  @override
  String get legendExcused => 'Δικαιολογημένη';

  @override
  String get legendCancelled => 'Ακυρώθηκε';

  @override
  String get legendUpcoming => 'Επόμενη';

  @override
  String get myGoalsAssists => 'Γκολ / ασίστ';

  @override
  String get badgesTitle => 'Διακρίσεις';

  @override
  String get badgeStreak10 => '10 στη σειρά';

  @override
  String get badgeFullMonth => '100% τον μήνα';

  @override
  String get badgeAlwaysAnswers => 'Πάντα ενημερώνει';

  @override
  String get badgeIronMan => '30 παρουσίες';

  @override
  String get noBadgesYet => 'Οι διακρίσεις έρχονται με τις παρουσίες σου';

  @override
  String get rsvpLockSetting => 'Κλείσιμο απαντήσεων';

  @override
  String get rsvpLockHint =>
      'Πόσες ώρες πριν την προπόνηση κλείνουν οι απαντήσεις των παικτών.';

  @override
  String hoursValue(int count) {
    return '$count ώρες';
  }

  @override
  String get lockNeeds0007 => 'Χρειάζεται το SQL 0007 στο Supabase.';

  @override
  String get watchVideo => 'Δες το βίντεο';

  @override
  String get playerProfileTitle => 'Προφίλ παίκτη';

  @override
  String get myPlayerCard => 'Η κάρτα μου';

  @override
  String get heightLabel => 'Ύψος';

  @override
  String get weightLabel => 'Βάρος';

  @override
  String get heightUnit => 'εκ.';

  @override
  String get weightUnit => 'κιλά';

  @override
  String get preferredFootLabel => 'Καλό πόδι';

  @override
  String get footRight => 'Δεξί';

  @override
  String get footLeft => 'Αριστερό';

  @override
  String get footBoth => 'Και τα δύο';

  @override
  String get memberSinceLabel => 'Στην ομάδα από';

  @override
  String yearsAtClub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count χρόνια',
      one: '1 χρόνος',
      zero: 'λιγότερο από 1 χρόνο',
    );
    return '$_temp0';
  }

  @override
  String get positionsTitle => 'Θέσεις';

  @override
  String get favouritePositions => 'Αγαπημένες θέσεις';

  @override
  String get alternativePositions => 'Εναλλακτικές θέσεις';

  @override
  String get noPositionsSet => 'Καμία';

  @override
  String get playerStatsTitle => 'Στατιστικά';

  @override
  String seasonLabel(String season) {
    return 'Σεζόν $season';
  }

  @override
  String get allTimeLabel => 'Σύνολο';

  @override
  String get statAssists => 'Ασίστ';

  @override
  String get goalsPerMatch => 'Γκολ ανά αγώνα';

  @override
  String get goalContributions => 'Συμμετοχές σε γκολ';

  @override
  String get yellowCards => 'Κίτρινες κάρτες';

  @override
  String get redCards => 'Κόκκινες κάρτες';

  @override
  String get editPlayerProfile => 'Επεξεργασία προφίλ';

  @override
  String get addPhoto => 'Προσθήκη φωτογραφίας';

  @override
  String get changePhoto => 'Αλλαγή φωτογραφίας';

  @override
  String get removePhoto => 'Αφαίρεση φωτογραφίας';

  @override
  String get photoUpdated => 'Η φωτογραφία ενημερώθηκε';

  @override
  String heightInvalid(int min, int max) {
    return 'Γράψε ύψος από $min έως $max εκ.';
  }

  @override
  String weightInvalid(int min, int max) {
    return 'Γράψε βάρος από $min έως $max κιλά';
  }

  @override
  String get footNotSet => 'Δεν ορίστηκε';

  @override
  String get pickJoinDate => 'Επιλογή ημερομηνίας';

  @override
  String get positionsEditHint =>
      'Πάτα μια θέση στο γήπεδο: μία φορά για αγαπημένη, δεύτερη για εναλλακτική, τρίτη για να φύγει.';

  @override
  String get clubFieldsCoachOnly =>
      'Τις θέσεις και την ημερομηνία ένταξης τις ορίζει ο προπονητής.';

  @override
  String get positionStateFavourite => 'αγαπημένη';

  @override
  String get positionStateAlternative => 'εναλλακτική';

  @override
  String get positionStateNone => 'δεν έχει επιλεγεί';

  @override
  String get posAbbrGoalkeeper => 'ΤΦ';

  @override
  String get posAbbrCentreBack => 'ΚΑ';

  @override
  String get posAbbrFullBack => 'ΠΑ';

  @override
  String get posAbbrDefensiveMidfielder => 'ΑΜ';

  @override
  String get posAbbrCentralMidfielder => 'ΚΜ';

  @override
  String get posAbbrAttackingMidfielder => 'ΕΜ';

  @override
  String get posAbbrWinger => 'ΕΞ';

  @override
  String get posAbbrStriker => 'ΣΦ';

  @override
  String get playerNotFound => 'Ο παίκτης δεν βρέθηκε';

  @override
  String get lineup => 'Ενδεκάδα';

  @override
  String get lineupEditTitle => 'Ενδεκάδα αγώνα';

  @override
  String get lineupViewTitle => 'Αποστολή αγώνα';

  @override
  String get lineupStarting => 'Αρχική ενδεκάδα';

  @override
  String get lineupSubstitutes => 'Αλλαγές';

  @override
  String get lineupNotInSquad => 'Εκτός αποστολής';

  @override
  String get lineupFormation => 'Σύστημα';

  @override
  String get lineupResetPositions => 'Θέσεις συστήματος';

  @override
  String get lineupResetPositionsHint =>
      'Οι κάρτες ξαναμπαίνουν στις θέσεις του συστήματος';

  @override
  String get lineupPublish => 'Δημοσίευση στους παίκτες';

  @override
  String get lineupUpdatePublished => 'Ενημέρωση δημοσίευσης';

  @override
  String get lineupSaveDraft => 'Αποθήκευση πρόχειρου';

  @override
  String get lineupStatusDraft => 'Πρόχειρο · δεν το βλέπουν οι παίκτες';

  @override
  String get lineupStatusUnsavedDraft => 'Πρόχειρο · μη αποθηκευμένες αλλαγές';

  @override
  String get lineupStatusPublished => 'Δημοσιευμένη · τη βλέπουν οι παίκτες';

  @override
  String get lineupStatusUnpublishedChanges => 'Αλλαγές που δεν δημοσιεύτηκαν';

  @override
  String lineupOnPitch(int count) {
    return '$count/11';
  }

  @override
  String get lineupDragHint =>
      'Σύρε μια κάρτα για να τη μετακινήσεις ή άφησέ τη πάνω σε άλλον παίκτη για να αλλάξουν θέση. Γίνεται και με δύο πατήματα: πάτα μια κάρτα και μετά την άλλη.';

  @override
  String get lineupAddHint =>
      'Σύρε έναν παίκτη στις αλλαγές ή σε μια κενή θέση, ή πάτα τον για να μπει στις αλλαγές.';

  @override
  String get lineupBenchEmpty => 'Σύρε παίκτες εδώ';

  @override
  String get lineupNobodyOut => 'Όλοι οι παίκτες είναι στην αποστολή';

  @override
  String get lineupFitFavourite => 'Αγαπημένη θέση';

  @override
  String get lineupFitAlternative => 'Εναλλακτική θέση';

  @override
  String get lineupFitOther => 'Άλλη θέση';

  @override
  String get lineupPitchFull =>
      'Η ενδεκάδα είναι γεμάτη. Άφησε την κάρτα πάνω σε έναν παίκτη για να αλλάξουν.';

  @override
  String get lineupPublished => 'Η ενδεκάδα δημοσιεύτηκε';

  @override
  String get lineupShortTitle => 'Λιγότεροι από 11';

  @override
  String lineupShortBody(int count) {
    return 'Η αρχική ενδεκάδα έχει $count παίκτες. Να δημοσιευτεί έτσι;';
  }

  @override
  String get lineupDiscardTitle => 'Να χαθούν οι αλλαγές;';

  @override
  String get lineupDiscardBody =>
      'Η ενδεκάδα έχει αλλαγές που δεν αποθηκεύτηκαν.';

  @override
  String get lineupDiscard => 'Έξοδος χωρίς αποθήκευση';

  @override
  String get lineupYouStart => 'Είσαι στην αρχική ενδεκάδα';

  @override
  String get lineupYouSub => 'Είσαι στις αλλαγές';

  @override
  String get lineupYouOut => 'Δεν είσαι στην αποστολή αυτή τη φορά';

  @override
  String lineupYourPosition(String position) {
    return 'Θέση: $position';
  }

  @override
  String get lineupNoPitch =>
      'Ο προπονητής ανακοίνωσε την αποστολή χωρίς αρχική ενδεκάδα.';

  @override
  String get lineupSquadTitle => 'Αποστολή';

  @override
  String get lineupSee => 'Δες την αποστολή';

  @override
  String get lineupCaptainAbbr => 'Κ';

  @override
  String get cupPhaseA => 'Α΄ φάση';

  @override
  String get cupPhaseB => 'Β΄ φάση';

  @override
  String get cupFinalFour => 'Final 4';

  @override
  String get cupTable => 'Βαθμολογία Κυπέλλου';

  @override
  String get cupTableHint =>
      'Α΄ και Β΄ φάση μαζί, ένας γύρος. Οι 3 πρώτοι πάνε στο Final 4.';

  @override
  String get cupOurMatches => 'Οι αγώνες μας';

  @override
  String get cupOtherResults => 'Υπόλοιποι αγώνες';

  @override
  String get cupNoMatchesInPhase => 'Δεν υπάρχουν αγώνες σε αυτή τη φάση';

  @override
  String get finalFourSeeded => 'Ήδη στο Final 4';

  @override
  String finalFourPlace(int position) {
    return '$positionος βαθμολογίας';
  }

  @override
  String get finalFourTbd => 'Θα κριθεί';

  @override
  String get finalFourProvisional =>
      'Με βάση την τρέχουσα βαθμολογία, μέχρι να τελειώσει η Β΄ φάση.';

  @override
  String get fieldCupPhase => 'Φάση';

  @override
  String get manageCup => 'Κύπελλο';

  @override
  String get cupResultNew => 'Νέο αποτέλεσμα';

  @override
  String get cupResultEdit => 'Αποτέλεσμα';

  @override
  String get fieldHomeTeam => 'Γηπεδούχος';

  @override
  String get fieldAwayTeam => 'Φιλοξενούμενος';

  @override
  String get fieldHomeScore => 'Γκολ γηπεδούχου';

  @override
  String get fieldAwayScore => 'Γκολ φιλοξενούμενου';

  @override
  String get cupResultsHint =>
      'Εδώ γράφεις τους αγώνες ανάμεσα σε άλλες ομάδες. Τους δικούς μας αγώνες τους γράφεις στους Αγώνες, με φάση Κυπέλλου. Από όλα μαζί βγαίνει αυτόματα η βαθμολογία.';

  @override
  String get finalFourSeedField => 'Ομάδα που είναι ήδη στο Final 4';

  @override
  String get noneOption => 'Καμία';

  @override
  String get cupSameTeam => 'Διάλεξε δύο διαφορετικές ομάδες';

  @override
  String get cupScoreBoth => 'Γράψε και τα δύο σκορ ή κανένα';

  @override
  String get noCupResults => 'Δεν υπάρχουν αποτελέσματα ακόμα';

  @override
  String get navEquipment => 'Εξοπλισμός';

  @override
  String get equipmentByPlayer => 'Ανά παίκτη';

  @override
  String get equipmentByItem => 'Ανά είδος';

  @override
  String get equipmentItems => 'Είδη εξοπλισμού';

  @override
  String get equipmentItemNew => 'Νέο είδος';

  @override
  String get equipmentItemEdit => 'Επεξεργασία είδους';

  @override
  String get equipmentItemName => 'Όνομα (π.χ. Αντιανεμικό, Τσάντα)';

  @override
  String get equipmentItemDescription => 'Περιγραφή (προαιρετικά)';

  @override
  String get equipmentItemArchived =>
      'Το είδος το έχουν πάρει παίκτες, οπότε κρατήθηκε ως «Δεν δίνεται πια».';

  @override
  String get equipmentArchivedBadge => 'Δεν δίνεται πια';

  @override
  String get equipmentArchivedSection => 'Δεν δίνονται πια';

  @override
  String get equipmentRestore => 'Επαναφορά';

  @override
  String get equipmentNoItems =>
      'Δεν υπάρχουν είδη ακόμα. Πρόσθεσε το πρώτο, π.χ. «Τσάντα».';

  @override
  String get equipmentNoItemsCoach =>
      'Ο διαχειριστής δεν έχει προσθέσει είδη εξοπλισμού ακόμα.';

  @override
  String get equipmentMineEmpty =>
      'Δεν έχει καταχωριστεί εξοπλισμός για σένα ακόμα.';

  @override
  String get equipmentNone => 'Δεν έχει πάρει τίποτα ακόμα';

  @override
  String get equipmentGive => 'Παράδοση';

  @override
  String get equipmentGiveTitle => 'Παράδοση εξοπλισμού';

  @override
  String get equipmentEditIssue => 'Επεξεργασία παράδοσης';

  @override
  String get equipmentFieldItem => 'Είδος';

  @override
  String get equipmentFieldPlayers => 'Παίκτες';

  @override
  String get equipmentFieldSize => 'Νούμερο (π.χ. M, XL, 42)';

  @override
  String get equipmentFieldQuantity => 'Ποσότητα';

  @override
  String get equipmentFieldGivenOn => 'Ημερομηνία παράδοσης';

  @override
  String get equipmentFieldNote => 'Σημείωση (προαιρετικά)';

  @override
  String get equipmentPickAtLeastOne => 'Διάλεξε τουλάχιστον έναν παίκτη';

  @override
  String get equipmentSelectAll => 'Όλοι';

  @override
  String get equipmentSelectNone => 'Κανένας';

  @override
  String equipmentGivenOn(String date) {
    return 'Δόθηκε $date';
  }

  @override
  String equipmentReturnedOn(String date) {
    return 'Επιστράφηκε $date';
  }

  @override
  String get equipmentMarkReturned => 'Το επέστρεψε';

  @override
  String get equipmentUndoReturn => 'Το έχει ακόμα';

  @override
  String get equipmentHasNow => 'Έχει τώρα';

  @override
  String get equipmentReturnedSection => 'Επιστράφηκαν';

  @override
  String get equipmentSearch => 'Αναζήτηση παίκτη';

  @override
  String equipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count είδη',
      one: '1 είδος',
      zero: 'Τίποτα',
    );
    return '$_temp0';
  }

  @override
  String equipmentHolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Το έχουν $count παίκτες',
      one: 'Το έχει 1 παίκτης',
      zero: 'Δεν το έχει κανείς',
    );
    return '$_temp0';
  }

  @override
  String equipmentGivenToCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Καταχωρίστηκε για $count παίκτες',
      one: 'Καταχωρίστηκε για 1 παίκτη',
    );
    return '$_temp0';
  }

  @override
  String get matchAttendance => 'Συμμετοχή στον αγώνα';

  @override
  String matchRsvpDeadline(String when) {
    return 'Απάντησε έως $when';
  }

  @override
  String matchRsvpLocked(int hours) {
    return 'Οι απαντήσεις έκλεισαν $hours ώρες πριν τη σέντρα. Επικοινώνησε με τον προπονητή.';
  }

  @override
  String get matchRsvpPrompt => 'Θα έρθεις; Πάτα για να απαντήσεις';

  @override
  String matchMyAnswer(String answer) {
    return 'Η απάντησή σου: $answer';
  }

  @override
  String get attendancePrivateNote =>
      'Μόνο ο προπονητής, η διοίκηση και ο αρχηγός βλέπουν ποιος έρχεται.';

  @override
  String get attendanceNames => 'Ονόματα';

  @override
  String get leagueCountTitle => 'Μέτρηση από εδώ και πέρα';

  @override
  String get leagueCountOffHint =>
      'Τώρα η βαθμολογία γράφεται όλη με το χέρι. Άναψέ το για να βάλεις αρχικούς βαθμούς (π.χ. μετά τον 1ο γύρο) και να προστίθενται μόνα τους τα νέα αποτελέσματα.';

  @override
  String get leagueCountOnHint =>
      'Οι αριθμοί παρακάτω είναι η αρχική βαθμολογία. Οι αγώνες πρωταθλήματος μετά την ημερομηνία προστίθενται μόνοι τους: οι δικοί μας από τους Αγώνες, των άλλων ομάδων από τις αγωνιστικές πιο κάτω.';

  @override
  String get leagueCountedUntil => 'Η αρχική βαθμολογία μετράει αγώνες έως';

  @override
  String get leagueBaselineHeader => 'Αρχική βαθμολογία';

  @override
  String get leagueResultTooEarly =>
      'Η ημερομηνία είναι μέσα στην αρχική βαθμολογία: τα ματς θα φαίνονται στα αποτελέσματα, αλλά δεν θα ξαναμετρήσουν στους βαθμούς.';

  @override
  String get leagueTablePreview => 'Η βαθμολογία όπως τη βλέπουν όλοι';

  @override
  String get fieldPlayed => 'Αγώνες';

  @override
  String get fieldPoints => 'Βαθμοί';

  @override
  String get playedTooFew => 'Λιγότεροι από Ν + Ι + Η';

  @override
  String get standingBreakdownHint =>
      'Αν δεν ξέρεις νίκες, ισοπαλίες, ήττες και γκολ, άφησέ τα 0 και γράψε μόνο αγώνες και βαθμούς.';

  @override
  String get leagueRoundsHeader => 'Αγωνιστικές';

  @override
  String get leagueRoundNew => 'Νέα αγωνιστική';

  @override
  String get leagueRoundEdit => 'Αλλαγή';

  @override
  String get leagueRoundsHint =>
      'Φτιάξε την αγωνιστική με τα ματς των άλλων ομάδων, και χωρίς σκορ αν δεν έχουν παιχτεί ακόμα. Όταν παιχτούν, πάτα πάνω σε κάθε ματς, γράψε το σκορ και πάτα Αποθήκευση: οι βαθμοί μπαίνουν μόνοι τους. Με το «Αλλαγή» αλλάζεις όλη την αγωνιστική.';

  @override
  String get leagueRoundAddMatch => 'Προσθήκη ματς';

  @override
  String get leagueRoundTeamTwice => 'Η ομάδα παίζει ήδη σε άλλο ματς';

  @override
  String get leagueRoundEmpty => 'Βάλε τουλάχιστον ένα ματς';

  @override
  String leagueRoundMatch(int n) {
    return 'Ματς $n';
  }

  @override
  String roundLabelDefault(int n) {
    return '$nη αγωνιστική';
  }

  @override
  String get roundResults => 'Αποτελέσματα αγωνιστικής';

  @override
  String get roundMatchHeader => 'ΑΓΩΝΑΣ';

  @override
  String get roundScoreHeader => 'ΣΚΟΡ';

  @override
  String get scoreEditTitle => 'Σκορ αγώνα';

  @override
  String get scoreEditHint =>
      'Άφησε και τα δύο κενά αν ο αγώνας δεν έχει παιχτεί. Με την αποθήκευση ενημερώνεται η βαθμολογία.';

  @override
  String get scoreEditTapHint =>
      'Πάτα σε ένα ματς για να γράψεις ή να αλλάξεις το σκορ.';

  @override
  String get teamViewList => 'Προβολή λίστας';

  @override
  String get teamViewCards => 'Προβολή καρτών';

  @override
  String cardHeightMeters(String meters) {
    return '$meters μ';
  }

  @override
  String cardWeightKg(int kg) {
    return '$kg κ.';
  }
}
