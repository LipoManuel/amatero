import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_el.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('el'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In el, this message translates to:
  /// **'AMATERO · ΣΩΜΑΤΕΙΟ'**
  String get appTitle;

  /// No description provided for @ourTeamName.
  ///
  /// In el, this message translates to:
  /// **'Σωματείο'**
  String get ourTeamName;

  /// No description provided for @founded.
  ///
  /// In el, this message translates to:
  /// **'Ιδρ. 1936'**
  String get founded;

  /// No description provided for @langEl.
  ///
  /// In el, this message translates to:
  /// **'ΕΛ'**
  String get langEl;

  /// No description provided for @langEn.
  ///
  /// In el, this message translates to:
  /// **'EN'**
  String get langEn;

  /// No description provided for @comingSoon.
  ///
  /// In el, this message translates to:
  /// **'Έρχεται σύντομα'**
  String get comingSoon;

  /// No description provided for @save.
  ///
  /// In el, this message translates to:
  /// **'Αποθήκευση'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In el, this message translates to:
  /// **'Άκυρο'**
  String get cancel;

  /// No description provided for @genericError.
  ///
  /// In el, this message translates to:
  /// **'Κάτι πήγε στραβά. Δοκίμασε ξανά.'**
  String get genericError;

  /// No description provided for @loginSubtitle.
  ///
  /// In el, this message translates to:
  /// **'Η εφαρμογή της ομάδας'**
  String get loginSubtitle;

  /// No description provided for @loginEmailLabel.
  ///
  /// In el, this message translates to:
  /// **'Email'**
  String get loginEmailLabel;

  /// No description provided for @loginInvalidEmail.
  ///
  /// In el, this message translates to:
  /// **'Γράψε ένα έγκυρο email'**
  String get loginInvalidEmail;

  /// No description provided for @loginFailed.
  ///
  /// In el, this message translates to:
  /// **'Λάθος email ή κωδικός'**
  String get loginFailed;

  /// No description provided for @loginInactive.
  ///
  /// In el, this message translates to:
  /// **'Ο λογαριασμός σου δεν είναι ενεργός. Μίλα με τη διοίκηση.'**
  String get loginInactive;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In el, this message translates to:
  /// **'Επαναφορά κωδικού'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordBody.
  ///
  /// In el, this message translates to:
  /// **'Θα σου στείλουμε email με σύνδεσμο για να ορίσεις νέο κωδικό.'**
  String get resetPasswordBody;

  /// No description provided for @resetPasswordSend.
  ///
  /// In el, this message translates to:
  /// **'Αποστολή'**
  String get resetPasswordSend;

  /// No description provided for @resetPasswordSent.
  ///
  /// In el, this message translates to:
  /// **'Αν υπάρχει λογαριασμός με αυτό το email, σου στείλαμε σύνδεσμο.'**
  String get resetPasswordSent;

  /// No description provided for @setPasswordTitle.
  ///
  /// In el, this message translates to:
  /// **'Όρισε κωδικό'**
  String get setPasswordTitle;

  /// No description provided for @setPasswordIntro.
  ///
  /// In el, this message translates to:
  /// **'Καλώς ήρθες! Διάλεξε τον κωδικό με τον οποίο θα συνδέεσαι στην εφαρμογή.'**
  String get setPasswordIntro;

  /// No description provided for @newPasswordLabel.
  ///
  /// In el, this message translates to:
  /// **'Νέος κωδικός'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In el, this message translates to:
  /// **'Επιβεβαίωση κωδικού'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordTooShort.
  ///
  /// In el, this message translates to:
  /// **'Τουλάχιστον 8 χαρακτήρες'**
  String get passwordTooShort;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In el, this message translates to:
  /// **'Οι κωδικοί δεν ταιριάζουν'**
  String get passwordsDontMatch;

  /// No description provided for @setPasswordButton.
  ///
  /// In el, this message translates to:
  /// **'Αποθήκευση κωδικού'**
  String get setPasswordButton;

  /// No description provided for @rulesMustAccept.
  ///
  /// In el, this message translates to:
  /// **'Για να συνεχίσεις, διάβασε και αποδέξου τον κανονισμό της ομάδας.'**
  String get rulesMustAccept;

  /// No description provided for @loginPasswordLabel.
  ///
  /// In el, this message translates to:
  /// **'Κωδικός'**
  String get loginPasswordLabel;

  /// No description provided for @loginRememberMe.
  ///
  /// In el, this message translates to:
  /// **'Να με θυμάσαι'**
  String get loginRememberMe;

  /// No description provided for @loginForgotPassword.
  ///
  /// In el, this message translates to:
  /// **'Ξέχασες τον κωδικό;'**
  String get loginForgotPassword;

  /// No description provided for @loginForgotPasswordInfo.
  ///
  /// In el, this message translates to:
  /// **'Επικοινώνησε με τη διοίκηση του συλλόγου για νέο κωδικό.'**
  String get loginForgotPasswordInfo;

  /// No description provided for @loginButton.
  ///
  /// In el, this message translates to:
  /// **'Σύνδεση'**
  String get loginButton;

  /// No description provided for @loginAccountsNote.
  ///
  /// In el, this message translates to:
  /// **'Τους λογαριασμούς τους δημιουργεί ο σύλλογος. Αν δεν έχεις, μίλα με τη διοίκηση.'**
  String get loginAccountsNote;

  /// No description provided for @loginRequiredField.
  ///
  /// In el, this message translates to:
  /// **'Συμπλήρωσε αυτό το πεδίο'**
  String get loginRequiredField;

  /// No description provided for @navHome.
  ///
  /// In el, this message translates to:
  /// **'Αρχική'**
  String get navHome;

  /// No description provided for @navTeam.
  ///
  /// In el, this message translates to:
  /// **'Ομάδα'**
  String get navTeam;

  /// No description provided for @navTraining.
  ///
  /// In el, this message translates to:
  /// **'Προπονήσεις'**
  String get navTraining;

  /// No description provided for @navMatches.
  ///
  /// In el, this message translates to:
  /// **'Αγώνες'**
  String get navMatches;

  /// No description provided for @navProfile.
  ///
  /// In el, this message translates to:
  /// **'Προφίλ'**
  String get navProfile;

  /// No description provided for @homeGreeting.
  ///
  /// In el, this message translates to:
  /// **'Γεια σου, {name} · {title}'**
  String homeGreeting(String name, String title);

  /// No description provided for @announcements.
  ///
  /// In el, this message translates to:
  /// **'Ανακοινώσεις'**
  String get announcements;

  /// No description provided for @announcementsEmpty.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν ανακοινώσεις'**
  String get announcementsEmpty;

  /// No description provided for @audienceAll.
  ///
  /// In el, this message translates to:
  /// **'Όλοι'**
  String get audienceAll;

  /// No description provided for @audiencePlayers.
  ///
  /// In el, this message translates to:
  /// **'Παίκτες'**
  String get audiencePlayers;

  /// No description provided for @nextMatch.
  ///
  /// In el, this message translates to:
  /// **'Επόμενος αγώνας'**
  String get nextMatch;

  /// No description provided for @nextTraining.
  ///
  /// In el, this message translates to:
  /// **'Επόμενη προπόνηση'**
  String get nextTraining;

  /// No description provided for @noUpcomingMatch.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχει προγραμματιστεί αγώνας'**
  String get noUpcomingMatch;

  /// No description provided for @noUpcomingTraining.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχει προγραμματιστεί προπόνηση'**
  String get noUpcomingTraining;

  /// No description provided for @noUpcomingSessions.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχουν προγραμματιστεί προπονήσεις'**
  String get noUpcomingSessions;

  /// No description provided for @noPastSessions.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν προηγούμενες προπονήσεις'**
  String get noPastSessions;

  /// No description provided for @noStandings.
  ///
  /// In el, this message translates to:
  /// **'Η βαθμολογία δεν έχει καταχωριστεί ακόμα'**
  String get noStandings;

  /// No description provided for @noCupMatches.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν αγώνες Κυπέλλου ακόμα'**
  String get noCupMatches;

  /// No description provided for @noRules.
  ///
  /// In el, this message translates to:
  /// **'Ο κανονισμός δεν έχει δημοσιευτεί ακόμα'**
  String get noRules;

  /// No description provided for @configMissingTitle.
  ///
  /// In el, this message translates to:
  /// **'Λείπουν οι ρυθμίσεις σύνδεσης'**
  String get configMissingTitle;

  /// No description provided for @configMissingBody.
  ///
  /// In el, this message translates to:
  /// **'Η εφαρμογή δεν βρίσκει τη διεύθυνση και το κλειδί του Supabase. Ο διαχειριστής πρέπει να ορίσει τα SUPABASE_URL και SUPABASE_PUBLISHABLE_KEY και να ξαναχτίσει την εφαρμογή.'**
  String get configMissingBody;

  /// No description provided for @countdownDays.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =0{Σήμερα} =1{Αύριο} other{σε {count} μέρες}}'**
  String countdownDays(int count);

  /// No description provided for @competitionLeague.
  ///
  /// In el, this message translates to:
  /// **'Πρωτάθλημα'**
  String get competitionLeague;

  /// No description provided for @competitionCup.
  ///
  /// In el, this message translates to:
  /// **'Κύπελλο'**
  String get competitionCup;

  /// No description provided for @meetTime.
  ///
  /// In el, this message translates to:
  /// **'Συγκέντρωση {time}'**
  String meetTime(String time);

  /// No description provided for @coachNote.
  ///
  /// In el, this message translates to:
  /// **'Σημείωση προπονητή'**
  String get coachNote;

  /// No description provided for @attendanceSummary.
  ///
  /// In el, this message translates to:
  /// **'{yes} έρχονται · {no} όχι · {none} δεν απάντησαν'**
  String attendanceSummary(int yes, int no, int none);

  /// No description provided for @rsvpYes.
  ///
  /// In el, this message translates to:
  /// **'Θα έρθω'**
  String get rsvpYes;

  /// No description provided for @rsvpNo.
  ///
  /// In el, this message translates to:
  /// **'Δεν μπορώ'**
  String get rsvpNo;

  /// No description provided for @teamSearchHint.
  ///
  /// In el, this message translates to:
  /// **'Αναζήτηση μέλους'**
  String get teamSearchHint;

  /// No description provided for @filterAll.
  ///
  /// In el, this message translates to:
  /// **'Όλοι'**
  String get filterAll;

  /// No description provided for @filterStaff.
  ///
  /// In el, this message translates to:
  /// **'Διοίκηση'**
  String get filterStaff;

  /// No description provided for @filterPlayers.
  ///
  /// In el, this message translates to:
  /// **'Παίκτες'**
  String get filterPlayers;

  /// No description provided for @sectionStaff.
  ///
  /// In el, this message translates to:
  /// **'Διοίκηση & τεχνικό επιτελείο'**
  String get sectionStaff;

  /// No description provided for @noMembersFound.
  ///
  /// In el, this message translates to:
  /// **'Δεν βρέθηκαν μέλη'**
  String get noMembersFound;

  /// No description provided for @positionGoalkeepers.
  ///
  /// In el, this message translates to:
  /// **'Τερματοφύλακες'**
  String get positionGoalkeepers;

  /// No description provided for @positionDefenders.
  ///
  /// In el, this message translates to:
  /// **'Αμυντικοί'**
  String get positionDefenders;

  /// No description provided for @positionMidfielders.
  ///
  /// In el, this message translates to:
  /// **'Μέσοι'**
  String get positionMidfielders;

  /// No description provided for @positionForwards.
  ///
  /// In el, this message translates to:
  /// **'Επιθετικοί'**
  String get positionForwards;

  /// No description provided for @positionNone.
  ///
  /// In el, this message translates to:
  /// **'Χωρίς θέση'**
  String get positionNone;

  /// No description provided for @positionGoalkeeper.
  ///
  /// In el, this message translates to:
  /// **'Τερματοφύλακας'**
  String get positionGoalkeeper;

  /// No description provided for @positionDefender.
  ///
  /// In el, this message translates to:
  /// **'Αμυντικός'**
  String get positionDefender;

  /// No description provided for @positionMidfielder.
  ///
  /// In el, this message translates to:
  /// **'Μέσος'**
  String get positionMidfielder;

  /// No description provided for @positionForward.
  ///
  /// In el, this message translates to:
  /// **'Επιθετικός'**
  String get positionForward;

  /// No description provided for @positionCentreBack.
  ///
  /// In el, this message translates to:
  /// **'Κεντρικός αμυντικός'**
  String get positionCentreBack;

  /// No description provided for @positionFullBack.
  ///
  /// In el, this message translates to:
  /// **'Πλάγιος αμυντικός'**
  String get positionFullBack;

  /// No description provided for @positionDefensiveMidfielder.
  ///
  /// In el, this message translates to:
  /// **'Αμυντικός μέσος'**
  String get positionDefensiveMidfielder;

  /// No description provided for @positionCentralMidfielder.
  ///
  /// In el, this message translates to:
  /// **'Κεντρικός μέσος'**
  String get positionCentralMidfielder;

  /// No description provided for @positionAttackingMidfielder.
  ///
  /// In el, this message translates to:
  /// **'Επιθετικός μέσος'**
  String get positionAttackingMidfielder;

  /// No description provided for @positionWinger.
  ///
  /// In el, this message translates to:
  /// **'Εξτρέμ'**
  String get positionWinger;

  /// No description provided for @positionStriker.
  ///
  /// In el, this message translates to:
  /// **'Κεντρικός επιθετικός (Σέντερ φορ)'**
  String get positionStriker;

  /// No description provided for @levelAdmin.
  ///
  /// In el, this message translates to:
  /// **'Διαχειριστής'**
  String get levelAdmin;

  /// No description provided for @levelCoach.
  ///
  /// In el, this message translates to:
  /// **'Προπονητής'**
  String get levelCoach;

  /// No description provided for @levelCaptain.
  ///
  /// In el, this message translates to:
  /// **'Αρχηγός'**
  String get levelCaptain;

  /// No description provided for @levelPlayer.
  ///
  /// In el, this message translates to:
  /// **'Παίκτης'**
  String get levelPlayer;

  /// No description provided for @levelStaff.
  ///
  /// In el, this message translates to:
  /// **'Στέλεχος'**
  String get levelStaff;

  /// No description provided for @levelSpectator.
  ///
  /// In el, this message translates to:
  /// **'Θεατής'**
  String get levelSpectator;

  /// No description provided for @spectatorBanner.
  ///
  /// In el, this message translates to:
  /// **'Λειτουργία θεατή · μόνο προβολή, οι αλλαγές δεν αποθηκεύονται'**
  String get spectatorBanner;

  /// No description provided for @spectatorReadOnly.
  ///
  /// In el, this message translates to:
  /// **'Λειτουργία θεατή: μπορείς να δεις τα πάντα, αλλά δεν αποθηκεύεται καμία αλλαγή.'**
  String get spectatorReadOnly;

  /// No description provided for @tagCaptain.
  ///
  /// In el, this message translates to:
  /// **'Αρχηγός'**
  String get tagCaptain;

  /// No description provided for @tagInjured.
  ///
  /// In el, this message translates to:
  /// **'Τραυματίας'**
  String get tagInjured;

  /// No description provided for @tagSuspended.
  ///
  /// In el, this message translates to:
  /// **'Τιμωρία'**
  String get tagSuspended;

  /// No description provided for @playerStatsLine.
  ///
  /// In el, this message translates to:
  /// **'{matches} αγώνες · {goals} γκολ'**
  String playerStatsLine(int matches, int goals);

  /// No description provided for @callMember.
  ///
  /// In el, this message translates to:
  /// **'Κλήση'**
  String get callMember;

  /// No description provided for @callingNumber.
  ///
  /// In el, this message translates to:
  /// **'Κλήση προς {phone}'**
  String callingNumber(String phone);

  /// No description provided for @legendTraining.
  ///
  /// In el, this message translates to:
  /// **'Προπόνηση'**
  String get legendTraining;

  /// No description provided for @legendMatch.
  ///
  /// In el, this message translates to:
  /// **'Αγώνας'**
  String get legendMatch;

  /// No description provided for @myAttendance.
  ///
  /// In el, this message translates to:
  /// **'Η παρουσία μου'**
  String get myAttendance;

  /// No description provided for @attendedOf.
  ///
  /// In el, this message translates to:
  /// **'{attended} από {total} προπονήσεις'**
  String attendedOf(int attended, int total);

  /// No description provided for @notCountedInAttendance.
  ///
  /// In el, this message translates to:
  /// **'Τα μέλη της διοίκησης και του επιτελείου δεν μετράνε στις παρουσίες.'**
  String get notCountedInAttendance;

  /// No description provided for @upcomingSessions.
  ///
  /// In el, this message translates to:
  /// **'Επόμενες προπονήσεις'**
  String get upcomingSessions;

  /// No description provided for @pastSessions.
  ///
  /// In el, this message translates to:
  /// **'Προηγούμενες προπονήσεις'**
  String get pastSessions;

  /// No description provided for @newSession.
  ///
  /// In el, this message translates to:
  /// **'Νέα'**
  String get newSession;

  /// No description provided for @present.
  ///
  /// In el, this message translates to:
  /// **'Παρών'**
  String get present;

  /// No description provided for @absent.
  ///
  /// In el, this message translates to:
  /// **'Απών'**
  String get absent;

  /// No description provided for @presentCount.
  ///
  /// In el, this message translates to:
  /// **'{count} παρόντες'**
  String presentCount(int count);

  /// No description provided for @whoIsComing.
  ///
  /// In el, this message translates to:
  /// **'Ποιοι έρχονται'**
  String get whoIsComing;

  /// No description provided for @sendReminder.
  ///
  /// In el, this message translates to:
  /// **'Υπενθύμιση'**
  String get sendReminder;

  /// No description provided for @reminderSent.
  ///
  /// In el, this message translates to:
  /// **'Στάλθηκε υπενθύμιση σε {count} μέλη'**
  String reminderSent(int count);

  /// No description provided for @timeRange.
  ///
  /// In el, this message translates to:
  /// **'{start} – {end}'**
  String timeRange(String start, String end);

  /// No description provided for @inSquad.
  ///
  /// In el, this message translates to:
  /// **'Είσαι στην αποστολή'**
  String get inSquad;

  /// No description provided for @notInSquad.
  ///
  /// In el, this message translates to:
  /// **'Δεν είσαι στην αποστολή'**
  String get notInSquad;

  /// No description provided for @squadNotAnnounced.
  ///
  /// In el, this message translates to:
  /// **'Η αποστολή δεν έχει ανακοινωθεί ακόμα'**
  String get squadNotAnnounced;

  /// No description provided for @standings.
  ///
  /// In el, this message translates to:
  /// **'Βαθμολογία'**
  String get standings;

  /// No description provided for @standingsPos.
  ///
  /// In el, this message translates to:
  /// **'#'**
  String get standingsPos;

  /// No description provided for @standingsTeam.
  ///
  /// In el, this message translates to:
  /// **'ΟΜΑΔΑ'**
  String get standingsTeam;

  /// No description provided for @standingsPlayed.
  ///
  /// In el, this message translates to:
  /// **'Α'**
  String get standingsPlayed;

  /// No description provided for @standingsWon.
  ///
  /// In el, this message translates to:
  /// **'Ν'**
  String get standingsWon;

  /// No description provided for @standingsDrawn.
  ///
  /// In el, this message translates to:
  /// **'Ι'**
  String get standingsDrawn;

  /// No description provided for @standingsLost.
  ///
  /// In el, this message translates to:
  /// **'Η'**
  String get standingsLost;

  /// No description provided for @standingsPoints.
  ///
  /// In el, this message translates to:
  /// **'Β'**
  String get standingsPoints;

  /// No description provided for @results.
  ///
  /// In el, this message translates to:
  /// **'Αποτελέσματα'**
  String get results;

  /// No description provided for @noResults.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν αποτελέσματα ακόμα'**
  String get noResults;

  /// No description provided for @resultWin.
  ///
  /// In el, this message translates to:
  /// **'Ν'**
  String get resultWin;

  /// No description provided for @resultDraw.
  ///
  /// In el, this message translates to:
  /// **'Ι'**
  String get resultDraw;

  /// No description provided for @resultLoss.
  ///
  /// In el, this message translates to:
  /// **'Η'**
  String get resultLoss;

  /// No description provided for @cupRun.
  ///
  /// In el, this message translates to:
  /// **'Πορεία στο Κύπελλο'**
  String get cupRun;

  /// No description provided for @teamCards.
  ///
  /// In el, this message translates to:
  /// **'Κάρτες ομάδας'**
  String get teamCards;

  /// No description provided for @addCard.
  ///
  /// In el, this message translates to:
  /// **'Καταχώρηση'**
  String get addCard;

  /// No description provided for @noCards.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν κάρτες'**
  String get noCards;

  /// No description provided for @minuteShort.
  ///
  /// In el, this message translates to:
  /// **'{minute}΄'**
  String minuteShort(int minute);

  /// No description provided for @cardFormTitle.
  ///
  /// In el, this message translates to:
  /// **'Νέα κάρτα'**
  String get cardFormTitle;

  /// No description provided for @cardPlayer.
  ///
  /// In el, this message translates to:
  /// **'Παίκτης'**
  String get cardPlayer;

  /// No description provided for @cardMatch.
  ///
  /// In el, this message translates to:
  /// **'Αγώνας'**
  String get cardMatch;

  /// No description provided for @cardMinute.
  ///
  /// In el, this message translates to:
  /// **'Λεπτό'**
  String get cardMinute;

  /// No description provided for @cardType.
  ///
  /// In el, this message translates to:
  /// **'Τύπος'**
  String get cardType;

  /// No description provided for @cardYellow.
  ///
  /// In el, this message translates to:
  /// **'Κίτρινη'**
  String get cardYellow;

  /// No description provided for @cardRed.
  ///
  /// In el, this message translates to:
  /// **'Κόκκινη'**
  String get cardRed;

  /// No description provided for @cardReason.
  ///
  /// In el, this message translates to:
  /// **'Αιτία'**
  String get cardReason;

  /// No description provided for @cardNote.
  ///
  /// In el, this message translates to:
  /// **'Σημείωση (προαιρετικά)'**
  String get cardNote;

  /// No description provided for @cardMinuteInvalid.
  ///
  /// In el, this message translates to:
  /// **'Γράψε λεπτό από 1 έως 130'**
  String get cardMinuteInvalid;

  /// No description provided for @cardSaved.
  ///
  /// In el, this message translates to:
  /// **'Η κάρτα καταχωρήθηκε'**
  String get cardSaved;

  /// No description provided for @versus.
  ///
  /// In el, this message translates to:
  /// **'vs {opponent}'**
  String versus(String opponent);

  /// No description provided for @statMatches.
  ///
  /// In el, this message translates to:
  /// **'Αγώνες'**
  String get statMatches;

  /// No description provided for @statGoals.
  ///
  /// In el, this message translates to:
  /// **'Γκολ'**
  String get statGoals;

  /// No description provided for @statCards.
  ///
  /// In el, this message translates to:
  /// **'Κάρτες'**
  String get statCards;

  /// No description provided for @statAttendance.
  ///
  /// In el, this message translates to:
  /// **'Παρουσίες'**
  String get statAttendance;

  /// No description provided for @latestAnnouncements.
  ///
  /// In el, this message translates to:
  /// **'Τελευταίες ανακοινώσεις'**
  String get latestAnnouncements;

  /// No description provided for @myCards.
  ///
  /// In el, this message translates to:
  /// **'Οι κάρτες μου'**
  String get myCards;

  /// No description provided for @cleanRecord.
  ///
  /// In el, this message translates to:
  /// **'Καμία κάρτα. Μπράβο!'**
  String get cleanRecord;

  /// No description provided for @suspensionWarning.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =1{1 κίτρινη ακόμα = τιμωρία} other{{count} κίτρινες ακόμα = τιμωρία}}'**
  String suspensionWarning(int count);

  /// No description provided for @settings.
  ///
  /// In el, this message translates to:
  /// **'Ρυθμίσεις'**
  String get settings;

  /// No description provided for @teamRules.
  ///
  /// In el, this message translates to:
  /// **'Κανονισμός ομάδας'**
  String get teamRules;

  /// No description provided for @rulesAccepted.
  ///
  /// In el, this message translates to:
  /// **'Αποδεκτός'**
  String get rulesAccepted;

  /// No description provided for @rulesPending.
  ///
  /// In el, this message translates to:
  /// **'Εκκρεμεί'**
  String get rulesPending;

  /// No description provided for @notifications.
  ///
  /// In el, this message translates to:
  /// **'Ειδοποιήσεις'**
  String get notifications;

  /// No description provided for @language.
  ///
  /// In el, this message translates to:
  /// **'Γλώσσα'**
  String get language;

  /// No description provided for @changePassword.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγή κωδικού'**
  String get changePassword;

  /// No description provided for @manageMembers.
  ///
  /// In el, this message translates to:
  /// **'Διαχείριση μελών και ρόλων'**
  String get manageMembers;

  /// No description provided for @logout.
  ///
  /// In el, this message translates to:
  /// **'Αποσύνδεση'**
  String get logout;

  /// No description provided for @debugSwitchRole.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγή ρόλου (debug)'**
  String get debugSwitchRole;

  /// No description provided for @shirtAndPosition.
  ///
  /// In el, this message translates to:
  /// **'#{number} · {position}'**
  String shirtAndPosition(int number, String position);

  /// No description provided for @rulesVersion.
  ///
  /// In el, this message translates to:
  /// **'Έκδοση {version} · {date}'**
  String rulesVersion(String version, String date);

  /// No description provided for @rulesAcceptCheckbox.
  ///
  /// In el, this message translates to:
  /// **'Διάβασα και αποδέχομαι'**
  String get rulesAcceptCheckbox;

  /// No description provided for @rulesAcceptButton.
  ///
  /// In el, this message translates to:
  /// **'Αποδοχή'**
  String get rulesAcceptButton;

  /// No description provided for @rulesAcceptedOn.
  ///
  /// In el, this message translates to:
  /// **'Αποδέχτηκες τον κανονισμό στις {date}'**
  String rulesAcceptedOn(String date);

  /// No description provided for @manage.
  ///
  /// In el, this message translates to:
  /// **'Διαχείριση'**
  String get manage;

  /// No description provided for @add.
  ///
  /// In el, this message translates to:
  /// **'Προσθήκη'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In el, this message translates to:
  /// **'Διαγραφή'**
  String get delete;

  /// No description provided for @saved.
  ///
  /// In el, this message translates to:
  /// **'Αποθηκεύτηκε'**
  String get saved;

  /// No description provided for @deleted.
  ///
  /// In el, this message translates to:
  /// **'Διαγράφηκε'**
  String get deleted;

  /// No description provided for @invalidNumber.
  ///
  /// In el, this message translates to:
  /// **'Μη έγκυρος αριθμός'**
  String get invalidNumber;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In el, this message translates to:
  /// **'Διαγραφή;'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteBody.
  ///
  /// In el, this message translates to:
  /// **'Να διαγραφεί «{name}»; Αυτό δεν αναιρείται.'**
  String confirmDeleteBody(String name);

  /// No description provided for @tileMembersCoach.
  ///
  /// In el, this message translates to:
  /// **'Παίκτες'**
  String get tileMembersCoach;

  /// No description provided for @tileOpponents.
  ///
  /// In el, this message translates to:
  /// **'Αντίπαλοι'**
  String get tileOpponents;

  /// No description provided for @membersNew.
  ///
  /// In el, this message translates to:
  /// **'Νέο μέλος'**
  String get membersNew;

  /// No description provided for @playersNew.
  ///
  /// In el, this message translates to:
  /// **'Νέος παίκτης'**
  String get playersNew;

  /// No description provided for @memberEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία μέλους'**
  String get memberEdit;

  /// No description provided for @fieldFullName.
  ///
  /// In el, this message translates to:
  /// **'Ονοματεπώνυμο'**
  String get fieldFullName;

  /// No description provided for @fieldTitle.
  ///
  /// In el, this message translates to:
  /// **'Τίτλος (π.χ. Πρόεδρος, Ποδοσφαιριστής)'**
  String get fieldTitle;

  /// No description provided for @fieldLevel.
  ///
  /// In el, this message translates to:
  /// **'Ρόλος στην εφαρμογή'**
  String get fieldLevel;

  /// No description provided for @fieldShirtNumber.
  ///
  /// In el, this message translates to:
  /// **'Αριθμός φανέλας'**
  String get fieldShirtNumber;

  /// No description provided for @fieldPosition.
  ///
  /// In el, this message translates to:
  /// **'Θέση'**
  String get fieldPosition;

  /// No description provided for @fieldPhone.
  ///
  /// In el, this message translates to:
  /// **'Τηλέφωνο'**
  String get fieldPhone;

  /// No description provided for @fieldInjured.
  ///
  /// In el, this message translates to:
  /// **'Τραυματίας'**
  String get fieldInjured;

  /// No description provided for @shirtNumberRange.
  ///
  /// In el, this message translates to:
  /// **'Από 1 έως 99'**
  String get shirtNumberRange;

  /// No description provided for @sendInvite.
  ///
  /// In el, this message translates to:
  /// **'Αποστολή πρόσκλησης με email'**
  String get sendInvite;

  /// No description provided for @sendInviteHint.
  ///
  /// In el, this message translates to:
  /// **'Αντί για προσωρινό κωδικό. Χρειάζεται ρύθμιση email (SMTP) στο Supabase.'**
  String get sendInviteHint;

  /// No description provided for @coachCreatesPlayersOnly.
  ///
  /// In el, this message translates to:
  /// **'Ως προπονητής δημιουργείς και επεξεργάζεσαι μόνο παίκτες.'**
  String get coachCreatesPlayersOnly;

  /// No description provided for @tempPasswordTitle.
  ///
  /// In el, this message translates to:
  /// **'Προσωρινός κωδικός'**
  String get tempPasswordTitle;

  /// No description provided for @tempPasswordBody.
  ///
  /// In el, this message translates to:
  /// **'Δώσε αυτόν τον κωδικό στον/στην {name}. Εμφανίζεται μόνο τώρα. Στην πρώτη σύνδεση θα ορίσει δικό του/της.'**
  String tempPasswordBody(String name);

  /// No description provided for @copy.
  ///
  /// In el, this message translates to:
  /// **'Αντιγραφή'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In el, this message translates to:
  /// **'Αντιγράφηκε'**
  String get copied;

  /// No description provided for @done.
  ///
  /// In el, this message translates to:
  /// **'Έγινε'**
  String get done;

  /// No description provided for @inviteSent.
  ///
  /// In el, this message translates to:
  /// **'Στάλθηκε πρόσκληση στο {email}'**
  String inviteSent(String email);

  /// No description provided for @resetPassword.
  ///
  /// In el, this message translates to:
  /// **'Νέος προσωρινός κωδικός'**
  String get resetPassword;

  /// No description provided for @resetPasswordConfirm.
  ///
  /// In el, this message translates to:
  /// **'Ο τωρινός κωδικός του/της {name} θα σταματήσει να ισχύει.'**
  String resetPasswordConfirm(String name);

  /// No description provided for @deactivate.
  ///
  /// In el, this message translates to:
  /// **'Απενεργοποίηση'**
  String get deactivate;

  /// No description provided for @reactivate.
  ///
  /// In el, this message translates to:
  /// **'Επανενεργοποίηση'**
  String get reactivate;

  /// No description provided for @inactive.
  ///
  /// In el, this message translates to:
  /// **'Ανενεργό'**
  String get inactive;

  /// No description provided for @showInactive.
  ///
  /// In el, this message translates to:
  /// **'Εμφάνιση ανενεργών'**
  String get showInactive;

  /// No description provided for @deleteMemberBody.
  ///
  /// In el, this message translates to:
  /// **'Θα διαγραφούν ο λογαριασμός του/της {name} και οι παρουσίες, οι κάρτες και τα γκολ του/της. Για να κρατήσεις το ιστορικό, προτίμησε απενεργοποίηση.'**
  String deleteMemberBody(String name);

  /// No description provided for @noPosition.
  ///
  /// In el, this message translates to:
  /// **'Χωρίς θέση'**
  String get noPosition;

  /// No description provided for @mustChangePasswordBadge.
  ///
  /// In el, this message translates to:
  /// **'Περιμένει νέο κωδικό'**
  String get mustChangePasswordBadge;

  /// No description provided for @trainingNew.
  ///
  /// In el, this message translates to:
  /// **'Νέα προπόνηση'**
  String get trainingNew;

  /// No description provided for @trainingEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία προπόνησης'**
  String get trainingEdit;

  /// No description provided for @fieldDate.
  ///
  /// In el, this message translates to:
  /// **'Ημερομηνία'**
  String get fieldDate;

  /// No description provided for @fieldStart.
  ///
  /// In el, this message translates to:
  /// **'Έναρξη'**
  String get fieldStart;

  /// No description provided for @fieldEnd.
  ///
  /// In el, this message translates to:
  /// **'Λήξη'**
  String get fieldEnd;

  /// No description provided for @fieldPlace.
  ///
  /// In el, this message translates to:
  /// **'Τόπος'**
  String get fieldPlace;

  /// No description provided for @fieldFocus.
  ///
  /// In el, this message translates to:
  /// **'Αντικείμενο'**
  String get fieldFocus;

  /// No description provided for @endBeforeStart.
  ///
  /// In el, this message translates to:
  /// **'Η λήξη πρέπει να είναι μετά την έναρξη'**
  String get endBeforeStart;

  /// No description provided for @cancelSession.
  ///
  /// In el, this message translates to:
  /// **'Ακύρωση προπόνησης'**
  String get cancelSession;

  /// No description provided for @restoreSession.
  ///
  /// In el, this message translates to:
  /// **'Επαναφορά'**
  String get restoreSession;

  /// No description provided for @cancelled.
  ///
  /// In el, this message translates to:
  /// **'Ακυρώθηκε'**
  String get cancelled;

  /// No description provided for @markPresence.
  ///
  /// In el, this message translates to:
  /// **'Παρουσίες'**
  String get markPresence;

  /// No description provided for @presenceUnknown.
  ///
  /// In el, this message translates to:
  /// **'Δεν καταγράφηκε'**
  String get presenceUnknown;

  /// No description provided for @matchNew.
  ///
  /// In el, this message translates to:
  /// **'Νέος αγώνας'**
  String get matchNew;

  /// No description provided for @matchEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία αγώνα'**
  String get matchEdit;

  /// No description provided for @fieldCompetition.
  ///
  /// In el, this message translates to:
  /// **'Διοργάνωση'**
  String get fieldCompetition;

  /// No description provided for @fieldRound.
  ///
  /// In el, this message translates to:
  /// **'Αγωνιστική / φάση'**
  String get fieldRound;

  /// No description provided for @fieldOpponent.
  ///
  /// In el, this message translates to:
  /// **'Αντίπαλος'**
  String get fieldOpponent;

  /// No description provided for @homeGame.
  ///
  /// In el, this message translates to:
  /// **'Εντός έδρας'**
  String get homeGame;

  /// No description provided for @fieldVenue.
  ///
  /// In el, this message translates to:
  /// **'Γήπεδο'**
  String get fieldVenue;

  /// No description provided for @fieldMeetTime.
  ///
  /// In el, this message translates to:
  /// **'Ώρα συγκέντρωσης'**
  String get fieldMeetTime;

  /// No description provided for @fieldSeason.
  ///
  /// In el, this message translates to:
  /// **'Σεζόν'**
  String get fieldSeason;

  /// No description provided for @noOpponentsYet.
  ///
  /// In el, this message translates to:
  /// **'Πρόσθεσε πρώτα αντιπάλους (Διαχείριση → Αντίπαλοι).'**
  String get noOpponentsYet;

  /// No description provided for @squad.
  ///
  /// In el, this message translates to:
  /// **'Αποστολή'**
  String get squad;

  /// No description provided for @squadEdit.
  ///
  /// In el, this message translates to:
  /// **'Επιλογή αποστολής'**
  String get squadEdit;

  /// No description provided for @squadPublish.
  ///
  /// In el, this message translates to:
  /// **'Ανακοίνωση'**
  String get squadPublish;

  /// No description provided for @squadUnpublish.
  ///
  /// In el, this message translates to:
  /// **'Απόσυρση'**
  String get squadUnpublish;

  /// No description provided for @squadPublishedBadge.
  ///
  /// In el, this message translates to:
  /// **'Ανακοινώθηκε'**
  String get squadPublishedBadge;

  /// No description provided for @squadDraftBadge.
  ///
  /// In el, this message translates to:
  /// **'Πρόχειρη'**
  String get squadDraftBadge;

  /// No description provided for @squadCount.
  ///
  /// In el, this message translates to:
  /// **'{count} παίκτες'**
  String squadCount(int count);

  /// No description provided for @playedLabel.
  ///
  /// In el, this message translates to:
  /// **'Έπαιξε'**
  String get playedLabel;

  /// No description provided for @score.
  ///
  /// In el, this message translates to:
  /// **'Σκορ'**
  String get score;

  /// No description provided for @ourGoals.
  ///
  /// In el, this message translates to:
  /// **'Εμείς'**
  String get ourGoals;

  /// No description provided for @theirGoals.
  ///
  /// In el, this message translates to:
  /// **'Αντίπαλος'**
  String get theirGoals;

  /// No description provided for @clearScore.
  ///
  /// In el, this message translates to:
  /// **'Χωρίς σκορ'**
  String get clearScore;

  /// No description provided for @goalsAssists.
  ///
  /// In el, this message translates to:
  /// **'Γκολ & ασίστ'**
  String get goalsAssists;

  /// No description provided for @eventGoal.
  ///
  /// In el, this message translates to:
  /// **'Γκολ'**
  String get eventGoal;

  /// No description provided for @eventAssist.
  ///
  /// In el, this message translates to:
  /// **'Ασίστ'**
  String get eventAssist;

  /// No description provided for @noEvents.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχουν καταχωριστεί γκολ'**
  String get noEvents;

  /// No description provided for @editCard.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία κάρτας'**
  String get editCard;

  /// No description provided for @minuteOptional.
  ///
  /// In el, this message translates to:
  /// **'Λεπτό (προαιρετικά)'**
  String get minuteOptional;

  /// No description provided for @opponentNew.
  ///
  /// In el, this message translates to:
  /// **'Νέος αντίπαλος'**
  String get opponentNew;

  /// No description provided for @opponentEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία αντιπάλου'**
  String get opponentEdit;

  /// No description provided for @fieldTeamName.
  ///
  /// In el, this message translates to:
  /// **'Όνομα ομάδας'**
  String get fieldTeamName;

  /// No description provided for @fieldShortName.
  ///
  /// In el, this message translates to:
  /// **'Σύντομο όνομα (προαιρετικά)'**
  String get fieldShortName;

  /// No description provided for @teamCrest.
  ///
  /// In el, this message translates to:
  /// **'Σήμα ομάδας'**
  String get teamCrest;

  /// No description provided for @teamCrestChange.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγή εικόνας'**
  String get teamCrestChange;

  /// No description provided for @teamCrestRemove.
  ///
  /// In el, this message translates to:
  /// **'Αφαίρεση'**
  String get teamCrestRemove;

  /// No description provided for @teamCrestHint.
  ///
  /// In el, this message translates to:
  /// **'PNG ή JPG. Καλύτερα τετράγωνη εικόνα με διάφανο ή λευκό φόντο. Χωρίς εικόνα φαίνεται το αρχικό γράμμα της ομάδας.'**
  String get teamCrestHint;

  /// No description provided for @ourTeamBadge.
  ///
  /// In el, this message translates to:
  /// **'Η ομάδα μας'**
  String get ourTeamBadge;

  /// No description provided for @standingNew.
  ///
  /// In el, this message translates to:
  /// **'Προσθήκη ομάδας'**
  String get standingNew;

  /// No description provided for @standingEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία γραμμής'**
  String get standingEdit;

  /// No description provided for @fieldGoalsFor.
  ///
  /// In el, this message translates to:
  /// **'Γκολ υπέρ'**
  String get fieldGoalsFor;

  /// No description provided for @fieldGoalsAgainst.
  ///
  /// In el, this message translates to:
  /// **'Γκολ κατά'**
  String get fieldGoalsAgainst;

  /// No description provided for @fieldStandingPosition.
  ///
  /// In el, this message translates to:
  /// **'Θέση στη βαθμολογία'**
  String get fieldStandingPosition;

  /// No description provided for @pointsAuto.
  ///
  /// In el, this message translates to:
  /// **'Βαθμοί: {points} (3 × νίκες + ισοπαλίες)'**
  String pointsAuto(int points);

  /// No description provided for @playedMismatch.
  ///
  /// In el, this message translates to:
  /// **'Οι αγώνες πρέπει να είναι νίκες + ισοπαλίες + ήττες'**
  String get playedMismatch;

  /// No description provided for @allTeamsInTable.
  ///
  /// In el, this message translates to:
  /// **'Όλες οι ομάδες είναι ήδη στη βαθμολογία'**
  String get allTeamsInTable;

  /// No description provided for @announcementNew.
  ///
  /// In el, this message translates to:
  /// **'Νέα ανακοίνωση'**
  String get announcementNew;

  /// No description provided for @fieldAnnTitle.
  ///
  /// In el, this message translates to:
  /// **'Τίτλος'**
  String get fieldAnnTitle;

  /// No description provided for @fieldAnnBody.
  ///
  /// In el, this message translates to:
  /// **'Κείμενο'**
  String get fieldAnnBody;

  /// No description provided for @fieldAudience.
  ///
  /// In el, this message translates to:
  /// **'Για'**
  String get fieldAudience;

  /// No description provided for @sectionNew.
  ///
  /// In el, this message translates to:
  /// **'Νέα ενότητα'**
  String get sectionNew;

  /// No description provided for @sectionEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία ενότητας'**
  String get sectionEdit;

  /// No description provided for @fieldSectionTitle.
  ///
  /// In el, this message translates to:
  /// **'Τίτλος ενότητας'**
  String get fieldSectionTitle;

  /// No description provided for @fieldSectionBody.
  ///
  /// In el, this message translates to:
  /// **'Κείμενο'**
  String get fieldSectionBody;

  /// No description provided for @moveUp.
  ///
  /// In el, this message translates to:
  /// **'Πάνω'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In el, this message translates to:
  /// **'Κάτω'**
  String get moveDown;

  /// No description provided for @publishVersion.
  ///
  /// In el, this message translates to:
  /// **'Δημοσίευση νέας έκδοσης'**
  String get publishVersion;

  /// No description provided for @publishVersionBody.
  ///
  /// In el, this message translates to:
  /// **'Όλα τα μέλη θα πρέπει να αποδεχτούν ξανά τον κανονισμό.'**
  String get publishVersionBody;

  /// No description provided for @fieldVersion.
  ///
  /// In el, this message translates to:
  /// **'Έκδοση (π.χ. 2.0)'**
  String get fieldVersion;

  /// No description provided for @rulesEditHint.
  ///
  /// In el, this message translates to:
  /// **'Οι αλλαγές εδώ διορθώνουν την τρέχουσα έκδοση. Για να ξαναζητηθεί αποδοχή από όλους, δημοσίευσε νέα έκδοση.'**
  String get rulesEditHint;

  /// No description provided for @versionPublished.
  ///
  /// In el, this message translates to:
  /// **'Δημοσιεύτηκε η έκδοση {version}'**
  String versionPublished(String version);

  /// No description provided for @yellowsSetting.
  ///
  /// In el, this message translates to:
  /// **'Κίτρινες κάρτες για τιμωρία'**
  String get yellowsSetting;

  /// No description provided for @yellowsSettingHint.
  ///
  /// In el, this message translates to:
  /// **'Μετά από τόσες κίτρινες ο παίκτης χάνει τον επόμενο αγώνα.'**
  String get yellowsSettingHint;

  /// No description provided for @details.
  ///
  /// In el, this message translates to:
  /// **'Λεπτομέρειες'**
  String get details;

  /// No description provided for @tabSchedule.
  ///
  /// In el, this message translates to:
  /// **'Πρόγραμμα'**
  String get tabSchedule;

  /// No description provided for @tabNext.
  ///
  /// In el, this message translates to:
  /// **'Επόμενη'**
  String get tabNext;

  /// No description provided for @tabExercises.
  ///
  /// In el, this message translates to:
  /// **'Ασκήσεις'**
  String get tabExercises;

  /// No description provided for @tabPlayers.
  ///
  /// In el, this message translates to:
  /// **'Παίκτες'**
  String get tabPlayers;

  /// No description provided for @tabMyStats.
  ///
  /// In el, this message translates to:
  /// **'Στατιστικά'**
  String get tabMyStats;

  /// No description provided for @viewWeek.
  ///
  /// In el, this message translates to:
  /// **'Εβδομάδα'**
  String get viewWeek;

  /// No description provided for @viewMonth.
  ///
  /// In el, this message translates to:
  /// **'Μήνες'**
  String get viewMonth;

  /// No description provided for @weekRange.
  ///
  /// In el, this message translates to:
  /// **'{start} – {end}'**
  String weekRange(String start, String end);

  /// No description provided for @thisWeek.
  ///
  /// In el, this message translates to:
  /// **'Αυτή η εβδομάδα'**
  String get thisWeek;

  /// No description provided for @noSessionsThisWeek.
  ///
  /// In el, this message translates to:
  /// **'Καμία προπόνηση αυτή την εβδομάδα'**
  String get noSessionsThisWeek;

  /// No description provided for @weeklyTemplates.
  ///
  /// In el, this message translates to:
  /// **'Εβδομαδιαίο πρόγραμμα'**
  String get weeklyTemplates;

  /// No description provided for @templateNew.
  ///
  /// In el, this message translates to:
  /// **'Νέα σταθερή προπόνηση'**
  String get templateNew;

  /// No description provided for @templateEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία σταθερής προπόνησης'**
  String get templateEdit;

  /// No description provided for @fieldWeekday.
  ///
  /// In el, this message translates to:
  /// **'Ημέρα'**
  String get fieldWeekday;

  /// No description provided for @fieldValidFrom.
  ///
  /// In el, this message translates to:
  /// **'Ισχύει από'**
  String get fieldValidFrom;

  /// No description provided for @fieldValidTo.
  ///
  /// In el, this message translates to:
  /// **'Ισχύει έως (προαιρετικά)'**
  String get fieldValidTo;

  /// No description provided for @templateActive.
  ///
  /// In el, this message translates to:
  /// **'Ενεργή'**
  String get templateActive;

  /// No description provided for @noTemplates.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχεις ορίσει σταθερές προπονήσεις. Πρόσθεσε π.χ. Δευτέρα 19:30.'**
  String get noTemplates;

  /// No description provided for @generateSchedule.
  ///
  /// In el, this message translates to:
  /// **'Δημιουργία προγράμματος'**
  String get generateSchedule;

  /// No description provided for @generateScheduleBody.
  ///
  /// In el, this message translates to:
  /// **'Δημιουργούνται οι προπονήσεις για τις σταθερές ημέρες στο διάστημα που θα επιλέξεις. Όσες υπάρχουν ήδη (ή έχεις μεταφέρει/ακυρώσει/διαγράψει) δεν αλλάζουν.'**
  String get generateScheduleBody;

  /// No description provided for @generatedCount.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =0{Δεν χρειάστηκε νέα προπόνηση} =1{Δημιουργήθηκε 1 προπόνηση} other{Δημιουργήθηκαν {count} προπονήσεις}}'**
  String generatedCount(int count);

  /// No description provided for @moveSession.
  ///
  /// In el, this message translates to:
  /// **'Μεταφορά'**
  String get moveSession;

  /// No description provided for @moveSessionTitle.
  ///
  /// In el, this message translates to:
  /// **'Μεταφορά προπόνησης'**
  String get moveSessionTitle;

  /// No description provided for @movedFrom.
  ///
  /// In el, this message translates to:
  /// **'Μεταφέρθηκε από {date}'**
  String movedFrom(String date);

  /// No description provided for @cancelReasonTitle.
  ///
  /// In el, this message translates to:
  /// **'Ακύρωση προπόνησης'**
  String get cancelReasonTitle;

  /// No description provided for @cancelReasonField.
  ///
  /// In el, this message translates to:
  /// **'Αιτία (θα τη δουν οι παίκτες)'**
  String get cancelReasonField;

  /// No description provided for @cancelledWithReason.
  ///
  /// In el, this message translates to:
  /// **'Ακυρώθηκε: {reason}'**
  String cancelledWithReason(String reason);

  /// No description provided for @playersNotified.
  ///
  /// In el, this message translates to:
  /// **'Οι παίκτες ενημερώθηκαν με ανακοίνωση'**
  String get playersNotified;

  /// No description provided for @sessionPlan.
  ///
  /// In el, this message translates to:
  /// **'Πλάνο προπόνησης'**
  String get sessionPlan;

  /// No description provided for @planNotPublished.
  ///
  /// In el, this message translates to:
  /// **'Το πλάνο δεν έχει δημοσιευτεί ακόμα'**
  String get planNotPublished;

  /// No description provided for @planEmpty.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν ασκήσεις στο πλάνο'**
  String get planEmpty;

  /// No description provided for @addExercise.
  ///
  /// In el, this message translates to:
  /// **'Προσθήκη άσκησης'**
  String get addExercise;

  /// No description provided for @copyPlan.
  ///
  /// In el, this message translates to:
  /// **'Αντιγραφή πλάνου από προηγούμενη'**
  String get copyPlan;

  /// No description provided for @noPreviousPlans.
  ///
  /// In el, this message translates to:
  /// **'Δεν βρέθηκε προηγούμενη προπόνηση με πλάνο'**
  String get noPreviousPlans;

  /// No description provided for @planTotal.
  ///
  /// In el, this message translates to:
  /// **'Σύνολο {planned} από {length} λεπτά'**
  String planTotal(int planned, int length);

  /// No description provided for @planTooLong.
  ///
  /// In el, this message translates to:
  /// **'Το πλάνο ξεπερνά τη διάρκεια της προπόνησης'**
  String get planTooLong;

  /// No description provided for @publishPlan.
  ///
  /// In el, this message translates to:
  /// **'Δημοσίευση στους παίκτες'**
  String get publishPlan;

  /// No description provided for @planPublishedBadge.
  ///
  /// In el, this message translates to:
  /// **'Δημοσιευμένο'**
  String get planPublishedBadge;

  /// No description provided for @planDraftBadge.
  ///
  /// In el, this message translates to:
  /// **'Πρόχειρο'**
  String get planDraftBadge;

  /// No description provided for @expectedPlayers.
  ///
  /// In el, this message translates to:
  /// **'Αναμένονται {count}'**
  String expectedPlayers(int count);

  /// No description provided for @needsPlayers.
  ///
  /// In el, this message translates to:
  /// **'Χρειάζεται {min}+, αναμένονται {expected}'**
  String needsPlayers(int min, int expected);

  /// No description provided for @tooManyPlayers.
  ///
  /// In el, this message translates to:
  /// **'Έως {max} παίκτες, αναμένονται {expected}'**
  String tooManyPlayers(int max, int expected);

  /// No description provided for @alternatives.
  ///
  /// In el, this message translates to:
  /// **'Εναλλακτικές:'**
  String get alternatives;

  /// No description provided for @minutesShort.
  ///
  /// In el, this message translates to:
  /// **'{count}΄'**
  String minutesShort(int count);

  /// No description provided for @durationOverride.
  ///
  /// In el, this message translates to:
  /// **'Διάρκεια (λεπτά)'**
  String get durationOverride;

  /// No description provided for @planNotes.
  ///
  /// In el, this message translates to:
  /// **'Σημειώσεις'**
  String get planNotes;

  /// No description provided for @noNextSession.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχει επόμενη προπόνηση'**
  String get noNextSession;

  /// No description provided for @exerciseNew.
  ///
  /// In el, this message translates to:
  /// **'Νέα άσκηση'**
  String get exerciseNew;

  /// No description provided for @exerciseEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία άσκησης'**
  String get exerciseEdit;

  /// No description provided for @exerciseSearch.
  ///
  /// In el, this message translates to:
  /// **'Αναζήτηση άσκησης'**
  String get exerciseSearch;

  /// No description provided for @allCategories.
  ///
  /// In el, this message translates to:
  /// **'Όλες'**
  String get allCategories;

  /// No description provided for @noExercises.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν ασκήσεις ακόμα'**
  String get noExercises;

  /// No description provided for @showArchived.
  ///
  /// In el, this message translates to:
  /// **'Εμφάνιση αρχειοθετημένων'**
  String get showArchived;

  /// No description provided for @archived.
  ///
  /// In el, this message translates to:
  /// **'Αρχειοθετημένη'**
  String get archived;

  /// No description provided for @archive.
  ///
  /// In el, this message translates to:
  /// **'Αρχειοθέτηση'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In el, this message translates to:
  /// **'Επαναφορά από αρχείο'**
  String get unarchive;

  /// No description provided for @exerciseArchivedInstead.
  ///
  /// In el, this message translates to:
  /// **'Η άσκηση χρησιμοποιείται σε πλάνα, οπότε αρχειοθετήθηκε αντί να διαγραφεί'**
  String get exerciseArchivedInstead;

  /// No description provided for @fieldExerciseName.
  ///
  /// In el, this message translates to:
  /// **'Όνομα άσκησης'**
  String get fieldExerciseName;

  /// No description provided for @fieldCategory.
  ///
  /// In el, this message translates to:
  /// **'Κατηγορία'**
  String get fieldCategory;

  /// No description provided for @fieldDescription.
  ///
  /// In el, this message translates to:
  /// **'Πώς γίνεται'**
  String get fieldDescription;

  /// No description provided for @fieldPurpose.
  ///
  /// In el, this message translates to:
  /// **'Γιατί την κάνουμε'**
  String get fieldPurpose;

  /// No description provided for @fieldBenefits.
  ///
  /// In el, this message translates to:
  /// **'Πού μας βοηθάει'**
  String get fieldBenefits;

  /// No description provided for @fieldDuration.
  ///
  /// In el, this message translates to:
  /// **'Διάρκεια (λεπτά)'**
  String get fieldDuration;

  /// No description provided for @fieldMinPlayers.
  ///
  /// In el, this message translates to:
  /// **'Ελάχιστοι παίκτες'**
  String get fieldMinPlayers;

  /// No description provided for @fieldMaxPlayers.
  ///
  /// In el, this message translates to:
  /// **'Μέγιστοι (προαιρετικά)'**
  String get fieldMaxPlayers;

  /// No description provided for @fieldIntensity.
  ///
  /// In el, this message translates to:
  /// **'Ένταση'**
  String get fieldIntensity;

  /// No description provided for @fieldEquipment.
  ///
  /// In el, this message translates to:
  /// **'Εξοπλισμός'**
  String get fieldEquipment;

  /// No description provided for @fieldMedia.
  ///
  /// In el, this message translates to:
  /// **'Βίντεο ή εικόνα'**
  String get fieldMedia;

  /// No description provided for @mediaNone.
  ///
  /// In el, this message translates to:
  /// **'Κανένα'**
  String get mediaNone;

  /// No description provided for @mediaYoutube.
  ///
  /// In el, this message translates to:
  /// **'YouTube'**
  String get mediaYoutube;

  /// No description provided for @mediaImage.
  ///
  /// In el, this message translates to:
  /// **'Εικόνα'**
  String get mediaImage;

  /// No description provided for @fieldYoutubeUrl.
  ///
  /// In el, this message translates to:
  /// **'Σύνδεσμος YouTube'**
  String get fieldYoutubeUrl;

  /// No description provided for @invalidYoutube.
  ///
  /// In el, this message translates to:
  /// **'Δεν είναι έγκυρος σύνδεσμος YouTube'**
  String get invalidYoutube;

  /// No description provided for @pickImage.
  ///
  /// In el, this message translates to:
  /// **'Επιλογή εικόνας'**
  String get pickImage;

  /// No description provided for @changeImage.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγή εικόνας'**
  String get changeImage;

  /// No description provided for @imageRequired.
  ///
  /// In el, this message translates to:
  /// **'Επίλεξε μια εικόνα'**
  String get imageRequired;

  /// No description provided for @watchOnYoutube.
  ///
  /// In el, this message translates to:
  /// **'Δες το στο YouTube'**
  String get watchOnYoutube;

  /// No description provided for @players.
  ///
  /// In el, this message translates to:
  /// **'{min}–{max} παίκτες'**
  String players(int min, String max);

  /// No description provided for @intensityLow.
  ///
  /// In el, this message translates to:
  /// **'Χαμηλή'**
  String get intensityLow;

  /// No description provided for @intensityMedium.
  ///
  /// In el, this message translates to:
  /// **'Μέτρια'**
  String get intensityMedium;

  /// No description provided for @intensityHigh.
  ///
  /// In el, this message translates to:
  /// **'Υψηλή'**
  String get intensityHigh;

  /// No description provided for @catWarmup.
  ///
  /// In el, this message translates to:
  /// **'Προθέρμανση'**
  String get catWarmup;

  /// No description provided for @catTechnique.
  ///
  /// In el, this message translates to:
  /// **'Τεχνική'**
  String get catTechnique;

  /// No description provided for @catTactics.
  ///
  /// In el, this message translates to:
  /// **'Τακτική'**
  String get catTactics;

  /// No description provided for @catFitness.
  ///
  /// In el, this message translates to:
  /// **'Φυσική κατάσταση'**
  String get catFitness;

  /// No description provided for @catSetPieces.
  ///
  /// In el, this message translates to:
  /// **'Στημένες φάσεις'**
  String get catSetPieces;

  /// No description provided for @catGoalkeepers.
  ///
  /// In el, this message translates to:
  /// **'Τερματοφύλακες'**
  String get catGoalkeepers;

  /// No description provided for @catCooldown.
  ///
  /// In el, this message translates to:
  /// **'Αποθεραπεία'**
  String get catCooldown;

  /// No description provided for @playersViewSession.
  ///
  /// In el, this message translates to:
  /// **'Προπόνηση'**
  String get playersViewSession;

  /// No description provided for @playersViewPlayers.
  ///
  /// In el, this message translates to:
  /// **'Παίκτες'**
  String get playersViewPlayers;

  /// No description provided for @playersViewTeam.
  ///
  /// In el, this message translates to:
  /// **'Ομάδα'**
  String get playersViewTeam;

  /// No description provided for @comingList.
  ///
  /// In el, this message translates to:
  /// **'Έρχονται'**
  String get comingList;

  /// No description provided for @notComingList.
  ///
  /// In el, this message translates to:
  /// **'Δεν έρχονται'**
  String get notComingList;

  /// No description provided for @noReplyList.
  ///
  /// In el, this message translates to:
  /// **'Χωρίς απάντηση'**
  String get noReplyList;

  /// No description provided for @reminderTitle.
  ///
  /// In el, this message translates to:
  /// **'Υπενθύμιση προπόνησης'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In el, this message translates to:
  /// **'Δήλωσε αν θα έρθεις στην προπόνηση της {date}.'**
  String reminderBody(String date);

  /// No description provided for @reminderPosted.
  ///
  /// In el, this message translates to:
  /// **'Η υπενθύμιση δημοσιεύτηκε ως ανακοίνωση'**
  String get reminderPosted;

  /// No description provided for @sortByName.
  ///
  /// In el, this message translates to:
  /// **'Όνομα'**
  String get sortByName;

  /// No description provided for @sortBySeason.
  ///
  /// In el, this message translates to:
  /// **'Σεζόν %'**
  String get sortBySeason;

  /// No description provided for @sortByLast4.
  ///
  /// In el, this message translates to:
  /// **'4 εβδ. %'**
  String get sortByLast4;

  /// No description provided for @statSeason.
  ///
  /// In el, this message translates to:
  /// **'Σεζόν'**
  String get statSeason;

  /// No description provided for @statLast4.
  ///
  /// In el, this message translates to:
  /// **'Τελευταίες 4 εβδομάδες'**
  String get statLast4;

  /// No description provided for @statStreak.
  ///
  /// In el, this message translates to:
  /// **'Σερί παρουσιών'**
  String get statStreak;

  /// No description provided for @statLastAbsence.
  ///
  /// In el, this message translates to:
  /// **'Τελευταία απουσία'**
  String get statLastAbsence;

  /// No description provided for @statResponseRate.
  ///
  /// In el, this message translates to:
  /// **'Απαντά εγκαίρως'**
  String get statResponseRate;

  /// No description provided for @statNoShows.
  ///
  /// In el, this message translates to:
  /// **'Είπε ναι, δεν ήρθε'**
  String get statNoShows;

  /// No description provided for @statMatchesPlayed.
  ///
  /// In el, this message translates to:
  /// **'Αγώνες που έπαιξε'**
  String get statMatchesPlayed;

  /// No description provided for @attendedOfTotal.
  ///
  /// In el, this message translates to:
  /// **'{attended}/{total}'**
  String attendedOfTotal(int attended, int total);

  /// No description provided for @noStatsYet.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν ακόμα ολοκληρωμένες προπονήσεις αυτή τη σεζόν'**
  String get noStatsYet;

  /// No description provided for @teamAverage.
  ///
  /// In el, this message translates to:
  /// **'Μέση προσέλευση ανά προπόνηση'**
  String get teamAverage;

  /// No description provided for @weeklyTrend.
  ///
  /// In el, this message translates to:
  /// **'Πορεία ανά εβδομάδα'**
  String get weeklyTrend;

  /// No description provided for @byWeekday.
  ///
  /// In el, this message translates to:
  /// **'Ανά ημέρα'**
  String get byWeekday;

  /// No description provided for @leaderboard.
  ///
  /// In el, this message translates to:
  /// **'Πρώτοι σε παρουσίες'**
  String get leaderboard;

  /// No description provided for @atRisk.
  ///
  /// In el, this message translates to:
  /// **'Σε κίνδυνο (<50% στις 4 εβδομάδες)'**
  String get atRisk;

  /// No description provided for @nobodyAtRisk.
  ///
  /// In el, this message translates to:
  /// **'Κανείς σε κίνδυνο 👍'**
  String get nobodyAtRisk;

  /// No description provided for @percent.
  ///
  /// In el, this message translates to:
  /// **'{value}%'**
  String percent(String value);

  /// No description provided for @notAPlayerStats.
  ///
  /// In el, this message translates to:
  /// **'Τα στατιστικά αφορούν μόνο παίκτες με αριθμό φανέλας.'**
  String get notAPlayerStats;

  /// No description provided for @rsvpLate.
  ///
  /// In el, this message translates to:
  /// **'Θα αργήσω'**
  String get rsvpLate;

  /// No description provided for @lateEtaTitle.
  ///
  /// In el, this message translates to:
  /// **'Τι ώρα περίπου θα έρθεις;'**
  String get lateEtaTitle;

  /// No description provided for @lateEtaSkip.
  ///
  /// In el, this message translates to:
  /// **'Χωρίς ώρα'**
  String get lateEtaSkip;

  /// No description provided for @lateEtaShort.
  ///
  /// In el, this message translates to:
  /// **'περίπου στις {time}'**
  String lateEtaShort(String time);

  /// No description provided for @absenceTitle.
  ///
  /// In el, this message translates to:
  /// **'Γιατί δεν μπορείς;'**
  String get absenceTitle;

  /// No description provided for @reasonInjury.
  ///
  /// In el, this message translates to:
  /// **'Τραυματισμός'**
  String get reasonInjury;

  /// No description provided for @reasonWork.
  ///
  /// In el, this message translates to:
  /// **'Δουλειά'**
  String get reasonWork;

  /// No description provided for @reasonSchool.
  ///
  /// In el, this message translates to:
  /// **'Σχολή'**
  String get reasonSchool;

  /// No description provided for @reasonPersonal.
  ///
  /// In el, this message translates to:
  /// **'Προσωπικό'**
  String get reasonPersonal;

  /// No description provided for @reasonOther.
  ///
  /// In el, this message translates to:
  /// **'Άλλο'**
  String get reasonOther;

  /// No description provided for @absenceComment.
  ///
  /// In el, this message translates to:
  /// **'Σχόλιο (προαιρετικά)'**
  String get absenceComment;

  /// No description provided for @absenceVisibleTo.
  ///
  /// In el, this message translates to:
  /// **'Τον λόγο τον βλέπουν μόνο ο προπονητής και ο διαχειριστής.'**
  String get absenceVisibleTo;

  /// No description provided for @rsvpLocked.
  ///
  /// In el, this message translates to:
  /// **'Οι απαντήσεις έκλεισαν {hours} ώρες πριν την έναρξη. Επικοινώνησε με τον προπονητή.'**
  String rsvpLocked(int hours);

  /// No description provided for @answerYes.
  ///
  /// In el, this message translates to:
  /// **'Έρχομαι'**
  String get answerYes;

  /// No description provided for @answerLate.
  ///
  /// In el, this message translates to:
  /// **'Αργώ'**
  String get answerLate;

  /// No description provided for @answerNo.
  ///
  /// In el, this message translates to:
  /// **'Δεν έρχομαι'**
  String get answerNo;

  /// No description provided for @answerNone.
  ///
  /// In el, this message translates to:
  /// **'Δεν απάντησα'**
  String get answerNone;

  /// No description provided for @myAnswer.
  ///
  /// In el, this message translates to:
  /// **'Η απάντησή μου'**
  String get myAnswer;

  /// No description provided for @whatToBring.
  ///
  /// In el, this message translates to:
  /// **'Τι να φέρω'**
  String get whatToBring;

  /// No description provided for @fieldBringNotes.
  ///
  /// In el, this message translates to:
  /// **'Τι να φέρουν οι παίκτες'**
  String get fieldBringNotes;

  /// No description provided for @planComing.
  ///
  /// In el, this message translates to:
  /// **'Το πλάνο θα ανακοινωθεί από τον προπονητή'**
  String get planComing;

  /// No description provided for @countdownHours.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =1{σε 1 ώρα} other{σε {count} ώρες}}'**
  String countdownHours(int count);

  /// No description provided for @addToCalendar.
  ///
  /// In el, this message translates to:
  /// **'Στο ημερολόγιο'**
  String get addToCalendar;

  /// No description provided for @exportAllIcs.
  ///
  /// In el, this message translates to:
  /// **'Όλο το πρόγραμμα στο ημερολόγιο'**
  String get exportAllIcs;

  /// No description provided for @icsCopied.
  ///
  /// In el, this message translates to:
  /// **'Το ημερολόγιο αντιγράφηκε. Επικόλλησέ το σε αρχείο .ics.'**
  String get icsCopied;

  /// No description provided for @icsDownloaded.
  ///
  /// In el, this message translates to:
  /// **'Κατέβηκε το αρχείο ημερολογίου'**
  String get icsDownloaded;

  /// No description provided for @usedInSessions.
  ///
  /// In el, this message translates to:
  /// **'Σε ποιες προπονήσεις'**
  String get usedInSessions;

  /// No description provided for @notInUpcoming.
  ///
  /// In el, this message translates to:
  /// **'Δεν είναι στο πλάνο επόμενης προπόνησης'**
  String get notInUpcoming;

  /// No description provided for @teamComparison.
  ///
  /// In el, this message translates to:
  /// **'Ομάδα: {value}'**
  String teamComparison(String value);

  /// No description provided for @bestStreak.
  ///
  /// In el, this message translates to:
  /// **'Καλύτερο σερί'**
  String get bestStreak;

  /// No description provided for @mySeason.
  ///
  /// In el, this message translates to:
  /// **'Η σεζόν μου'**
  String get mySeason;

  /// No description provided for @legendPresent.
  ///
  /// In el, this message translates to:
  /// **'Παρών'**
  String get legendPresent;

  /// No description provided for @legendAbsent.
  ///
  /// In el, this message translates to:
  /// **'Απών'**
  String get legendAbsent;

  /// No description provided for @legendExcused.
  ///
  /// In el, this message translates to:
  /// **'Δικαιολογημένη'**
  String get legendExcused;

  /// No description provided for @legendCancelled.
  ///
  /// In el, this message translates to:
  /// **'Ακυρώθηκε'**
  String get legendCancelled;

  /// No description provided for @legendUpcoming.
  ///
  /// In el, this message translates to:
  /// **'Επόμενη'**
  String get legendUpcoming;

  /// No description provided for @myGoalsAssists.
  ///
  /// In el, this message translates to:
  /// **'Γκολ / ασίστ'**
  String get myGoalsAssists;

  /// No description provided for @badgesTitle.
  ///
  /// In el, this message translates to:
  /// **'Διακρίσεις'**
  String get badgesTitle;

  /// No description provided for @badgeStreak10.
  ///
  /// In el, this message translates to:
  /// **'10 στη σειρά'**
  String get badgeStreak10;

  /// No description provided for @badgeFullMonth.
  ///
  /// In el, this message translates to:
  /// **'100% τον μήνα'**
  String get badgeFullMonth;

  /// No description provided for @badgeAlwaysAnswers.
  ///
  /// In el, this message translates to:
  /// **'Πάντα ενημερώνει'**
  String get badgeAlwaysAnswers;

  /// No description provided for @badgeIronMan.
  ///
  /// In el, this message translates to:
  /// **'30 παρουσίες'**
  String get badgeIronMan;

  /// No description provided for @noBadgesYet.
  ///
  /// In el, this message translates to:
  /// **'Οι διακρίσεις έρχονται με τις παρουσίες σου'**
  String get noBadgesYet;

  /// No description provided for @rsvpLockSetting.
  ///
  /// In el, this message translates to:
  /// **'Κλείσιμο απαντήσεων'**
  String get rsvpLockSetting;

  /// No description provided for @rsvpLockHint.
  ///
  /// In el, this message translates to:
  /// **'Πόσες ώρες πριν την προπόνηση κλείνουν οι απαντήσεις των παικτών.'**
  String get rsvpLockHint;

  /// No description provided for @hoursValue.
  ///
  /// In el, this message translates to:
  /// **'{count} ώρες'**
  String hoursValue(int count);

  /// No description provided for @lockNeeds0007.
  ///
  /// In el, this message translates to:
  /// **'Χρειάζεται το SQL 0007 στο Supabase.'**
  String get lockNeeds0007;

  /// No description provided for @watchVideo.
  ///
  /// In el, this message translates to:
  /// **'Δες το βίντεο'**
  String get watchVideo;

  /// No description provided for @playerProfileTitle.
  ///
  /// In el, this message translates to:
  /// **'Προφίλ παίκτη'**
  String get playerProfileTitle;

  /// No description provided for @myPlayerCard.
  ///
  /// In el, this message translates to:
  /// **'Η κάρτα μου'**
  String get myPlayerCard;

  /// No description provided for @heightLabel.
  ///
  /// In el, this message translates to:
  /// **'Ύψος'**
  String get heightLabel;

  /// No description provided for @weightLabel.
  ///
  /// In el, this message translates to:
  /// **'Βάρος'**
  String get weightLabel;

  /// No description provided for @heightUnit.
  ///
  /// In el, this message translates to:
  /// **'εκ.'**
  String get heightUnit;

  /// No description provided for @weightUnit.
  ///
  /// In el, this message translates to:
  /// **'κιλά'**
  String get weightUnit;

  /// No description provided for @preferredFootLabel.
  ///
  /// In el, this message translates to:
  /// **'Καλό πόδι'**
  String get preferredFootLabel;

  /// No description provided for @footRight.
  ///
  /// In el, this message translates to:
  /// **'Δεξί'**
  String get footRight;

  /// No description provided for @footLeft.
  ///
  /// In el, this message translates to:
  /// **'Αριστερό'**
  String get footLeft;

  /// No description provided for @footBoth.
  ///
  /// In el, this message translates to:
  /// **'Και τα δύο'**
  String get footBoth;

  /// No description provided for @memberSinceLabel.
  ///
  /// In el, this message translates to:
  /// **'Στην ομάδα από'**
  String get memberSinceLabel;

  /// No description provided for @yearsAtClub.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =0{λιγότερο από 1 χρόνο} =1{1 χρόνος} other{{count} χρόνια}}'**
  String yearsAtClub(int count);

  /// No description provided for @positionsTitle.
  ///
  /// In el, this message translates to:
  /// **'Θέσεις'**
  String get positionsTitle;

  /// No description provided for @favouritePositions.
  ///
  /// In el, this message translates to:
  /// **'Αγαπημένες θέσεις'**
  String get favouritePositions;

  /// No description provided for @alternativePositions.
  ///
  /// In el, this message translates to:
  /// **'Εναλλακτικές θέσεις'**
  String get alternativePositions;

  /// No description provided for @noPositionsSet.
  ///
  /// In el, this message translates to:
  /// **'Καμία'**
  String get noPositionsSet;

  /// No description provided for @playerStatsTitle.
  ///
  /// In el, this message translates to:
  /// **'Στατιστικά'**
  String get playerStatsTitle;

  /// No description provided for @seasonLabel.
  ///
  /// In el, this message translates to:
  /// **'Σεζόν {season}'**
  String seasonLabel(String season);

  /// No description provided for @allTimeLabel.
  ///
  /// In el, this message translates to:
  /// **'Σύνολο'**
  String get allTimeLabel;

  /// No description provided for @statAssists.
  ///
  /// In el, this message translates to:
  /// **'Ασίστ'**
  String get statAssists;

  /// No description provided for @goalsPerMatch.
  ///
  /// In el, this message translates to:
  /// **'Γκολ ανά αγώνα'**
  String get goalsPerMatch;

  /// No description provided for @goalContributions.
  ///
  /// In el, this message translates to:
  /// **'Συμμετοχές σε γκολ'**
  String get goalContributions;

  /// No description provided for @yellowCards.
  ///
  /// In el, this message translates to:
  /// **'Κίτρινες κάρτες'**
  String get yellowCards;

  /// No description provided for @redCards.
  ///
  /// In el, this message translates to:
  /// **'Κόκκινες κάρτες'**
  String get redCards;

  /// No description provided for @editPlayerProfile.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία προφίλ'**
  String get editPlayerProfile;

  /// No description provided for @addPhoto.
  ///
  /// In el, this message translates to:
  /// **'Προσθήκη φωτογραφίας'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγή φωτογραφίας'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In el, this message translates to:
  /// **'Αφαίρεση φωτογραφίας'**
  String get removePhoto;

  /// No description provided for @photoUpdated.
  ///
  /// In el, this message translates to:
  /// **'Η φωτογραφία ενημερώθηκε'**
  String get photoUpdated;

  /// No description provided for @heightInvalid.
  ///
  /// In el, this message translates to:
  /// **'Γράψε ύψος από {min} έως {max} εκ.'**
  String heightInvalid(int min, int max);

  /// No description provided for @weightInvalid.
  ///
  /// In el, this message translates to:
  /// **'Γράψε βάρος από {min} έως {max} κιλά'**
  String weightInvalid(int min, int max);

  /// No description provided for @footNotSet.
  ///
  /// In el, this message translates to:
  /// **'Δεν ορίστηκε'**
  String get footNotSet;

  /// No description provided for @pickJoinDate.
  ///
  /// In el, this message translates to:
  /// **'Επιλογή ημερομηνίας'**
  String get pickJoinDate;

  /// No description provided for @positionsEditHint.
  ///
  /// In el, this message translates to:
  /// **'Πάτα μια θέση στο γήπεδο: μία φορά για αγαπημένη, δεύτερη για εναλλακτική, τρίτη για να φύγει.'**
  String get positionsEditHint;

  /// No description provided for @clubFieldsCoachOnly.
  ///
  /// In el, this message translates to:
  /// **'Τις θέσεις και την ημερομηνία ένταξης τις ορίζει ο προπονητής.'**
  String get clubFieldsCoachOnly;

  /// No description provided for @positionStateFavourite.
  ///
  /// In el, this message translates to:
  /// **'αγαπημένη'**
  String get positionStateFavourite;

  /// No description provided for @positionStateAlternative.
  ///
  /// In el, this message translates to:
  /// **'εναλλακτική'**
  String get positionStateAlternative;

  /// No description provided for @positionStateNone.
  ///
  /// In el, this message translates to:
  /// **'δεν έχει επιλεγεί'**
  String get positionStateNone;

  /// No description provided for @posAbbrGoalkeeper.
  ///
  /// In el, this message translates to:
  /// **'ΤΦ'**
  String get posAbbrGoalkeeper;

  /// No description provided for @posAbbrCentreBack.
  ///
  /// In el, this message translates to:
  /// **'ΚΑ'**
  String get posAbbrCentreBack;

  /// No description provided for @posAbbrFullBack.
  ///
  /// In el, this message translates to:
  /// **'ΠΑ'**
  String get posAbbrFullBack;

  /// No description provided for @posAbbrDefensiveMidfielder.
  ///
  /// In el, this message translates to:
  /// **'ΑΜ'**
  String get posAbbrDefensiveMidfielder;

  /// No description provided for @posAbbrCentralMidfielder.
  ///
  /// In el, this message translates to:
  /// **'ΚΜ'**
  String get posAbbrCentralMidfielder;

  /// No description provided for @posAbbrAttackingMidfielder.
  ///
  /// In el, this message translates to:
  /// **'ΕΜ'**
  String get posAbbrAttackingMidfielder;

  /// No description provided for @posAbbrWinger.
  ///
  /// In el, this message translates to:
  /// **'ΕΞ'**
  String get posAbbrWinger;

  /// No description provided for @posAbbrStriker.
  ///
  /// In el, this message translates to:
  /// **'ΣΦ'**
  String get posAbbrStriker;

  /// No description provided for @playerNotFound.
  ///
  /// In el, this message translates to:
  /// **'Ο παίκτης δεν βρέθηκε'**
  String get playerNotFound;

  /// No description provided for @lineup.
  ///
  /// In el, this message translates to:
  /// **'Ενδεκάδα'**
  String get lineup;

  /// No description provided for @lineupEditTitle.
  ///
  /// In el, this message translates to:
  /// **'Ενδεκάδα αγώνα'**
  String get lineupEditTitle;

  /// No description provided for @lineupViewTitle.
  ///
  /// In el, this message translates to:
  /// **'Αποστολή αγώνα'**
  String get lineupViewTitle;

  /// No description provided for @lineupStarting.
  ///
  /// In el, this message translates to:
  /// **'Αρχική ενδεκάδα'**
  String get lineupStarting;

  /// No description provided for @lineupSubstitutes.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγές'**
  String get lineupSubstitutes;

  /// No description provided for @lineupNotInSquad.
  ///
  /// In el, this message translates to:
  /// **'Εκτός αποστολής'**
  String get lineupNotInSquad;

  /// No description provided for @lineupFormation.
  ///
  /// In el, this message translates to:
  /// **'Σύστημα'**
  String get lineupFormation;

  /// No description provided for @lineupResetPositions.
  ///
  /// In el, this message translates to:
  /// **'Θέσεις συστήματος'**
  String get lineupResetPositions;

  /// No description provided for @lineupResetPositionsHint.
  ///
  /// In el, this message translates to:
  /// **'Οι κάρτες ξαναμπαίνουν στις θέσεις του συστήματος'**
  String get lineupResetPositionsHint;

  /// No description provided for @lineupPublish.
  ///
  /// In el, this message translates to:
  /// **'Δημοσίευση στους παίκτες'**
  String get lineupPublish;

  /// No description provided for @lineupUpdatePublished.
  ///
  /// In el, this message translates to:
  /// **'Ενημέρωση δημοσίευσης'**
  String get lineupUpdatePublished;

  /// No description provided for @lineupSaveDraft.
  ///
  /// In el, this message translates to:
  /// **'Αποθήκευση πρόχειρου'**
  String get lineupSaveDraft;

  /// No description provided for @lineupStatusDraft.
  ///
  /// In el, this message translates to:
  /// **'Πρόχειρο · δεν το βλέπουν οι παίκτες'**
  String get lineupStatusDraft;

  /// No description provided for @lineupStatusUnsavedDraft.
  ///
  /// In el, this message translates to:
  /// **'Πρόχειρο · μη αποθηκευμένες αλλαγές'**
  String get lineupStatusUnsavedDraft;

  /// No description provided for @lineupStatusPublished.
  ///
  /// In el, this message translates to:
  /// **'Δημοσιευμένη · τη βλέπουν οι παίκτες'**
  String get lineupStatusPublished;

  /// No description provided for @lineupStatusUnpublishedChanges.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγές που δεν δημοσιεύτηκαν'**
  String get lineupStatusUnpublishedChanges;

  /// No description provided for @lineupOnPitch.
  ///
  /// In el, this message translates to:
  /// **'{count}/11'**
  String lineupOnPitch(int count);

  /// No description provided for @lineupDragHint.
  ///
  /// In el, this message translates to:
  /// **'Σύρε μια κάρτα για να τη μετακινήσεις ή άφησέ τη πάνω σε άλλον παίκτη για να αλλάξουν θέση. Γίνεται και με δύο πατήματα: πάτα μια κάρτα και μετά την άλλη.'**
  String get lineupDragHint;

  /// No description provided for @lineupAddHint.
  ///
  /// In el, this message translates to:
  /// **'Σύρε έναν παίκτη στις αλλαγές ή σε μια κενή θέση, ή πάτα τον για να μπει στις αλλαγές.'**
  String get lineupAddHint;

  /// No description provided for @lineupBenchEmpty.
  ///
  /// In el, this message translates to:
  /// **'Σύρε παίκτες εδώ'**
  String get lineupBenchEmpty;

  /// No description provided for @lineupNobodyOut.
  ///
  /// In el, this message translates to:
  /// **'Όλοι οι παίκτες είναι στην αποστολή'**
  String get lineupNobodyOut;

  /// No description provided for @lineupFitFavourite.
  ///
  /// In el, this message translates to:
  /// **'Αγαπημένη θέση'**
  String get lineupFitFavourite;

  /// No description provided for @lineupFitAlternative.
  ///
  /// In el, this message translates to:
  /// **'Εναλλακτική θέση'**
  String get lineupFitAlternative;

  /// No description provided for @lineupFitOther.
  ///
  /// In el, this message translates to:
  /// **'Άλλη θέση'**
  String get lineupFitOther;

  /// No description provided for @lineupPitchFull.
  ///
  /// In el, this message translates to:
  /// **'Η ενδεκάδα είναι γεμάτη. Άφησε την κάρτα πάνω σε έναν παίκτη για να αλλάξουν.'**
  String get lineupPitchFull;

  /// No description provided for @lineupPublished.
  ///
  /// In el, this message translates to:
  /// **'Η ενδεκάδα δημοσιεύτηκε'**
  String get lineupPublished;

  /// No description provided for @lineupShortTitle.
  ///
  /// In el, this message translates to:
  /// **'Λιγότεροι από 11'**
  String get lineupShortTitle;

  /// No description provided for @lineupShortBody.
  ///
  /// In el, this message translates to:
  /// **'Η αρχική ενδεκάδα έχει {count} παίκτες. Να δημοσιευτεί έτσι;'**
  String lineupShortBody(int count);

  /// No description provided for @lineupDiscardTitle.
  ///
  /// In el, this message translates to:
  /// **'Να χαθούν οι αλλαγές;'**
  String get lineupDiscardTitle;

  /// No description provided for @lineupDiscardBody.
  ///
  /// In el, this message translates to:
  /// **'Η ενδεκάδα έχει αλλαγές που δεν αποθηκεύτηκαν.'**
  String get lineupDiscardBody;

  /// No description provided for @lineupDiscard.
  ///
  /// In el, this message translates to:
  /// **'Έξοδος χωρίς αποθήκευση'**
  String get lineupDiscard;

  /// No description provided for @lineupYouStart.
  ///
  /// In el, this message translates to:
  /// **'Είσαι στην αρχική ενδεκάδα'**
  String get lineupYouStart;

  /// No description provided for @lineupYouSub.
  ///
  /// In el, this message translates to:
  /// **'Είσαι στις αλλαγές'**
  String get lineupYouSub;

  /// No description provided for @lineupYouOut.
  ///
  /// In el, this message translates to:
  /// **'Δεν είσαι στην αποστολή αυτή τη φορά'**
  String get lineupYouOut;

  /// No description provided for @lineupYourPosition.
  ///
  /// In el, this message translates to:
  /// **'Θέση: {position}'**
  String lineupYourPosition(String position);

  /// No description provided for @lineupNoPitch.
  ///
  /// In el, this message translates to:
  /// **'Ο προπονητής ανακοίνωσε την αποστολή χωρίς αρχική ενδεκάδα.'**
  String get lineupNoPitch;

  /// No description provided for @lineupSquadTitle.
  ///
  /// In el, this message translates to:
  /// **'Αποστολή'**
  String get lineupSquadTitle;

  /// No description provided for @lineupSee.
  ///
  /// In el, this message translates to:
  /// **'Δες την αποστολή'**
  String get lineupSee;

  /// No description provided for @lineupCaptainAbbr.
  ///
  /// In el, this message translates to:
  /// **'Κ'**
  String get lineupCaptainAbbr;

  /// No description provided for @cupPhaseA.
  ///
  /// In el, this message translates to:
  /// **'Α΄ φάση'**
  String get cupPhaseA;

  /// No description provided for @cupPhaseB.
  ///
  /// In el, this message translates to:
  /// **'Β΄ φάση'**
  String get cupPhaseB;

  /// No description provided for @cupFinalFour.
  ///
  /// In el, this message translates to:
  /// **'Final 4'**
  String get cupFinalFour;

  /// No description provided for @cupTable.
  ///
  /// In el, this message translates to:
  /// **'Βαθμολογία Κυπέλλου'**
  String get cupTable;

  /// No description provided for @cupTableHint.
  ///
  /// In el, this message translates to:
  /// **'Α΄ και Β΄ φάση μαζί, ένας γύρος. Οι 3 πρώτοι πάνε στο Final 4.'**
  String get cupTableHint;

  /// No description provided for @cupOurMatches.
  ///
  /// In el, this message translates to:
  /// **'Οι αγώνες μας'**
  String get cupOurMatches;

  /// No description provided for @cupOtherResults.
  ///
  /// In el, this message translates to:
  /// **'Υπόλοιποι αγώνες'**
  String get cupOtherResults;

  /// No description provided for @cupNoMatchesInPhase.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν αγώνες σε αυτή τη φάση'**
  String get cupNoMatchesInPhase;

  /// No description provided for @finalFourSeeded.
  ///
  /// In el, this message translates to:
  /// **'Ήδη στο Final 4'**
  String get finalFourSeeded;

  /// No description provided for @finalFourPlace.
  ///
  /// In el, this message translates to:
  /// **'{position}ος βαθμολογίας'**
  String finalFourPlace(int position);

  /// No description provided for @finalFourTbd.
  ///
  /// In el, this message translates to:
  /// **'Θα κριθεί'**
  String get finalFourTbd;

  /// No description provided for @finalFourProvisional.
  ///
  /// In el, this message translates to:
  /// **'Με βάση την τρέχουσα βαθμολογία, μέχρι να τελειώσει η Β΄ φάση.'**
  String get finalFourProvisional;

  /// No description provided for @fieldCupPhase.
  ///
  /// In el, this message translates to:
  /// **'Φάση'**
  String get fieldCupPhase;

  /// No description provided for @manageCup.
  ///
  /// In el, this message translates to:
  /// **'Κύπελλο'**
  String get manageCup;

  /// No description provided for @cupResultNew.
  ///
  /// In el, this message translates to:
  /// **'Νέο αποτέλεσμα'**
  String get cupResultNew;

  /// No description provided for @cupResultEdit.
  ///
  /// In el, this message translates to:
  /// **'Αποτέλεσμα'**
  String get cupResultEdit;

  /// No description provided for @fieldHomeTeam.
  ///
  /// In el, this message translates to:
  /// **'Γηπεδούχος'**
  String get fieldHomeTeam;

  /// No description provided for @fieldAwayTeam.
  ///
  /// In el, this message translates to:
  /// **'Φιλοξενούμενος'**
  String get fieldAwayTeam;

  /// No description provided for @fieldHomeScore.
  ///
  /// In el, this message translates to:
  /// **'Γκολ γηπεδούχου'**
  String get fieldHomeScore;

  /// No description provided for @fieldAwayScore.
  ///
  /// In el, this message translates to:
  /// **'Γκολ φιλοξενούμενου'**
  String get fieldAwayScore;

  /// No description provided for @cupResultsHint.
  ///
  /// In el, this message translates to:
  /// **'Εδώ γράφεις τους αγώνες ανάμεσα σε άλλες ομάδες. Τους δικούς μας αγώνες τους γράφεις στους Αγώνες, με φάση Κυπέλλου. Από όλα μαζί βγαίνει αυτόματα η βαθμολογία.'**
  String get cupResultsHint;

  /// No description provided for @finalFourSeedField.
  ///
  /// In el, this message translates to:
  /// **'Ομάδα που είναι ήδη στο Final 4'**
  String get finalFourSeedField;

  /// No description provided for @noneOption.
  ///
  /// In el, this message translates to:
  /// **'Καμία'**
  String get noneOption;

  /// No description provided for @cupSameTeam.
  ///
  /// In el, this message translates to:
  /// **'Διάλεξε δύο διαφορετικές ομάδες'**
  String get cupSameTeam;

  /// No description provided for @cupScoreBoth.
  ///
  /// In el, this message translates to:
  /// **'Γράψε και τα δύο σκορ ή κανένα'**
  String get cupScoreBoth;

  /// No description provided for @noCupResults.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν αποτελέσματα ακόμα'**
  String get noCupResults;

  /// No description provided for @navEquipment.
  ///
  /// In el, this message translates to:
  /// **'Εξοπλισμός'**
  String get navEquipment;

  /// No description provided for @equipmentByPlayer.
  ///
  /// In el, this message translates to:
  /// **'Ανά παίκτη'**
  String get equipmentByPlayer;

  /// No description provided for @equipmentByItem.
  ///
  /// In el, this message translates to:
  /// **'Ανά είδος'**
  String get equipmentByItem;

  /// No description provided for @equipmentItems.
  ///
  /// In el, this message translates to:
  /// **'Είδη εξοπλισμού'**
  String get equipmentItems;

  /// No description provided for @equipmentItemNew.
  ///
  /// In el, this message translates to:
  /// **'Νέο είδος'**
  String get equipmentItemNew;

  /// No description provided for @equipmentItemEdit.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία είδους'**
  String get equipmentItemEdit;

  /// No description provided for @equipmentItemName.
  ///
  /// In el, this message translates to:
  /// **'Όνομα (π.χ. Αντιανεμικό, Τσάντα)'**
  String get equipmentItemName;

  /// No description provided for @equipmentItemDescription.
  ///
  /// In el, this message translates to:
  /// **'Περιγραφή (προαιρετικά)'**
  String get equipmentItemDescription;

  /// No description provided for @equipmentItemArchived.
  ///
  /// In el, this message translates to:
  /// **'Το είδος το έχουν πάρει παίκτες, οπότε κρατήθηκε ως «Δεν δίνεται πια».'**
  String get equipmentItemArchived;

  /// No description provided for @equipmentArchivedBadge.
  ///
  /// In el, this message translates to:
  /// **'Δεν δίνεται πια'**
  String get equipmentArchivedBadge;

  /// No description provided for @equipmentArchivedSection.
  ///
  /// In el, this message translates to:
  /// **'Δεν δίνονται πια'**
  String get equipmentArchivedSection;

  /// No description provided for @equipmentRestore.
  ///
  /// In el, this message translates to:
  /// **'Επαναφορά'**
  String get equipmentRestore;

  /// No description provided for @equipmentNoItems.
  ///
  /// In el, this message translates to:
  /// **'Δεν υπάρχουν είδη ακόμα. Πρόσθεσε το πρώτο, π.χ. «Τσάντα».'**
  String get equipmentNoItems;

  /// No description provided for @equipmentNoItemsCoach.
  ///
  /// In el, this message translates to:
  /// **'Ο διαχειριστής δεν έχει προσθέσει είδη εξοπλισμού ακόμα.'**
  String get equipmentNoItemsCoach;

  /// No description provided for @equipmentMineEmpty.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχει καταχωριστεί εξοπλισμός για σένα ακόμα.'**
  String get equipmentMineEmpty;

  /// No description provided for @equipmentNone.
  ///
  /// In el, this message translates to:
  /// **'Δεν έχει πάρει τίποτα ακόμα'**
  String get equipmentNone;

  /// No description provided for @equipmentGive.
  ///
  /// In el, this message translates to:
  /// **'Παράδοση'**
  String get equipmentGive;

  /// No description provided for @equipmentGiveTitle.
  ///
  /// In el, this message translates to:
  /// **'Παράδοση εξοπλισμού'**
  String get equipmentGiveTitle;

  /// No description provided for @equipmentEditIssue.
  ///
  /// In el, this message translates to:
  /// **'Επεξεργασία παράδοσης'**
  String get equipmentEditIssue;

  /// No description provided for @equipmentFieldItem.
  ///
  /// In el, this message translates to:
  /// **'Είδος'**
  String get equipmentFieldItem;

  /// No description provided for @equipmentFieldPlayers.
  ///
  /// In el, this message translates to:
  /// **'Παίκτες'**
  String get equipmentFieldPlayers;

  /// No description provided for @equipmentFieldSize.
  ///
  /// In el, this message translates to:
  /// **'Νούμερο (π.χ. M, XL, 42)'**
  String get equipmentFieldSize;

  /// No description provided for @equipmentFieldQuantity.
  ///
  /// In el, this message translates to:
  /// **'Ποσότητα'**
  String get equipmentFieldQuantity;

  /// No description provided for @equipmentFieldGivenOn.
  ///
  /// In el, this message translates to:
  /// **'Ημερομηνία παράδοσης'**
  String get equipmentFieldGivenOn;

  /// No description provided for @equipmentFieldNote.
  ///
  /// In el, this message translates to:
  /// **'Σημείωση (προαιρετικά)'**
  String get equipmentFieldNote;

  /// No description provided for @equipmentPickAtLeastOne.
  ///
  /// In el, this message translates to:
  /// **'Διάλεξε τουλάχιστον έναν παίκτη'**
  String get equipmentPickAtLeastOne;

  /// No description provided for @equipmentSelectAll.
  ///
  /// In el, this message translates to:
  /// **'Όλοι'**
  String get equipmentSelectAll;

  /// No description provided for @equipmentSelectNone.
  ///
  /// In el, this message translates to:
  /// **'Κανένας'**
  String get equipmentSelectNone;

  /// No description provided for @equipmentGivenOn.
  ///
  /// In el, this message translates to:
  /// **'Δόθηκε {date}'**
  String equipmentGivenOn(String date);

  /// No description provided for @equipmentReturnedOn.
  ///
  /// In el, this message translates to:
  /// **'Επιστράφηκε {date}'**
  String equipmentReturnedOn(String date);

  /// No description provided for @equipmentMarkReturned.
  ///
  /// In el, this message translates to:
  /// **'Το επέστρεψε'**
  String get equipmentMarkReturned;

  /// No description provided for @equipmentUndoReturn.
  ///
  /// In el, this message translates to:
  /// **'Το έχει ακόμα'**
  String get equipmentUndoReturn;

  /// No description provided for @equipmentHasNow.
  ///
  /// In el, this message translates to:
  /// **'Έχει τώρα'**
  String get equipmentHasNow;

  /// No description provided for @equipmentReturnedSection.
  ///
  /// In el, this message translates to:
  /// **'Επιστράφηκαν'**
  String get equipmentReturnedSection;

  /// No description provided for @equipmentSearch.
  ///
  /// In el, this message translates to:
  /// **'Αναζήτηση παίκτη'**
  String get equipmentSearch;

  /// No description provided for @equipmentCount.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =0{Τίποτα} =1{1 είδος} other{{count} είδη}}'**
  String equipmentCount(int count);

  /// No description provided for @equipmentHolders.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =0{Δεν το έχει κανείς} =1{Το έχει 1 παίκτης} other{Το έχουν {count} παίκτες}}'**
  String equipmentHolders(int count);

  /// No description provided for @equipmentGivenToCount.
  ///
  /// In el, this message translates to:
  /// **'{count, plural, =1{Καταχωρίστηκε για 1 παίκτη} other{Καταχωρίστηκε για {count} παίκτες}}'**
  String equipmentGivenToCount(int count);

  /// No description provided for @matchAttendance.
  ///
  /// In el, this message translates to:
  /// **'Συμμετοχή στον αγώνα'**
  String get matchAttendance;

  /// No description provided for @matchRsvpDeadline.
  ///
  /// In el, this message translates to:
  /// **'Απάντησε έως {when}'**
  String matchRsvpDeadline(String when);

  /// No description provided for @matchRsvpLocked.
  ///
  /// In el, this message translates to:
  /// **'Οι απαντήσεις έκλεισαν {hours} ώρες πριν τη σέντρα. Επικοινώνησε με τον προπονητή.'**
  String matchRsvpLocked(int hours);

  /// No description provided for @matchRsvpPrompt.
  ///
  /// In el, this message translates to:
  /// **'Θα έρθεις; Πάτα για να απαντήσεις'**
  String get matchRsvpPrompt;

  /// No description provided for @matchMyAnswer.
  ///
  /// In el, this message translates to:
  /// **'Η απάντησή σου: {answer}'**
  String matchMyAnswer(String answer);

  /// No description provided for @attendancePrivateNote.
  ///
  /// In el, this message translates to:
  /// **'Μόνο ο προπονητής, η διοίκηση και ο αρχηγός βλέπουν ποιος έρχεται.'**
  String get attendancePrivateNote;

  /// No description provided for @attendanceNames.
  ///
  /// In el, this message translates to:
  /// **'Ονόματα'**
  String get attendanceNames;

  /// No description provided for @leagueCountTitle.
  ///
  /// In el, this message translates to:
  /// **'Μέτρηση από εδώ και πέρα'**
  String get leagueCountTitle;

  /// No description provided for @leagueCountOffHint.
  ///
  /// In el, this message translates to:
  /// **'Τώρα η βαθμολογία γράφεται όλη με το χέρι. Άναψέ το για να βάλεις αρχικούς βαθμούς (π.χ. μετά τον 1ο γύρο) και να προστίθενται μόνα τους τα νέα αποτελέσματα.'**
  String get leagueCountOffHint;

  /// No description provided for @leagueCountOnHint.
  ///
  /// In el, this message translates to:
  /// **'Οι αριθμοί παρακάτω είναι η αρχική βαθμολογία. Οι αγώνες πρωταθλήματος μετά την ημερομηνία προστίθενται μόνοι τους: οι δικοί μας από τους Αγώνες, των άλλων ομάδων από τις αγωνιστικές πιο κάτω.'**
  String get leagueCountOnHint;

  /// No description provided for @leagueCountedUntil.
  ///
  /// In el, this message translates to:
  /// **'Η αρχική βαθμολογία μετράει αγώνες έως'**
  String get leagueCountedUntil;

  /// No description provided for @leagueBaselineHeader.
  ///
  /// In el, this message translates to:
  /// **'Αρχική βαθμολογία'**
  String get leagueBaselineHeader;

  /// No description provided for @leagueResultTooEarly.
  ///
  /// In el, this message translates to:
  /// **'Η ημερομηνία είναι μέσα στην αρχική βαθμολογία: τα ματς θα φαίνονται στα αποτελέσματα, αλλά δεν θα ξαναμετρήσουν στους βαθμούς.'**
  String get leagueResultTooEarly;

  /// No description provided for @leagueTablePreview.
  ///
  /// In el, this message translates to:
  /// **'Η βαθμολογία όπως τη βλέπουν όλοι'**
  String get leagueTablePreview;

  /// No description provided for @fieldPlayed.
  ///
  /// In el, this message translates to:
  /// **'Αγώνες'**
  String get fieldPlayed;

  /// No description provided for @fieldPoints.
  ///
  /// In el, this message translates to:
  /// **'Βαθμοί'**
  String get fieldPoints;

  /// No description provided for @playedTooFew.
  ///
  /// In el, this message translates to:
  /// **'Λιγότεροι από Ν + Ι + Η'**
  String get playedTooFew;

  /// No description provided for @standingBreakdownHint.
  ///
  /// In el, this message translates to:
  /// **'Αν δεν ξέρεις νίκες, ισοπαλίες, ήττες και γκολ, άφησέ τα 0 και γράψε μόνο αγώνες και βαθμούς.'**
  String get standingBreakdownHint;

  /// No description provided for @leagueRoundsHeader.
  ///
  /// In el, this message translates to:
  /// **'Αγωνιστικές'**
  String get leagueRoundsHeader;

  /// No description provided for @leagueRoundNew.
  ///
  /// In el, this message translates to:
  /// **'Νέα αγωνιστική'**
  String get leagueRoundNew;

  /// No description provided for @leagueRoundEdit.
  ///
  /// In el, this message translates to:
  /// **'Αλλαγή'**
  String get leagueRoundEdit;

  /// No description provided for @leagueRoundsHint.
  ///
  /// In el, this message translates to:
  /// **'Φτιάξε την αγωνιστική με τα ματς των άλλων ομάδων, και χωρίς σκορ αν δεν έχουν παιχτεί ακόμα. Όταν παιχτούν, πάτα πάνω σε κάθε ματς, γράψε το σκορ και πάτα Αποθήκευση: οι βαθμοί μπαίνουν μόνοι τους. Με το «Αλλαγή» αλλάζεις όλη την αγωνιστική.'**
  String get leagueRoundsHint;

  /// No description provided for @leagueRoundAddMatch.
  ///
  /// In el, this message translates to:
  /// **'Προσθήκη ματς'**
  String get leagueRoundAddMatch;

  /// No description provided for @leagueRoundTeamTwice.
  ///
  /// In el, this message translates to:
  /// **'Η ομάδα παίζει ήδη σε άλλο ματς'**
  String get leagueRoundTeamTwice;

  /// No description provided for @leagueRoundEmpty.
  ///
  /// In el, this message translates to:
  /// **'Βάλε τουλάχιστον ένα ματς'**
  String get leagueRoundEmpty;

  /// No description provided for @leagueRoundMatch.
  ///
  /// In el, this message translates to:
  /// **'Ματς {n}'**
  String leagueRoundMatch(int n);

  /// No description provided for @roundLabelDefault.
  ///
  /// In el, this message translates to:
  /// **'{n}η αγωνιστική'**
  String roundLabelDefault(int n);

  /// No description provided for @roundResults.
  ///
  /// In el, this message translates to:
  /// **'Αποτελέσματα αγωνιστικής'**
  String get roundResults;

  /// No description provided for @roundMatchHeader.
  ///
  /// In el, this message translates to:
  /// **'ΑΓΩΝΑΣ'**
  String get roundMatchHeader;

  /// No description provided for @roundScoreHeader.
  ///
  /// In el, this message translates to:
  /// **'ΣΚΟΡ'**
  String get roundScoreHeader;

  /// No description provided for @scoreEditTitle.
  ///
  /// In el, this message translates to:
  /// **'Σκορ αγώνα'**
  String get scoreEditTitle;

  /// No description provided for @scoreEditHint.
  ///
  /// In el, this message translates to:
  /// **'Άφησε και τα δύο κενά αν ο αγώνας δεν έχει παιχτεί. Με την αποθήκευση ενημερώνεται η βαθμολογία.'**
  String get scoreEditHint;

  /// No description provided for @scoreEditTapHint.
  ///
  /// In el, this message translates to:
  /// **'Πάτα σε ένα ματς για να γράψεις ή να αλλάξεις το σκορ.'**
  String get scoreEditTapHint;

  /// No description provided for @teamViewList.
  ///
  /// In el, this message translates to:
  /// **'Προβολή λίστας'**
  String get teamViewList;

  /// No description provided for @teamViewCards.
  ///
  /// In el, this message translates to:
  /// **'Προβολή καρτών'**
  String get teamViewCards;

  /// Height on the player card, e.g. 1,72 μ
  ///
  /// In el, this message translates to:
  /// **'{meters} μ'**
  String cardHeightMeters(String meters);

  /// No description provided for @cardWeightKg.
  ///
  /// In el, this message translates to:
  /// **'{kg} κ.'**
  String cardWeightKg(int kg);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['el', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
