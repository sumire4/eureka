import 'package:flutter/cupertino.dart';

import '../core/haptics.dart';
import '../core/theme/accent.dart';
import '../services/profile_store.dart';
import '../services/race_notifications.dart';
import 'ios_glass_dialog.dart';
import '../core/lang.dart';

/// Bildirim anahtarını değiştirir. İzin yalnızca kullanıcı açmak isteyince
/// sorulur; daha önce reddedildiyse sistem ayarına yönlendirilir.
Future<void> toggleNotification(BuildContext context, bool on,
    Future<void> Function(bool) save) async {
  final service = RaceNotifications.instance;
  if (!on || service.allowed) return save(on);
  if (await service.requestPermission()) return save(true);
  if (!context.mounted) return;
  await showIosGlassDialog(
    context: context,
    title: tx('Bildirim İzni Kapalı', 'Notifications Are Off'),
    message: tx('Yarış bildirimleri için telefonun ayarlarından Eureka\'ya '
        'bildirim izni ver.',
        'Allow notifications for Eureka in your phone\'s settings to get race reminders.'),
    confirmText: tx('Ayarları Aç', 'Open Settings'),
    onConfirm: service.openSystemSettings,
  );
}

/// Yarış sayfasındaki zil: yarış hatırlatmalarını açar veya kapatır.
class RaceReminderButton extends StatelessWidget {
  const RaceReminderButton({super.key});

  @override
  Widget build(BuildContext context) {
    final service = RaceNotifications.instance;
    final store = ProfileStore.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([service, store]),
      builder: (context, _) {
        final on = service.remindersOn;
        return Semantics(
          container: true,
          button: true,
          toggled: on,
          label: tx('Yarış bildirimleri', 'Race reminders'),
          excludeSemantics: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: () {
              Haptics.lightImpact();
              toggleNotification(context, !on, store.setRaceNotifications);
            },
            child: Icon(on ? CupertinoIcons.bell_fill : CupertinoIcons.bell,
                size: 22, color: accentOf(context)),
          ),
        );
      },
    );
  }
}
