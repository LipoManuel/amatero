import 'package:url_launcher/url_launcher.dart';

/// Phones and desktop builds: hand the link to the YouTube app / the default
/// browser, never an in-app browser view. [youtubeId] is only used on the web.
Future<bool> openLink(Uri uri, {String? youtubeId}) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return true;
    }
  } catch (_) {
    // Some platforms refuse externalApplication: try the default below.
  }
  try {
    return await launchUrl(uri);
  } catch (_) {
    return false;
  }
}
