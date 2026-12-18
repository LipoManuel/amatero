import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/models/training.dart';
import 'context_ext.dart';
import 'download/download.dart';
import 'ics.dart';
import '../core/club_context.dart';

/// "Προσθήκη στο ημερολόγιο": downloads an .ics on the web; elsewhere copies
/// it to the clipboard (mobile sharing comes later).
Future<void> exportToCalendar(
  BuildContext context,
  List<TrainingSession> sessions, {
  required String fileName,
}) async {
  final l = context.l10n;
  final ics = buildTrainingIcs(sessions, teamName: ourClubName());
  final downloaded = await downloadTextFile(
    fileName,
    ics,
    mimeType: 'text/calendar',
  );
  if (!context.mounted) return;
  if (downloaded) {
    context.showSnack(l.icsDownloaded);
  } else {
    await Clipboard.setData(ClipboardData(text: ics));
    if (context.mounted) context.showSnack(l.icsCopied);
  }
}
