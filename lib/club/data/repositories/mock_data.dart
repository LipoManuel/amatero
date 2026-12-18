import '../models/models.dart';

/// Placeholder data in Greek. Dates are relative to [now], so the "next"
/// match and training are always in the future.
class MockData {
  MockData(DateTime now) : today = DateTime(now.year, now.month, now.day) {
    _buildMembers();
    _buildRest(now);
  }

  /// Only the signed-in member and nothing else, like a fresh database
  /// after cleanup_template_data.sql (no matches, trainings, rules…).
  MockData.empty(DateTime now)
    : today = DateTime(now.year, now.month, now.day) {
    _buildMembers();
    members.retainWhere((m) => m.id == currentUserId);
    teams.add(const Team(id: 'team0', name: ourTeam, isUs: true));
  }

  void _buildRest(DateTime now) {
    _buildAll(now);
    _linkIds();
  }

  void _buildAll(DateTime now) {
    _buildSessions(now);
    _buildMatches();
    _buildStandings();
    _buildSquadCalls();
    _buildCards();
    _buildRules();
    _buildAnnouncements(now);
    _buildEquipment();
  }

  static const ourTeam = 'Αστέρας Ιτέας';
  static const homeVenue = 'Δημοτικό Γήπεδο Ιτέας';
  static const currentUserId = 'p10';

  final DateTime today;
  final members = <Member>[];
  final sessions = <TrainingSession>[];
  final attendance = <Attendance>[];
  final matches = <FootballMatch>[];
  final standings = <StandingRow>[];

  /// season → last day the stored league table counts (migration 0014).
  /// None by default: the table is typed in by hand.
  final leagueBaselines = <String, DateTime>{};

  /// League matches between two other teams.
  final leagueResults = <LeagueResult>[];

  /// Cup matches between two other teams.
  final cupResults = <CupResult>[];

  /// season → teams.id of the team already in the cup's Final 4.
  final finalFourSeeds = <String, String>{};
  final squadCalls = <SquadCall>[];
  final cards = <CardRecord>[];
  final ruleSections = <RuleSection>[];
  RulesVersion? rulesVersion;
  final announcements = <Announcement>[];
  final teams = <Team>[];
  final matchEvents = <MatchEvent>[];

  /// Kit the club hands out, and who received what (migration 0011).
  final equipmentItems = <EquipmentItem>[];
  final equipmentIssues = <EquipmentIssue>[];

  DateTime _day(int offset) =>
      DateTime(today.year, today.month, today.day + offset);

  DateTime _at(DateTime day, int hour, [int minute = 0]) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  void _buildMembers() {
    members.addAll(const [
      Member(
        id: 's1',
        fullName: 'Γιώργος Παπαδόπουλος',
        title: 'Πρόεδρος',
        permissionLevel: PermissionLevel.admin,
        phone: '6900000001',
      ),
      Member(
        id: 's2',
        fullName: 'Δημήτρης Αλεξίου',
        title: 'Προπονητής',
        permissionLevel: PermissionLevel.coach,
        phone: '6900000002',
      ),
      Member(
        id: 's3',
        fullName: 'Κώστας Νικολάου',
        title: 'Βοηθός προπονητή',
        permissionLevel: PermissionLevel.coach,
        phone: '6900000003',
      ),
      Member(
        id: 's4',
        fullName: 'Βασίλης Γεωργίου',
        title: 'Έφορος',
        permissionLevel: PermissionLevel.staff,
        phone: '6900000004',
      ),
      Member(
        id: 's5',
        fullName: 'Παναγιώτης Μάρκου',
        title: 'Φροντιστής',
        permissionLevel: PermissionLevel.staff,
        phone: '6900000005',
      ),
    ]);

    Member player(
      int number,
      String name,
      Position position, {
      int matches = 8,
      int goals = 0,
      Set<MemberTag> tags = const {},
    }) =>
        Member(
          id: 'p$number',
          fullName: name,
          title: 'Ποδοσφαιριστής',
          permissionLevel: PermissionLevel.player,
          shirtNumber: number,
          position: position,
          phone: '69100000${number.toString().padLeft(2, '0')}',
          tags: tags,
          matchesPlayed: matches,
          goals: goals,
          assists: (number * 3) % 5,
        ).copyWithProfile(
          heightCm: () => 168 + (number * 7) % 23,
          weightKg: () => 64 + (number * 5) % 21,
          preferredFoot: () => _footOf(number),
          joinedOn: () => DateTime(today.year - 1 - number % 8, 8 + number % 3),
          favouritePositions: [position.pitchSpot],
          alternativePositions: _alternativesOf(position.pitchSpot),
        );

    members.addAll([
      player(1, 'Αντώνης Σταύρου', Position.goalkeeper),
      player(12, 'Θανάσης Ρήγας', Position.goalkeeper, matches: 2),
      player(2, 'Χρήστος Μπέλλος', Position.defender, matches: 7),
      player(3, 'Σπύρος Λάμπρου', Position.defender, goals: 1),
      player(4, 'Μιχάλης Κωστόπουλος', Position.centreBack),
      player(5, 'Ηλίας Δήμου', Position.defender, matches: 6, goals: 1),
      player(15, 'Στέλιος Ζαχαρίου', Position.defender, matches: 3),
      player(6, 'Γιάννης Βλάχος', Position.midfielder, goals: 1),
      player(8, 'Λευτέρης Πάνου', Position.midfielder, matches: 7, goals: 2),
      const Member(
        id: currentUserId,
        fullName: 'Νίκος Κ.',
        title: 'Αρχηγός',
        permissionLevel: PermissionLevel.captain,
        shirtNumber: 10,
        position: Position.midfielder,
        phone: '6910000010',
        email: 'nikos@example.com',
        tags: {MemberTag.captain},
        matchesPlayed: 8,
        goals: 4,
        assists: 3,
      ).copyWithProfile(
        heightCm: () => 178,
        weightKg: () => 74,
        preferredFoot: () => PreferredFoot.right,
        joinedOn: () => DateTime(today.year - 6, 9),
        favouritePositions: const [
          Position.centralMidfielder,
          Position.attackingMidfielder,
        ],
        alternativePositions: const [Position.winger],
      ),
      player(14, 'Άρης Τσολάκης', Position.midfielder, matches: 5),
      player(16, 'Μάριος Αθανασίου', Position.midfielder, matches: 4),
      player(
        7,
        'Τάσος Φωτίου',
        Position.forward,
        matches: 5,
        goals: 2,
        tags: {MemberTag.injured},
      ),
      player(9, 'Πέτρος Ανδρέου', Position.striker, goals: 5),
      player(
        11,
        'Φώτης Κυριακού',
        Position.forward,
        matches: 7,
        goals: 1,
        tags: {MemberTag.suspended},
      ),
      player(19, 'Ορέστης Μαυρίδης', Position.winger, matches: 4, goals: 1),
    ]);
  }

