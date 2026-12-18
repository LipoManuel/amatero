import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repo.dart';
import '../theme.dart';
import 'auth_layout.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  String _type = 'eps_admin';
  String? _union;
  List<Union> _unions = [];
  bool _terms = false, _busy = false, _done = false;
  final _name = TextEditingController();
  final _position = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _org = TextEditingController();
  final _license = TextEditingController();

  final _uName = TextEditingController();
  final _uCity = TextEditingController();
  final _uRegion = TextEditingController();
  final _uAddress = TextEditingController();
  final _uEmail = TextEditingController();
  final _uPhone = TextEditingController();

  final _cName = TextEditingController();
  final _cFounded = TextEditingController();
  final _cCity = TextEditingController();
  final _cGround = TextEditingController();
  final _cColors = TextEditingController();
  final _cEmail = TextEditingController();
  final _cPhone = TextEditingController();

  bool get _club => _type == 'club_admin';
  bool get _independent => _type == 'scout' || _type == 'agent';
  bool get _president => _type == 'eps_admin';
  bool get _needsUnion => _type == 'club_admin' || _type == 'referee';

  @override
  void initState() {
    super.initState();
    Repo.unions().then((u) => setState(() {
          _unions = u;
          _union = u.isEmpty ? null : u.first.id;
        }));
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _email.text.trim().isEmpty) return showMessage(context, 'Συμπλήρωσε όνομα και email.');
    if (_pass.text.length < 8) return showMessage(context, 'Ο κωδικός θέλει τουλάχιστον 8 χαρακτήρες.');
    if (_pass.text != _pass2.text) return showMessage(context, 'Οι κωδικοί δεν ταιριάζουν.');
    if (_needsUnion && _union == null) return showMessage(context, 'Διάλεξε Ένωση.');
    if (_club && _cName.text.trim().isEmpty) return showMessage(context, 'Γράψε την επωνυμία του σωματείου.');
    if (_president && _uName.text.trim().isEmpty) return showMessage(context, 'Γράψε την επωνυμία της Ένωσης.');
    if (!_terms) return showMessage(context, 'Αποδέξου τους όρους για να συνεχίσεις.');
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signUp(
        email: _email.text.trim(),
        password: _pass.text,
        emailRedirectTo: '${Uri.base.origin}/login',
        data: {
          'account_type': _type,
          'full_name': _name.text.trim(),
          'position': _position.text.trim(),
          'phone': _phone.text.trim(),
          'union_id': _needsUnion ? (_union ?? '') : '',
          if (_club) ...{
            'club_name': _cName.text.trim(),
            'club_founded': _cFounded.text.trim(),
            'club_city': _cCity.text.trim(),
            'club_ground': _cGround.text.trim(),
            'club_colors': _cColors.text.trim(),
            'club_email': _cEmail.text.trim(),
            'club_phone': _cPhone.text.trim(),
          },
          if (_president) ...{
            'union_name': _uName.text.trim(),
            'union_city': _uCity.text.trim(),
            'union_region': _uRegion.text.trim(),
            'union_address': _uAddress.text.trim(),
            'union_email': _uEmail.text.trim(),
            'union_phone': _uPhone.text.trim(),
          },
          'organization': _org.text.trim(),
          'license_no': _license.text.trim(),
        },
      );
      setState(() => _done = true);
    } on AuthException catch (e) {
      if (!mounted) return;
      final msg = switch (e.code) {
        'over_email_send_rate_limit' => 'Στάλθηκαν πολλά email επιβεβαίωσης σε λίγο χρόνο. Δοκίμασε ξανά σε λίγη ώρα.',
        'user_already_exists' || 'email_exists' => 'Υπάρχει ήδη λογαριασμός με αυτό το email.',
        'weak_password' => 'Ο κωδικός είναι πολύ αδύναμος.',
        _ => 'Η εγγραφή δεν ολοκληρώθηκε: ${e.message}',
      };
      showMessage(context, msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
        headline: 'Φέρε την Ένωσή σου στο Amatero,',
        extra: const Text('1. Συμπληρώνεις την αίτηση\n2. Επιβεβαιώνεις το email σου\n3. Μόλις εγκριθεί, μπαίνεις στην πλατφόρμα',
            style: TextStyle(fontSize: 16, height: 1.8, color: Color(0xE0FFFFFF))),
        form: _done ? _doneView() : _formView(),
      );

  Widget _doneView() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Η αίτηση στάλθηκε', style: display(28, weight: FontWeight.w700)),
        const SizedBox(height: 12),
        const Text('Σου στείλαμε email επιβεβαίωσης. Πάτησε τον σύνδεσμο και μετά σύνδεσου.',
            style: TextStyle(fontSize: 15, height: 1.5, color: AppColors.muted)),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => context.go('/login'), child: const Text('Στη σύνδεση')),
      ]);

  Widget _formView() {
    Widget field(String label, TextEditingController c, {bool obscure = false, TextInputType? type}) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [FieldLabel(label), TextField(controller: c, obscureText: obscure, keyboardType: type)]),
        );
    Widget section(String t) => Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Row(children: [
            Text(t, style: display(18, weight: FontWeight.w700)),
            const SizedBox(width: 12),
            const Expanded(child: Divider(color: AppColors.line)),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Δημιουργία λογαριασμού', style: display(28, weight: FontWeight.w700)),
      const SizedBox(height: 6),
      const Text('Συμπλήρωσε τα στοιχεία σου. Θα σε ειδοποιήσουμε μόλις εγκριθεί η αίτηση.', style: TextStyle(fontSize: 15, color: AppColors.muted)),
      const SizedBox(height: 22),
      const FieldLabel('Τι λογαριασμό θέλεις;'),
      RadioGroup<String>(
        groupValue: _type,
        onChanged: (v) => setState(() => _type = v!),
        child: Column(children: [
          for (final (v, t, d) in const [
            ('eps_admin', 'Ένωση (ΕΠΣ)', 'Αίτηση από τον πρόεδρο της Ένωσης'),
            ('club_admin', 'Σωματείο', 'Αίτηση από τον πρόεδρο του σωματείου'),
            ('referee', 'Διαιτητής', 'Ορισμοί και φύλλο αγώνα'),
            ('scout', 'Scout', 'Ανίχνευση ταλέντων για ομάδα ή ακαδημία'),
            ('agent', 'Μάνατζερ', 'Εκπροσώπηση παικτών, με άδεια ατζέντη'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: _type == v ? const Color(0xFFEEF6F1) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _type == v ? AppColors.brand : const Color(0xFFD5DDD9), width: _type == v ? 2 : 1),
                ),
                child: RadioListTile<String>(
                  value: v,
                  title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(d),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      if (_needsUnion) ...[
        FieldLabel(_club ? 'Σε ποια Ένωση ανήκει το σωματείο' : 'Ένωση'),
        if (_unions.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF4E5), borderRadius: BorderRadius.circular(10)),
            child: const Text('Η Ένωσή σου δεν είναι ακόμα στο Amatero. Η εγγραφή γίνεται μόλις μπει η Ένωση στην πλατφόρμα.',
                style: TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF6B4A00))),
          )
        else
          DropdownButtonFormField<String>(
            initialValue: _union,
            key: ValueKey(_unions.length),
            isExpanded: true,
            items: [for (final u in _unions) DropdownMenuItem(value: u.id, child: Text(u.name))],
            onChanged: (v) => setState(() => _union = v),
          ),
        const SizedBox(height: 14),
      ],
      if (_president || _club) section('Στοιχεία προέδρου'),
      field(_president || _club ? 'Ονοματεπώνυμο προέδρου' : 'Ονοματεπώνυμο', _name),
      if (_independent) field(_type == 'scout' ? 'Ομάδα ή ακαδημία που εκπροσωπείς' : 'Εταιρεία / γραφείο', _org),
      if (_type == 'agent') field('Αριθμός άδειας FIFA', _license),
      if (_type == 'referee') field('Κατηγορία διαιτητή', _position),
      field(_president || _club ? 'Email προέδρου (για τη σύνδεση)' : 'Email', _email, type: TextInputType.emailAddress),
      field(_president || _club ? 'Κινητό προέδρου' : 'Τηλέφωνο', _phone, type: TextInputType.phone),
      field('Κωδικός (τουλάχιστον 8 χαρακτήρες)', _pass, obscure: true),
      field('Επιβεβαίωση κωδικού', _pass2, obscure: true),
      if (_club) ...[
        section('Στοιχεία σωματείου'),
        field('Επωνυμία σωματείου, π.χ. Α.Ο. Άμφισσας', _cName),
        field('Έτος ίδρυσης', _cFounded, type: TextInputType.number),
        field('Έδρα (πόλη ή χωριό)', _cCity),
        field('Γήπεδο έδρας', _cGround),
        field('Χρώματα, π.χ. πράσινο-λευκό', _cColors),
        field('Email σωματείου', _cEmail, type: TextInputType.emailAddress),
        field('Τηλέφωνο σωματείου', _cPhone, type: TextInputType.phone),
      ],
      if (_president) ...[
        section('Στοιχεία Ένωσης'),
        field('Επωνυμία Ένωσης, π.χ. ΕΠΣ Φωκίδας', _uName),
        field('Έδρα (πόλη)', _uCity),
        field('Νομός / περιοχή', _uRegion),
        field('Διεύθυνση γραφείων', _uAddress),
        field('Email Ένωσης', _uEmail, type: TextInputType.emailAddress),
        field('Τηλέφωνο Ένωσης', _uPhone, type: TextInputType.phone),
      ],
      CheckboxListTile(
        value: _terms,
        onChanged: (v) => setState(() => _terms = v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: const Text('Αποδέχομαι τους Όρους χρήσης και την Πολιτική απορρήτου.', style: TextStyle(fontSize: 14)),
      ),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy || (_needsUnion && _unions.isEmpty) ? null : _submit, child: Text(_busy ? 'Αποστολή…' : 'Υποβολή αίτησης')),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFF1F5F3), borderRadius: BorderRadius.circular(10)),
        child: const Text('Οι Ενώσεις, οι scouts και οι μάνατζερ εγκρίνονται από την ομάδα του Amatero. Τα σωματεία και οι διαιτητές εγκρίνονται από τον πρόεδρο της Ένωσής τους.',
            style: TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF33413B))),
      ),
      const SizedBox(height: 14),
      TextButton(onPressed: () => context.go('/login'), child: const Text('Έχεις ήδη λογαριασμό; Σύνδεση')),
    ]);
  }
}
