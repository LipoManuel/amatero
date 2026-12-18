import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../context_ext.dart';
import '../labels.dart';
import 'common.dart';

class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({super.key, required this.announcement});

  final Announcement announcement;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  announcement.title,
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Pill(
                label: announcement.audience.label(l),
                color: announcement.audience == Audience.all
                    ? AppColors.blue
                    : AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(announcement.body, style: context.text.bodyMedium),
          const SizedBox(height: 4),
          Text(
            '${announcement.author} · '
            '${context.formatShortDate(announcement.createdAt)}',
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet with every announcement.
Future<void> showAnnouncementsSheet(
  BuildContext context,
  List<Announcement> announcements,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, controller) => ListView(
        controller: controller,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              context.l10n.announcements,
              style: context.text.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (announcements.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(context.l10n.announcementsEmpty),
            ),
          for (final a in announcements) ...[
            AnnouncementTile(announcement: a),
            const Divider(indent: 16, endIndent: 16),
          ],
        ],
      ),
    ),
  );
}
