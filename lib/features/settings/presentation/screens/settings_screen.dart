import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/notifications/alert_style.dart';
import '../../../../core/notifications/spoken_reminders.dart';
import '../../../../core/notifications/system_notification_settings.dart';
import '../../../../core/widgets/quantity_pickers.dart';
import '../../../../core/units/distance_unit.dart';
import '../../../../core/widgets/app_logo_title.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/app_settings.dart';
import '../providers/settings_providers.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});

/// The Settings tab.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<T?> _choose<T>(
    BuildContext context, {
    required String title,
    required List<(T, String)> options,
    required T selected,
  }) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final (value, label) in options)
            ListTile(
              title: Text(label),
              trailing: value == selected ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(ctx).pop(value),
            ),
        ],
      ),
    );
  }

  /// The "i" next to "Speak reminders aloud": how to get a natural voice.
  void _showVoiceHelp(BuildContext context) {
    const steps = [
      'Open the Settings app > Accessibility > Spoken Content > '
          'Voices > English (choose your region).',
      'Download a voice marked "Premium" or "Enhanced" (for example '
          'Ava, Zoe or Evan). It is 100 to 400 MB.',
      'Optional: in Spoken Content, adjust the Speaking Rate.',
      'Close Map Minder completely (swipe it away) and open it again. '
          'Keep it open for about two minutes so it can record your '
          'places with the new voice.',
      'Check it with Settings > Reminder readiness > '
          '"Test spoken reminder".',
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Get a better voice'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Map Minder uses the best voice installed on this '
                  'device and your Spoken Content settings.'),
              const SizedBox(height: 12),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${i + 1}. ${steps[i]}'),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
            'Reminders on this phone will stop until you sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not sign out. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final version = ref.watch(_packageInfoProvider).valueOrNull;
    final theme = Theme.of(context);

    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!
        : (user?.isAnonymous ?? false)
            ? 'Guest'
            : 'Signed in';

    return Scaffold(
      appBar: AppBar(title: const AppLogoTitle(title: 'Settings')),
      body: ListView(
        children: [
          const _Header('Account'),
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(name),
            subtitle: user?.email != null ? Text(user!.email!) : null,
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => _signOut(context, ref),
          ),
          const _Header('Units & reminders'),
          ListTile(
            leading: const Icon(Icons.straighten),
            title: const Text('Distance units'),
            subtitle: Text(settings.distanceUnit.label),
            onTap: () async {
              final picked = await _choose<DistanceUnit>(
                context,
                title: 'Distance units',
                options: [for (final u in DistanceUnit.values) (u, u.label)],
                selected: settings.distanceUnit,
              );
              if (picked != null) await notifier.setDistanceUnit(picked);
            },
          ),
          _SettingBlock(
            icon: Icons.radar,
            title: 'Default reminder distance',
            helper: 'Used when you turn on "Remind me when I\'m nearby" for '
                'a new place. You can change it for each place.',
            child: DistancePicker(
              meters: settings.defaultRadiusMeters,
              primaryUnit: settings.distanceUnit,
              onChanged: notifier.setDefaultRadiusMeters,
            ),
          ),
          _SettingBlock(
            icon: Icons.timer_outlined,
            title: 'Repeat alert cooldown',
            helper: 'After a place reminds you, it stays quiet for '
                '${AppSettings.describeCooldown(settings.cooldownMinutes)} '
                "so you aren't notified again and again near the edge of "
                'the area.',
            child: SpanPicker(
              label: 'Stay quiet for',
              minutes: settings.cooldownMinutes,
              onChanged: notifier.setCooldownMinutes,
            ),
          ),
          const _Header('Notifications'),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Alert style'),
            subtitle: Text(
              '${settings.alertStyle.label}\n${settings.alertStyle.description}',
            ),
            isThreeLine: true,
            onTap: () async {
              final picked = await _choose<AlertStyle>(
                context,
                title: 'Alert style',
                options: [for (final st in AlertStyle.values) (st, st.label)],
                selected: settings.alertStyle,
              );
              if (picked != null) await notifier.setAlertStyle(picked);
            },
          ),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Sound & vibration'),
            subtitle: const Text(
              "Pick any sound or change the vibration in your phone's own "
              'settings for this alert style.',
            ),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => openSystemNotificationSettings(
              alertChannelId(AlertKind.location, settings.alertStyle),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.record_voice_over_outlined),
            title: Row(
              children: [
                const Flexible(child: Text('Speak reminders aloud')),
                // iOS only: Android's text-to-speech settings differ between
                // phone makers and versions, so exact steps can't be given.
                if (defaultTargetPlatform == TargetPlatform.iOS)
                  IconButton(
                    tooltip: 'How to get a better voice',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.info_outline, size: 20),
                    onPressed: () => _showVoiceHelp(context),
                  ),
              ],
            ),
            subtitle: Text(
              '${settings.speakMode.label}\n${settings.speakMode.description}',
            ),
            isThreeLine: true,
            onTap: () async {
              final picked = await _choose<SpeakMode>(
                context,
                title: 'Speak reminders aloud',
                options: [for (final m in SpeakMode.values) (m, m.label)],
                selected: settings.speakMode,
              );
              if (picked != null) await notifier.setSpeakMode(picked);
            },
          ),
          ListTile(
            enabled: settings.speakMode != SpeakMode.off,
            leading: const Icon(Icons.chat_bubble_outline),
            title: const Text('What to say'),
            subtitle: Text(
              '${settings.spokenContent.label}\n'
              '${settings.spokenContent.description}',
            ),
            isThreeLine: true,
            onTap: () async {
              final picked = await _choose<SpokenContent>(
                context,
                title: 'What to say',
                options: [for (final c in SpokenContent.values) (c, c.label)],
                selected: settings.spokenContent,
              );
              if (picked != null) await notifier.setSpokenContent(picked);
            },
          ),
          if (defaultTargetPlatform == TargetPlatform.android)
            SwitchListTile(
              secondary: const Icon(Icons.phone_in_talk_outlined),
              title: const Text(
                  'When Android Auto is not connected, use car Bluetooth as a '
                  'phone call'),
              subtitle: const Text(
                'Android Auto is always used first. Without it, the car '
                'interrupts its radio or music like a short call.',
              ),
              isThreeLine: true,
              value: settings.speakAsCall && settings.speakMode != SpeakMode.off,
              onChanged: settings.speakMode == SpeakMode.off
                  ? null
                  : notifier.setSpeakAsCall,
            ),
          SwitchListTile(
            secondary: const Icon(Icons.event_outlined),
            title: const Text('Also speak date/time reminders'),
            subtitle: Text(
              defaultTargetPlatform == TargetPlatform.iOS
                  ? 'The notification sound is the spoken reminder. iOS '
                      'cannot check for car audio at that moment, so it is '
                      'spoken whenever speaking is not Off.'
                  : 'Spoken at the reminder time, following the setting '
                      'above.',
            ),
            value: settings.speakTimeReminders &&
                settings.speakMode != SpeakMode.off,
            onChanged: settings.speakMode == SpeakMode.off
                ? null
                : notifier.setSpeakTimeReminders,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Android Auto and CarPlay mute normal notification sounds. '
              'Spoken reminders play through the car speakers instead.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              "Still missing alerts? Check that your phone's volume, Do Not "
              'Disturb, vibration, and "Notification cooldown" (Pixel) '
              'settings allow Map Minder to make noise.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const _Header('Reminders'),
          ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Reminder readiness'),
            subtitle: const Text('Check that reminders will work'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/readiness'),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Reminder activity log'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/log'),
          ),
          ListTile(
            leading: const Icon(Icons.sell_outlined),
            title: const Text('Tags'),
            subtitle: const Text('Colors and your own tags'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/tags'),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Map legend'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/legend'),
          ),
          const _Header('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Map Minder'),
            subtitle: version == null
                ? null
                : Text('Version ${version.version} (${version.buildNumber})'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Text(
              'Location data stays private to your account.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}


/// A settings entry with an icon, title, explanation and an inline control.
class _SettingBlock extends StatelessWidget {
  const _SettingBlock({
    required this.icon,
    required this.title,
    required this.helper,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String helper;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 16),
            child: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  helper,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
