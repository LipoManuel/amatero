# Amatero – Grassroots Football Greece

Πλατφόρμα για το ερασιτεχνικό ποδόσφαιρο: Ενώσεις (ΕΠΣ), σωματεία, πρωταθλήματα, αποτελέσματα και βαθμολογίες.

## Τεχνολογίες
- **Flutter web** (Dart) για την εφαρμογή
- **Supabase** (Postgres, Auth, Row Level Security) για τη βάση και τους λογαριασμούς
- **Vercel** για τη φιλοξενία

## Σελίδες (v0.1)
| Διαδρομή | Τι δείχνει |
|---|---|
| `/` | Αρχική: νέα και επιλογή «Τι θέλεις να δεις;» |
| `/apotelesmata?c=<id>` | Αποτελέσματα διοργάνωσης ανά αγωνιστική |
| `/vathmologia?c=<id>` | Βαθμολογία (υπολογίζεται αυτόματα από τους αγώνες) |
| `/programma?c=<id>` | Πρόγραμμα επόμενων αγώνων |
| `/login`, `/register` | Σύνδεση και αίτηση εγγραφής |
| `/admin` | Πίνακας Super Admin: επισκόπηση, αιτήσεις, χρήστες, Ενώσεις |

## Ρόλοι
`super_admin` (ιδιοκτήτης πλατφόρμας), `eps_admin`, `club_admin`, `referee`.
Τα email στον πίνακα `super_admin_emails` γίνονται αυτόματα Super Admin όταν φτιάξουν λογαριασμό.
Όλοι οι άλλοι λογαριασμοί ξεκινούν «σε αναμονή» μέχρι να εγκριθούν.

## Τοπική ανάπτυξη
```bash
flutter pub get
flutter run -d chrome
```

## Βάση δεδομένων
Τα migrations είναι στο `supabase/migrations/`, τα δοκιμαστικά δεδομένα στο `supabase/seed.sql`.

## Deploy στο Vercel
Το `vercel.json` κατεβάζει το Flutter στο build και χτίζει το `build/web`. Στο Vercel: New Project → Import από GitHub → Deploy (χωρίς άλλες ρυθμίσεις).