  static PreferredFoot _footOf(int number) => number % 7 == 0
      ? PreferredFoot.both
      : number % 4 == 3
      ? PreferredFoot.left
      : PreferredFoot.right;

  static List<Position> _alternativesOf(Position spot) => switch (spot) {
    Position.centreBack => const [Position.fullBack],
    Position.fullBack => const [Position.centreBack, Position.winger],
    Position.defensiveMidfielder => const [
      Position.centralMidfielder,
      Position.centreBack,
    ],
    Position.centralMidfielder => const [
      Position.defensiveMidfielder,
      Position.attackingMidfielder,
    ],
    Position.attackingMidfielder => const [
      Position.centralMidfielder,
      Position.winger,
    ],
    Position.winger => const [Position.attackingMidfielder, Position.striker],
    Position.striker => const [Position.winger],
    _ => const [],
  };

  void _buildSessions(DateTime now) {
    const focuses = [
      'Φυσική κατάσταση',
      'Τακτική – άμυνα ζώνης',
      'Κατοχή μπάλας',
      'Στατικές φάσεις',
      'Τελειώματα',
      'Πίεση ψηλά',
    ];
    const notes = [
      'Φέρτε και τα δύο ζευγάρια παπούτσια, θα δουλέψουμε και στο συνθετικό.',
      'Ερχόμαστε 15 λεπτά νωρίτερα για ζέσταμα.',
      'Μετά την προπόνηση σύντομη ανάλυση του αγώνα.',
      'Ελαφριά προπόνηση, θέλω όλους ξεκούραστους για την Κυριακή.',
    ];
    const trainingDays = {DateTime.monday, DateTime.tuesday, DateTime.thursday};

    final players = members.where((m) => m.isPlayer).toList();
    var index = 0;
    for (var offset = -21; offset <= 14; offset++) {
      final day = _day(offset);
      if (!trainingDays.contains(day.weekday)) continue;
      final session = TrainingSession(
        id: 't$index',
        start: _at(day, 19, 30),
        end: _at(day, 21),
        place: homeVenue,
        focus: focuses[index % focuses.length],
        coachNote: notes[index % notes.length],
      );
      sessions.add(session);

      final isPast = session.end.isBefore(now);
      for (var p = 0; p < players.length; p++) {
        final member = players[p];
        final roll = (index * 7 + p * 3) % 10;
        if (isPast) {
          final injured = member.tags.contains(MemberTag.injured);
          final coming = !injured && roll < 8;
          attendance.add(
            Attendance(
              memberId: member.id,
              sessionId: session.id,
              response: coming ? RsvpResponse.yes : RsvpResponse.no,
              present: member.id == currentUserId
                  ? roll != 3
                  : coming && roll != 0,
            ),
          );
        } else if (member.id != currentUserId) {
          final response = member.tags.contains(MemberTag.injured)
              ? RsvpResponse.no
              : roll < 5
              ? RsvpResponse.yes
              : roll < 7
              ? RsvpResponse.no
              : RsvpResponse.none;
          attendance.add(
            Attendance(
              memberId: member.id,
              sessionId: session.id,
              response: response,
            ),
          );
        }
      }
      index++;
    }
  }

