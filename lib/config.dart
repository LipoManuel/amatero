/// Ρυθμίσεις Supabase. Το publishable key είναι δημόσιο από τη φύση του
/// (η προστασία γίνεται με Row Level Security), γι' αυτό υπάρχει ως προεπιλογή.
/// Μπορεί να αλλάξει στο build με --dart-define.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://cggeslhdyijmliavxlxe.supabase.co');
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: 'sb_publishable_7aiv_HbPFVQ6q5bHYVuNnw_Xl6Fg20Y');
  static bool get isConfigured => supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
