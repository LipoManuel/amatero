import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Push notifications on/off. Local only until notifications are built.
final notificationsEnabledProvider =
    NotifierProvider<NotificationsController, bool>(
      NotificationsController.new,
    );

class NotificationsController extends Notifier<bool> {
  @override
  bool build() => true;

  void set(bool enabled) => state = enabled;
}