  void _buildMatches() {
    // Sunday after today (a week ahead if today is Sunday).
    final nextSunday = _day(7 - today.weekday % 7);
    const leagueResults = [
      (opponent: '[Ομάδα Β]', us: 2, them: 1),
      (opponent: '[Ομάδα Γ]', us: 1, them: 0),
      (opponent: '[Ομάδα Δ]', us: 4, them: 0),
      (opponent: '[Ομάδα Ε]', us: 2, them: 2),
      (opponent: '[Ομάδα Ζ]', us: 0, them: 1),
      (opponent: '[Ομάδα Η]', us: 3, them: 1),
      (opponent: '[Ομάδα Θ]', us: 1, them: 1),
      (opponent: '[Ομάδα Ι]', us: 2, them: 0),
    ];
    // l0 is the most recent match.
    for (var i = 0; i < leagueResults.length; i++) {
      final r = leagueResults[i];
      final day = DateTime(
        nextSunday.year,
        nextSunday.month,
        nextSunday.day - 7 * (i + 1),
      );
      final isHome = i.isEven;
      matches.add(
        FootballMatch(
          id: 'l$i',
          competition: Competition.league,
          roundLabel: '${8 - i}η αγωνιστική',
          isHome: isHome,
          opponent: r.opponent,
          kickoff: _at(day, 16),
          meetTime: _at(day, 14, 45),
          venue: isHome ? homeVenue : 'Γήπεδο ${r.opponent}',
          ourScore: r.us,
          theirScore: r.them,
        ),
      );
    }
    matches.addAll([
      FootballMatch(
        id: 'l-next',
        competition: Competition.league,
        roundLabel: '9η αγωνιστική',
        isHome: true,
        opponent: '[Ομάδα Α]',
        kickoff: _at(nextSunday, 16),
        meetTime: _at(nextSunday, 14, 45),
        venue: homeVenue,
      ),
      FootballMatch(
        id: 'l-after',
        competition: Competition.league,
        roundLabel: '10η αγωνιστική',
        isHome: false,
        opponent: '[Ομάδα Κ]',
        kickoff: _at(nextSunday.add(const Duration(days: 7)), 15, 30),
        meetTime: _at(nextSunday.add(const Duration(days: 7)), 13, 30),
        venue: 'Γήπεδο [Ομάδα Κ]',
      ),
    ]);

    // Cup matches on Wednesdays.
    final nextWednesday = _day(
      ((DateTime.wednesday - today.weekday) % 7 == 0)
          ? 7
          : (DateTime.wednesday - today.weekday) % 7,
    );
    DateTime wednesday(int weeksFromNext) => DateTime(
      nextWednesday.year,
      nextWednesday.month,
      nextWednesday.day + 7 * weeksFromNext,
    );
    matches.addAll([
      FootballMatch(
        id: 'c1',
        competition: Competition.cup,
        cupPhase: CupPhase.phaseA,
        roundLabel: '4η αγωνιστική',
        isHome: true,
        opponent: '[Ομάδα Μ]',
        kickoff: _at(wednesday(-6), 17),
        meetTime: _at(wednesday(-6), 16),
        venue: homeVenue,
        ourScore: 3,
        theirScore: 0,
      ),
      FootballMatch(
        id: 'c2',
        competition: Competition.cup,
        cupPhase: CupPhase.phaseA,
        roundLabel: '5η αγωνιστική',
        isHome: false,
        opponent: '[Ομάδα Ν]',
        kickoff: _at(wednesday(-3), 17),
        meetTime: _at(wednesday(-3), 15, 30),
        venue: 'Γήπεδο [Ομάδα Ν]',
        ourScore: 2,
        theirScore: 1,
      ),
      FootballMatch(
        id: 'c3',
        competition: Competition.cup,
        cupPhase: CupPhase.phaseB,
        roundLabel: '1η αγωνιστική',
        isHome: true,
        opponent: '[Ομάδα Ξ]',
        kickoff: _at(wednesday(1), 17),
        meetTime: _at(wednesday(1), 16),
        venue: homeVenue,
      ),
    ]);
  }

