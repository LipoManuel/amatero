import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/repositories/read_only_backend.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/context_ext.dart';

/// Runs a management write: shows [success] when it works and the failure
/// message (Greek from the server, or a generic one) when it doesn't.
/// Returns whether it succeeded.
Future<bool> runGuarded(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  try {
    await action();
    if (success != null) {
      messenger.showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } on ReadOnlyFailure {
    // Spectator: a plain note, there is nothing technical to show.
    messenger.showSnackBar(SnackBar(content: Text(l.spectatorReadOnly)));
  } on AppFailure catch (e) {
    _showFailure(messenger, l.details, l.done, e.message, e.details);
  } catch (e) {
    _showFailure(messenger, l.details, l.done, l.genericError, e.toString());
  }
  return false;
}

/// Red snackbar with a "Λεπτομέρειες" button that shows the technical cause,
/// so a screenshot tells exactly what went wrong.
void _showFailure(
  ScaffoldMessengerState messenger,
  String detailsLabel,
  String doneLabel,
  String message,
  String? details,
) {
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: AppColors.danger,
      duration: const Duration(seconds: 8),
      action: details == null
          ? null
          : SnackBarAction(
              label: detailsLabel,
              textColor: AppColors.white,
              onPressed: () => showDialog<void>(
                context: messenger.context,
                builder: (context) => AlertDialog(
                  title: Text(detailsLabel),
                  content: SelectableText('$message\n\n$details'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(doneLabel),
                    ),
                  ],
                ),
              ),
            ),
    ),
  );
}

/// "Delete X? This can't be undone." Returns true when confirmed.
Future<bool> confirmDelete(
  BuildContext context, {
  required String name,
  String? body,
}) async {
  final l = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.confirmDeleteTitle),
      content: Text(body ?? l.confirmDeleteBody(name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Generic yes/no question.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Page scaffold for list screens: app bar, optional add button.
class ManageListScaffold extends StatelessWidget {
  const ManageListScaffold({
    super.key,
    required this.title,
    required this.body,
    this.onAdd,
    this.addLabel,
    this.actions,
  });

  final String title;
  final Widget body;
  final VoidCallback? onAdd;
  final String? addLabel;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: body,
      floatingActionButton: onAdd == null
          ? null
          : FloatingActionButton.extended(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text(addLabel ?? context.l10n.add),
            ),
    );
  }
}

/// Opens a full-screen form.
Future<T?> pushForm<T>(BuildContext context, Widget form) => Navigator.of(
  context,
).push<T>(MaterialPageRoute(builder: (_) => form, fullscreenDialog: true));

/// Optional int from a text field ("" -> null).
int? parseIntOrNull(String text) =>
    text.trim().isEmpty ? null : int.tryParse(text.trim());

/// Combines a date with a time of day.
DateTime atTime(DateTime date, TimeOfDay time) =>
    DateTime(date.year, date.month, date.day, time.hour, time.minute);

/// A tappable read-only field that opens a date or time picker.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.event_outlined,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: Icon(icon)),
        child: Text(value),
      ),
    );
  }
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) =>
    showTimePicker(context: context, initialTime: initial);
