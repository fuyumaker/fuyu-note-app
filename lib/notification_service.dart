import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'schedule_data.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _ready = false;
  static bool _busy = false;
  static bool _again = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'jadwal_pengingat',
      'Pengingat jadwal',
      channelDescription: 'Notifikasi pengingat untuk jadwal',
      importance: Importance.max,
      priority: Priority.high,
      icon: 'ic_notif',
      color: Color(0xFF6FD0F0),
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    ),
  );

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_notif'),
      );
      await _plugin.initialize(settings);
      _ready = true;
      unawaited(_android?.requestNotificationsPermission());
      scheduleStore.addListener(sync);
      unawaited(sync());
    } catch (e) {
      debugPrint('Gagal menyiapkan notifikasi: $e');
    }
  }

  /// Apakah notifikasi diizinkan di pengaturan HP.
  static Future<bool> isEnabled() async {
    if (!_ready) return false;
    try {
      final enabled = await _android?.areNotificationsEnabled();
      return enabled ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Menampilkan satu notifikasi contoh sekarang juga.
  static Future<bool> showTest(String title) async {
    if (!_ready) return false;
    if (!await isEnabled()) {
      await _android?.requestNotificationsPermission();
      if (!await isEnabled()) return false;
    }
    await _plugin.show(
      999999,
      title,
      'Contoh notifikasi: seperti ini tampilannya saat jadwalmu tiba',
      _details,
    );
    return true;
  }

  static String _body(int remind, DateTime at) {
    final t = timeText(at);
    switch (remind) {
      case 0:
        return 'Sekarang · $t';
      case 60:
        return '1 jam lagi · $t';
      case 1440:
        return 'Besok · $t';
      default:
        return '$remind menit lagi · $t';
    }
  }

  /// Menyelaraskan semua notifikasi terjadwal dengan daftar jadwal.
  static Future<void> sync() async {
    if (!_ready) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _reschedule();
      } while (_again);
    } catch (e) {
      debugPrint('Gagal menjadwalkan notifikasi: $e');
    } finally {
      _busy = false;
    }
  }

  static Future<void> _reschedule() async {
    await _plugin.cancelAll();
    final now = DateTime.now().add(const Duration(seconds: 2));
    var id = 1;

    for (final x in scheduleStore.active) {
      if (x.muted) continue;
      final count = x.repeat == Repeat.none
          ? 1
          : (x.repeat == Repeat.daily ? 14 : 8);
      var at = x.at;
      for (var i = 0; i < count; i++) {
        final trigger = at.subtract(Duration(minutes: x.remind));
        if (trigger.isAfter(now)) {
          await _plugin.zonedSchedule(
            id++,
            x.title,
            _body(x.remind, at),
            tz.TZDateTime.fromMillisecondsSinceEpoch(
                tz.local, trigger.millisecondsSinceEpoch),
            _details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            payload: x.id,
          );
        }
        if (x.repeat == Repeat.none) break;
        at = advanceOccurrence(at, x.repeat);
      }
    }
  }
}
