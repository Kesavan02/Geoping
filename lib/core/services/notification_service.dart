import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:native_geofence/native_geofence.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        if (response.actionId == 'dismiss_alarm_action') {
          await stopAlarm();
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    bool isForeground = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final customSoundPath = prefs.getString('custom_alarm_sound_path');

    bool hasCustomSound = false;
    String? iosSoundFile;

    if (customSoundPath != null && customSoundPath.isNotEmpty) {
      final file = File(customSoundPath);
      if (await file.exists()) {
        hasCustomSound = true;
        iosSoundFile = customSoundPath.split('/').last;
      }
    }

    AndroidNotificationDetails androidDetails;
    if (Platform.isAndroid) {
      if (isForeground && hasCustomSound) {
        // Play custom sound via AudioPlayer in the foreground
        try {
          await _audioPlayer.stop();
          await _audioPlayer.setReleaseMode(ReleaseMode.loop);
          await _audioPlayer.play(DeviceFileSource(customSoundPath!));
        } catch (_) {}

        androidDetails = const AndroidNotificationDetails(
          'bus_alarm_channel_silent',
          'Bus Alarms (Silent)',
          channelDescription: 'Silent channel when audio player is used in foreground',
          importance: Importance.max,
          priority: Priority.high,
          playSound: false,
          enableVibration: true,
          styleInformation: BigTextStyleInformation(''),
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction(
              'dismiss_alarm_action',
              'Dismiss',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        );
      } else {
        // Play loud insistent alarm.wav raw resource sound
        // Uses 'bus_alarm_channel_v5' to recreate the channel with the new sound settings.
        androidDetails = AndroidNotificationDetails(
          'bus_alarm_channel_v5',
          'Bus Alarms',
          channelDescription: 'Channel for bus arrival alarms',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('alarm'),
          enableVibration: true,
          enableLights: true,
          styleInformation: const BigTextStyleInformation(''),
          additionalFlags: Int32List.fromList(<int>[4]), // Insistent (loops sound until dismissed)
          audioAttributesUsage: AudioAttributesUsage.alarm,
          actions: const <AndroidNotificationAction>[
            AndroidNotificationAction(
              'dismiss_alarm_action',
              'Dismiss',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        );
      }
    } else {
      androidDetails = const AndroidNotificationDetails(
        'bus_alarm_channel_v5',
        'Bus Alarms',
        channelDescription: 'Channel for bus arrival alarms',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(''),
      );
    }

    final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: hasCustomSound ? iosSoundFile : 'alarm.wav',
    );

    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }

  Future<void> stopAlarm() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    await _notificationsPlugin.cancelAll();
  }
}

@pragma('vm:entry-point')
Future<void> geofenceCallback(GeofenceCallbackParams params) async {
  final notificationService = NotificationService();
  await notificationService.init();
  final geofenceId = params.geofences.isNotEmpty
      ? params.geofences.first.id
      : 'bus_alarm_destination';

  await notificationService.showNotification(
    id: geofenceId.hashCode,
    title: 'Wake Up!',
    body: 'You are close to your destination! Time to get off the bus.',
    isForeground: false,
  );
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  if (notificationResponse.actionId == 'dismiss_alarm_action') {
    final notificationService = NotificationService();
    notificationService.stopAlarm();
  }
}