  void _buildStandings() {
    final ours = matches.where(
      (m) => m.competition == Competition.league && m.isPlayed,
    );
    final won = ours.where((m) => m.result == MatchResult.win).length;
    final drawn = ours.where((m) => m.result == MatchResult.draw).length;
    final lost = ours.where((m) => m.result == MatchResult.loss).length;
    final goalsFor = ours.fold<int>(0, (sum, m) => sum + m.ourScore!);
    final goalsAgainst = ours.fold<int>(0, (sum, m) => sum + m.theirScore!);

    StandingRow row(String team, int w, int d, int l, int gf, int ga) =>
        StandingRow(
          position: 0,
          team: team,
          played: w + d + l,
          won: w,
          drawn: d,
          lost: l,
          goalsFor: gf,
          goalsAgainst: ga,
          points: w * 3 + d,
        );

    final rows =
        [
          row('[Ομάδα Α]', 6, 1, 1, 17, 7),
          row('[Ομάδα Β]', 5, 3, 0, 14, 5),
          StandingRow(
            position: 0,
            team: ourTeam,
            played: won + drawn + lost,
            won: won,
            drawn: drawn,
            lost: lost,
            goalsFor: goalsFor,
            goalsAgainst: goalsAgainst,
            points: won * 3 + drawn,
            isUs: true,
          ),
          row('[Ομάδα Γ]', 4, 2, 2, 12, 9),
          row('[Ομάδα Δ]', 4, 1, 3, 11, 10),
          row('[Ομάδα Ε]', 3, 3, 2, 10, 9),
          row('[Ομάδα Ζ]', 3, 1, 4, 9, 12),
          row('[Ομάδα Η]', 2, 3, 3, 8, 11),
          row('[Ομάδα Θ]', 2, 2, 4, 7, 12),
          row('[Ομάδα Ι]', 2, 1, 5, 6, 13),
          row('[Ομάδα Κ]', 1, 2, 5, 5, 14),
          row('[Ομάδα Λ]', 0, 3, 5, 4, 15),
        ]..sort((a, b) {
          final byPoints = b.points.compareTo(a.points);
          if (byPoints != 0) return byPoints;
          return (b.goalsFor - b.goalsAgainst).compareTo(
            a.goalsFor - a.goalsAgainst,
          );
        });

    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      standings.add(
        StandingRow(
          position: i + 1,
          team: r.team,
          played: r.played,
          won: r.won,
          drawn: r.drawn,
          lost: r.lost,
          goalsFor: r.goalsFor,
          goalsAgainst: r.goalsAgainst,
          points: r.points,
          isUs: r.isUs,
        ),
      );
    }
  }

  void _buildSquadCalls() {
    final available = members
        .where(
          (m) =>
              m.isPlayer &&
              !m.tags.contains(MemberTag.injured) &&
              !m.tags.contains(MemberTag.suspended) &&
              m.shirtNumber != 16,
        )
        .map((m) => m.id)
        .toSet();
    final squad = members.where((m) => available.contains(m.id)).toList()
      ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));
    squadCalls.add(
      SquadCall(
        matchId: 'l-next',
        memberIds: available,
        published: true,
        formation: Formation.f4312.label,
        lineup: autoLineup(Formation.f4312, squad),
      ),
    );
  }

  void _buildCards() {
    cards.addAll(const [
      CardRecord(
        id: 'k1',
        memberId: 'p11',
        matchId: 'l0',
        minute: 78,
        type: CardType.red,
        reason: 'Βίαιη συμπεριφορά',
        note: 'Τιμωρία 2 αγωνιστικών από την ΕΠΣ.',
      ),
      CardRecord(
        id: 'k2',
        memberId: 'p4',
        matchId: 'l0',
        minute: 33,
        type: CardType.yellow,
        reason: 'Σκληρό μαρκάρισμα',
      ),
      CardRecord(
        id: 'k3',
        memberId: currentUserId,
        matchId: 'l1',
        minute: 64,
        type: CardType.yellow,
        reason: 'Διαμαρτυρία',
        note: 'Ο αρχηγός μιλάει ήρεμα στον διαιτητή.',
      ),
      CardRecord(
        id: 'k4',
        memberId: 'p6',
        matchId: 'l2',
        minute: 61,
        type: CardType.yellow,
        reason: 'Καθυστέρηση επανέναρξης',
      ),
      CardRecord(
        id: 'k5',
        memberId: currentUserId,
        matchId: 'l3',
        minute: 22,
        type: CardType.yellow,
        reason: 'Σκληρό μαρκάρισμα',
      ),
      CardRecord(
        id: 'k6',
        memberId: 'p2',
        matchId: 'l4',
        minute: 55,
        type: CardType.yellow,
        reason: 'Αντιαθλητική συμπεριφορά',
      ),
      CardRecord(
        id: 'k7',
        memberId: currentUserId,
        matchId: 'l5',
        minute: 89,
        type: CardType.yellow,
        reason: 'Καθυστέρηση επανέναρξης',
      ),
      CardRecord(
        id: 'k8',
        memberId: currentUserId,
        matchId: 'c2',
        minute: 47,
        type: CardType.yellow,
        reason: 'Τράβηγμα φανέλας',
      ),
    ]);
  }

  void _buildRules() {
    rulesVersion = RulesVersion(
      id: 'rules-1.0',
      version: '1.0',
      updatedAt: _day(-10),
    );
    // The club's internal rules (same text as supabase/rules_original.sql).
    const sections = [
      (
        'Σκοπός του κανονισμού',
        'Ο παρών κανονισμός έχει στόχο την οργάνωση και την εύρυθμη λειτουργία της ομάδας, τη δημιουργία κλίματος συνεργασίας και σεβασμού και τη διασφάλιση της αγωνιστικής πειθαρχίας όλων των μελών της.\n\nΟι κανόνες ισχύουν για όλους τους ποδοσφαιριστές, ανεξάρτητα από ηλικία, θέση, αγωνιστικό χρόνο ή εμπειρία.',
      ),
      (
        'Παρουσία στις προπονήσεις',
        '1. Η παρουσία στις προπονήσεις είναι υποχρεωτική.\n2. Κάθε παίκτης πρέπει να βρίσκεται στον χώρο της προπόνησης τουλάχιστον 15 λεπτά πριν από την προγραμματισμένη ώρα έναρξης.\n3. Απουσία επιτρέπεται μόνο για σοβαρό λόγο και πρέπει να ενημερώνεται έγκαιρα ο προπονητής ή ο αρχηγός.\n4. Αδικαιολόγητη απουσία ή επαναλαμβανόμενες καθυστερήσεις μπορεί να επιφέρουν πειθαρχική ποινή.\n5. Ο ποδοσφαιριστής που γνωρίζει ότι δεν θα μπορέσει να παρευρεθεί οφείλει να ενημερώσει πριν από την προπόνηση.',
      ),
      (
        'Προπονήσεις',
        'Κατά τη διάρκεια της προπόνησης όλοι οι ποδοσφαιριστές:\n• ακολουθούν τις οδηγίες του προπονητή και του τεχνικού επιτελείου,\n• συμμετέχουν με σοβαρότητα και αγωνιστική διάθεση,\n• δεν εγκαταλείπουν την προπόνηση χωρίς άδεια,\n• σέβονται τους συμπαίκτες τους,\n• δεν δημιουργούν εντάσεις ή διαπληκτισμούς,\n• φροντίζουν τον αθλητικό εξοπλισμό.\n\nΗ αγωνιστική προσπάθεια και η συμπεριφορά στην προπόνηση αποτελούν βασικά κριτήρια για τη συμμετοχή στους αγώνες.',
      ),
      (
        'Αγώνες',
        'Οι ποδοσφαιριστές οφείλουν:\n1. Να προσέρχονται στην προκαθορισμένη ώρα συγκέντρωσης.\n2. Να έχουν μαζί τους τον απαραίτητο εξοπλισμό (ρούχα αποστολής, επικαλαμίδες κ.λπ.).\n3. Να ακολουθούν τις οδηγίες του προπονητή.\n4. Να σέβονται τους συμπαίκτες, τους αντιπάλους, τους διαιτητές και τους φιλάθλους.\n5. Να αποφεύγουν οποιαδήποτε συμπεριφορά μπορεί να βλάψει την εικόνα της ομάδας (π.χ. να μιλάνε με φιλάθλους, δικούς μας ή αντιπάλους).\n\nΑπαγορεύονται οι διαμαρτυρίες, οι ύβρεις και οι προκλητικές ενέργειες προς διαιτητές, αντιπάλους και παράγοντες ομάδων.',
      ),
      (
        'Αποδυτήρια («Έξω της θύρας ουδέν»)',
        'Τα αποδυτήρια αποτελούν χώρο της ομάδας και όλοι οφείλουν να τα διατηρούν καθαρά και τακτοποιημένα.\n\nΑπαγορεύονται:\n• φθορές σε εγκαταστάσεις ή εξοπλισμό,\n• κλοπές ή χρήση αντικειμένων άλλων ποδοσφαιριστών χωρίς άδεια,\n• προσβλητικές συμπεριφορές,\n• βιντεοσκόπηση ή φωτογράφιση χωρίς την απαραίτητη συναίνεση.',
      ),
      (
        'Σεβασμός και συμπεριφορά',
        'Δεν επιτρέπονται:\n• ύβρεις,\n• χειροδικία,\n• ρατσιστικές ή προσβλητικές εκφράσεις,\n• bullying ή απαξιωτική συμπεριφορά προς συμπαίκτη,\n• δημόσια αμφισβήτηση ή προσβολή του προπονητή και της διοίκησης.\n\nΟι διαφωνίες αντιμετωπίζονται με διάλογο και σεβασμό.',
      ),
      (
        'Συμπεριφορά απέναντι στον προπονητή',
        'Οι αποφάσεις του προπονητή σχετικά με την προπόνηση, την τακτική, την ενδεκάδα, τις αλλαγές και τον χρόνο συμμετοχής γίνονται σεβαστές.\n\nΟ ποδοσφαιριστής μπορεί να εκφράσει την άποψή του, αλλά αυτό γίνεται ιδιωτικά, με κόσμιο τρόπο και χωρίς δημιουργία έντασης μέσα στην ομάδα.',
      ),
      (
        'Αρχηγός και αρχηγική ομάδα',
        'Ο αρχηγός αποτελεί τον σύνδεσμο μεταξύ ποδοσφαιριστών και τεχνικού επιτελείου.\n\nΟφείλει να:\n• αποτελεί παράδειγμα συμπεριφοράς,\n• βοηθά στη διατήρηση της πειθαρχίας,\n• αποτρέπει εντάσεις,\n• εκπροσωπεί την ομάδα με υπευθυνότητα.',
      ),
      (
        'Κινητά τηλέφωνα και μέσα κοινωνικής δικτύωσης',
        'Κατά τη διάρκεια της προπόνησης και των αγωνιστικών υποχρεώσεων τα κινητά τηλέφωνα παραμένουν εκτός χρήσης, εκτός αν υπάρχει σοβαρός λόγος.\n\nΟι παίκτες δεν επιτρέπεται να δημοσιεύουν περιεχόμενο που:\n• προσβάλλει συμπαίκτες, προπονητές, διοίκηση ή αντιπάλους,\n• δημιουργεί εσωτερικές αντιπαραθέσεις,\n• αποκαλύπτει αγωνιστικά ή εσωτερικά θέματα της ομάδας χωρίς άδεια,\n• βλάπτει την εικόνα και τη φήμη της ομάδας.',
      ),
      (
        'Τραυματισμοί και θέματα υγείας',
        'Κάθε παίκτης οφείλει να ενημερώνει άμεσα τον προπονητή για τραυματισμό ή οποιοδήποτε πρόβλημα που επηρεάζει τη δυνατότητά του να προπονηθεί ή να αγωνιστεί.\n\nΔεν επιτρέπεται η απόκρυψη τραυματισμού με σκοπό τη συμμετοχή σε αγώνα.',
      ),
      (
        'Μετακινήσεις και αποστολές',
        'Κατά τις μετακινήσεις της ομάδας όλοι οι παίκτες:\n• τηρούν τις ώρες συγκέντρωσης,\n• ακολουθούν τις οδηγίες του αρχηγού και του τεχνικού επιτελείου,\n• σέβονται το λεωφορείο ή το μεταφορικό μέσο,\n• δεν προκαλούν φθορές,\n• συμπεριφέρονται με τρόπο που αντιπροσωπεύει την ομάδα.',
      ),
      (
        'Αλκοόλ και ουσίες',
        'Απαγορεύεται η χρήση απαγορευμένων ουσιών.\n\nΗ κατανάλωση αλκοόλ πριν από προπόνηση ή αγώνα, καθώς και οποιαδήποτε συμπεριφορά που επηρεάζει την αγωνιστική κατάσταση του ποδοσφαιριστή, θεωρείται σοβαρό πειθαρχικό παράπτωμα.',
      ),
      (
        'Αδικαιολόγητη κόκκινη κάρτα',
        'Σε περίπτωση αποβολής λόγω:\n• έντονης διαμαρτυρίας,\n• εξύβρισης διαιτητή,\n• αντιαθλητικής συμπεριφοράς,\n• χτυπήματος ή απειλής αντιπάλου,\nο ποδοσφαιριστής μπορεί να τιμωρηθεί εσωτερικά με πρόστιμο και αποκλεισμό από προπόνηση ή/και αγώνα, ανάλογα με τη σοβαρότητα.\n\nΗ εσωτερική ποινή είναι ανεξάρτητη από την επίσημη ποινή που τυχόν επιβληθεί από τα αρμόδια όργανα.',
      ),
      (
        'Κίτρινες κάρτες',
        'Κάρτα που προκύπτει από αγωνιστική φάση δεν αποτελεί πειθαρχικό παράπτωμα.\n\nΚάρτα όμως για:\n• διαμαρτυρία,\n• καθυστέρηση,\n• σκόπιμη αντιαθλητική ενέργεια,\n• αδικαιολόγητη αντίδραση\nμπορεί να επιφέρει εσωτερική ποινή.',
      ),
      (
        'Προσβολή προπονητή ή συμπαίκτη',
        'Δεν επιτρέπονται ύβρεις, απειλές, ειρωνείες ή προσβλητικές συμπεριφορές.\n\nΑνάλογα με τη σοβαρότητα: πρόστιμο ή αποκλεισμός από προπόνηση ή αγώνα.',
      ),
      (
        'Διαμαρτυρία για μη συμμετοχή',
        'Ο ποδοσφαιριστής έχει δικαίωμα να συζητήσει με τον προπονητή για τον χρόνο συμμετοχής του.\n\nΔεν επιτρέπεται όμως:\n• έντονη διαμαρτυρία μπροστά στην ομάδα,\n• αποχώρηση από τον πάγκο,\n• πέταγμα φανέλας ή εξοπλισμού,\n• προσβολή του προπονητή,\n• δημιουργία έντασης στα αποδυτήρια.\n\nΗ συμπεριφορά αυτή μπορεί να επιφέρει πρόστιμο και αποκλεισμό από την επόμενη αποστολή.',
      ),
      (
        'Συμπεριφορά στους διαιτητές',
        'Απαγορεύονται οι ύβρεις, οι απειλές και οι επιθετικές κινήσεις προς διαιτητές.\n\nΙδιαίτερα σοβαρό παράπτωμα θεωρείται οποιαδήποτε ενέργεια που μπορεί να προκαλέσει ποινή στην ομάδα.\n\nΗ ομάδα μπορεί να επιβάλει εσωτερική ποινή, χωρίς να επηρεάζονται οι επίσημες ποινές των αρμόδιων οργάνων.',
      ),
      (
        'Πειθαρχικές ποινές',
        'Ανάλογα με τη σοβαρότητα και την επανάληψη του παραπτώματος μπορούν να επιβληθούν:\n1. Προφορική παρατήρηση\n2. Έγγραφη επίπληξη\n3. Αποκλεισμός από προπόνηση\n4. Αποκλεισμός από αποστολή ή αγώνα\n5. Προσωρινή απομάκρυνση από την ομάδα\n6. Παραπομπή στη διοίκηση για περαιτέρω απόφαση\n\nΓια σοβαρά παραπτώματα η διοίκηση και το τεχνικό επιτελείο μπορούν να αποφασίσουν αυστηρότερη ποινή, σύμφωνα με το ισχύον αθλητικό και νομικό πλαίσιο.',
      ),
      (
        'Αδικαιολόγητες απουσίες',
        'Ενδεικτικά:\n• 1η αδικαιολόγητη απουσία: σύσταση\n• 2η αδικαιολόγητη απουσία: προειδοποίηση\n• 3η αδικαιολόγητη απουσία: αποκλεισμός από προπόνηση ή/και αγώνα\n• Επαναλαμβανόμενες απουσίες: παραπομπή στη διοίκηση και επανεξέταση της συμμετοχής του ποδοσφαιριστή στην ομάδα\n\nΟι παραπάνω ποινές μπορούν να προσαρμόζονται ανάλογα με τις πραγματικές συνθήκες κάθε περίπτωσης.',
      ),
      (
        'Πειθαρχία και αγωνιστικός χρόνος',
        'Ο αγωνιστικός χρόνος δεν αποτελεί δικαίωμα αλλά απόφαση του προπονητή.\n\nΗ συμμετοχή στους αγώνες αξιολογείται με βάση:\n• την παρουσία στις προπονήσεις,\n• την αγωνιστική κατάσταση,\n• την προσπάθεια,\n• την τακτική συνέπεια,\n• τη συμπεριφορά,\n• την πειθαρχία,\n• τις ανάγκες της ομάδας.',
      ),
      (
        'Εμπιστευτικότητα',
        'Εσωτερικά θέματα της ομάδας, συζητήσεις αποδυτηρίων, αγωνιστικά πλάνα και αποφάσεις του τεχνικού επιτελείου δεν δημοσιοποιούνται χωρίς προηγούμενη έγκριση.\n\n«Έξω της θύρας ουδέν»',
      ),
      (
        'Τελική διάταξη',
        'Η συμμετοχή στην ομάδα προϋποθέτει την αποδοχή και την τήρηση του παρόντος κανονισμού.\n\nΒασικές αρχές της ομάδας είναι:\n• Σεβασμός\n• Πειθαρχία\n• Συνεργασία\n• Προσπάθεια για το καλύτερο\n• Ομαδικότητα\n\nΟ κανονισμός μπορεί να τροποποιείται από τη διοίκηση και το τεχνικό επιτελείο όταν αυτό κρίνεται απαραίτητο για την εύρυθμη λειτουργία της ομάδας.',
      ),
    ];
    for (var i = 0; i < sections.length; i++) {
      ruleSections.add(
        RuleSection(order: i + 1, title: sections[i].$1, body: sections[i].$2),
      );
    }
  }

  void _buildAnnouncements(DateTime now) {
    announcements.addAll([
      Announcement(
        id: 'a1',
        title: 'Η αποστολή για την Κυριακή ανακοινώθηκε',
        body: 'Δείτε στην καρτέλα Αγώνες αν είστε στην αποστολή.',
        author: 'Δημήτρης Αλεξίου',
        createdAt: now.subtract(const Duration(hours: 3)),
        audience: Audience.players,
      ),
      Announcement(
        id: 'a2',
        title: 'Αλλαγή ώρας στην προπόνηση της Πέμπτης',
        body: 'Η προπόνηση της Πέμπτης ξεκινά στις 19:30 αντί για 19:00.',
        author: 'Δημήτρης Αλεξίου',
        createdAt: now.subtract(const Duration(days: 2)),
        audience: Audience.players,
      ),
      Announcement(
        id: 'a3',
        title: 'Γενική συνέλευση μελών',
        body:
            'Η ετήσια γενική συνέλευση θα γίνει στο εντευκτήριο του συλλόγου.',
        author: 'Γιώργος Παπαδόπουλος',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      Announcement(
        id: 'a4',
        title: 'Νέες εμφανίσεις',
        body:
            'Οι νέες μπλε εμφανίσεις έφτασαν. Μοιράζονται στην επόμενη '
            'προπόνηση.',
        author: 'Γιώργος Παπαδόπουλος',
        createdAt: now.subtract(const Duration(days: 12)),
      ),
    ]);
  }

  /// Gives teams, matches, standings, rules and announcements the ids the
  /// management screens need (the builders above predate them).
  void _linkIds() {
    String teamId(String name) {
      for (final t in teams) {
        if (t.name == name) return t.id;
      }
      final id = 'team${teams.length}';
      teams.add(Team(id: id, name: name, isUs: name == ourTeam));
      return id;
    }

    teamId(ourTeam);
    final season = seasonOf(today);

    final linkedMatches = [
      for (final m in matches)
        FootballMatch(
          id: m.id,
          competition: m.competition,
          roundLabel: m.roundLabel,
          isHome: m.isHome,
          opponent: m.opponent,
          kickoff: m.kickoff,
          venue: m.venue,
          meetTime: m.meetTime,
          ourScore: m.ourScore,
          theirScore: m.theirScore,
          opponentId: teamId(m.opponent),
          season: season,
          squadPublished: squadCalls.any(
            (c) => c.matchId == m.id && c.published,
          ),
          cupPhase: m.cupPhase,
        ),
    ];
    matches
      ..clear()
      ..addAll(linkedMatches);

    final linkedStandings = [
      for (final r in standings)
        StandingRow(
          id: 'st${r.position}',
          teamId: teamId(r.team),
          position: r.position,
          team: r.team,
          played: r.played,
          won: r.won,
          drawn: r.drawn,
          lost: r.lost,
          goalsFor: r.goalsFor,
          goalsAgainst: r.goalsAgainst,
          points: r.points,
          isUs: r.isUs,
        ),
    ];
    standings
      ..clear()
      ..addAll(linkedStandings);
    finalFourSeeds[season] = teamId('[Ομάδα Ρ]');

    CupResult cup(
      int n,
      CupPhase phase,
      int matchday,
      String home,
      String away, [
      int? hs,
      int? as,
    ]) => CupResult(
      id: 'cr$n',
      season: season,
      phase: phase,
      roundLabel: '$matchdayη αγωνιστική',
      homeTeamId: teamId(home),
      homeTeam: home,
      awayTeamId: teamId(away),
      awayTeam: away,
      homeScore: hs,
      awayScore: as,
    );
    const a = CupPhase.phaseA;
    const b = CupPhase.phaseB;
    cupResults.addAll([
      cup(1, a, 4, '[Ομάδα Ξ]', '[Ομάδα Ο]', 2, 0),
      cup(2, a, 4, '[Ομάδα Π]', '[Ομάδα Σ]', 1, 1),
      cup(3, a, 4, '[Ομάδα Τ]', '[Ομάδα Ν]', 0, 2),
      cup(4, a, 5, '[Ομάδα Μ]', '[Ομάδα Ξ]', 1, 3),
      cup(5, a, 5, '[Ομάδα Ο]', '[Ομάδα Π]', 2, 2),
      cup(6, a, 5, '[Ομάδα Σ]', '[Ομάδα Τ]', 0, 1),
      cup(7, b, 6, '[Ομάδα Ν]', '[Ομάδα Ο]'),
      cup(8, b, 6, '[Ομάδα Μ]', '[Ομάδα Σ]'),
      cup(9, b, 6, '[Ομάδα Π]', '[Ομάδα Τ]'),
    ]);

    final linkedSections = [
      for (final r in ruleSections)
        RuleSection(
          id: 'rs${r.order}',
          order: r.order,
          title: r.title,
          body: r.body,
        ),
    ];
    ruleSections
      ..clear()
      ..addAll(linkedSections);
  }

  void _buildEquipment() {
    equipmentItems.addAll(const [
      EquipmentItem(id: 'eq1', name: 'Αντιανεμικό'),
      EquipmentItem(id: 'eq2', name: 'Τσάντα'),
      EquipmentItem(id: 'eq3', name: 'Φόρμα (παντελόνι)'),
      EquipmentItem(id: 'eq4', name: 'Μπλουζάκι προπόνησης'),
      EquipmentItem(id: 'eq5', name: 'Κάλτσες'),
      EquipmentItem(id: 'eq6', name: 'Μπουφάν', description: 'Χειμερινό'),
    ]);
    String name(String id) => equipmentItems.firstWhere((i) => i.id == id).name;
    var n = 0;
    void give(
      String itemId,
      String memberId,
      int daysAgo, {
      int quantity = 1,
      String? size,
      int? returnedDaysAgo,
    }) => equipmentIssues.add(
      EquipmentIssue(
        id: 'ei${++n}',
        itemId: itemId,
        itemName: name(itemId),
        memberId: memberId,
        quantity: quantity,
        size: size,
        givenOn: _day(-daysAgo),
        returnedOn: returnedDaysAgo == null ? null : _day(-returnedDaysAgo),
      ),
    );
    give('eq1', currentUserId, 60, size: 'L');
    give('eq2', currentUserId, 60);
    give('eq4', currentUserId, 30, quantity: 2, size: 'L');
    give('eq2', 'p1', 60);
    give('eq1', 'p9', 45, size: 'M');
    give('eq5', 'p9', 45, quantity: 3);
    give('eq6', 'p8', 20, size: 'XL', returnedDaysAgo: 5);
  }
}
