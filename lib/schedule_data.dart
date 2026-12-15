import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finance_data.dart' show monthShort;

enum Repeat { none, daily, weekly }

const remindOptions = [0, 10, 60, 1440];

String remindLabel(int minutes) {
  switch (minutes) {
    case 0:
      return 'Tepat waktu';
    case 10:
      return '10 menit';
    case 60:
      return '1 jam';
    case 1440:
      return '1 hari';
    default:
      return '$minutes menit';
  }
}

String repeatLabel(Repeat r) {
  switch (r) {
    case Repeat.none:
      return 'Sekali';
    case Repeat.daily:
      return 'Harian';
    case Repeat.weekly:
      return 'Mingguan';
  }
}

String _two(int v) => v.toString().padLeft(2, '0');

String timeText(DateTime d) => '${_two(d.hour)}.${_two(d.minute)}';

String dateText(DateTime d) =>
    '${d.day} ${monthShort[d.month - 1]} ${d.year}';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  if (_sameDay(d, now)) return 'Hari ini';
  if (_sameDay(d, tomorrow)) return 'Besok';
  return dateText(d);
}

String relativeFuture(DateTime d) {
  final diff = d.difference(DateTime.now());
  if (diff.isNegative) return 'terlewat';
  final m = (diff.inSeconds / 60).round();
  if (m < 1) return 'sebentar lagi';
  if (m < 60) return 'dalam $m menit';
  final h = (diff.inMinutes / 60).round();
  if (h < 24) return 'dalam $h jam';
  return 'dalam ${(diff.inHours / 24).round()} hari';
}

String agoText(DateTime d) {
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return 'baru saja';
  final days = m ~/ 1440;
  final hours = (m % 1440) ~/ 60;
  final mins = m % 60;
  final parts = <String>[];
  if (days > 0) parts.add('$days hari');
  if (hours > 0) parts.add('$hours jam');
  if (mins > 0 && days == 0) parts.add('$mins menit');
  return '${parts.join(' ')} yang lalu';
}

class ScheduleItem {
  final String id;
  String title;
  DateTime at;
  Repeat repeat;
  int remind;
  bool muted;
  bool done;
  DateTime? doneAt;

  ScheduleItem({
    required this.id,
    required this.title,
    required this.at,
    this.repeat = Repeat.none,
    this.remind = 10,
    this.muted = false,
    this.done = false,
    this.doneAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'at': at.millisecondsSinceEpoch,
        'repeat': repeat.name,
        'remind': remind,
        'muted': muted,
        'done': done,
        'doneAt': doneAt?.millisecondsSinceEpoch,
      };

  factory ScheduleItem.fromJson(Map<String, dynamic> j) => ScheduleItem(
        id: j['id'] as String,
        title: j['title'] as String,
        at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
        repeat: Repeat.values.byName(j['repeat'] as String),
        remind: j['remind'] as int,
        muted: j['muted'] as bool,
        done: j['done'] as bool,
        doneAt: j['doneAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(j['doneAt'] as int),
      );
}

DateTime _advance(DateTime d, Repeat r) => r == Repeat.daily
    ? DateTime(d.year, d.month, d.day + 1, d.hour, d.minute)
    : DateTime(d.year, d.month, d.day + 7, d.hour, d.minute);

/// Kemunculan berikutnya dari jadwal berulang.
DateTime advanceOccurrence(DateTime d, Repeat r) => _advance(d, r);

class ScheduleStore extends ChangeNotifier {
  static const _key = 'schedules_v1';
  final List<ScheduleItem> _all = [];

  List<ScheduleItem> get active {
    final list = _all.where((x) => !x.done).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    return list;
  }

  List<ScheduleItem> get history {
    final list = _all.where((x) => x.done).toList()
      ..sort((a, b) =>
          (b.doneAt ?? b.at).compareTo(a.doneAt ?? a.at));
    return list;
  }

  ScheduleItem? get next {
    final now = DateTime.now();
    for (final x in active) {
      if (!x.at.isBefore(now)) return x;
    }
    return null;
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as List<dynamic>;
        _all
          ..clear()
          ..addAll(
              data.map((e) => ScheduleItem.fromJson(e as Map<String, dynamic>)));
      }
    } catch (e) {
      debugPrint('Gagal memuat jadwal: $e');
    }
    processOverdue();
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode(_all.map((x) => x.toJson()).toList()));
    } catch (e) {
      debugPrint('Gagal menyimpan jadwal: $e');
    }
  }

  /// Jadwal sekali yang waktunya lewat masuk riwayat.
  /// Jadwal berulang maju ke kemunculan berikutnya.
  void processOverdue() {
    final now = DateTime.now();
    var changed = false;
    for (final x in _all.toList()) {
      if (x.done || !x.at.isBefore(now)) continue;
      if (x.repeat == Repeat.none) {
        x.done = true;
        x.doneAt = x.at;
      } else {
        var d = x.at;
        while (!d.isAfter(now)) {
          d = _advance(d, x.repeat);
        }
        x.at = d;
      }
      changed = true;
    }
    if (changed) {
      notifyListeners();
      _save();
    }
  }

  Future<void> add(ScheduleItem item) async {
    _all.add(item);
    notifyListeners();
    await _save();
  }

  Future<void> update(ScheduleItem item) async {
    notifyListeners();
    await _save();
  }

  Future<void> complete(ScheduleItem item) async {
    final now = DateTime.now();
    if (item.repeat == Repeat.none) {
      item.done = true;
      item.doneAt = now;
    } else {
      _all.add(ScheduleItem(
        id: newId(),
        title: item.title,
        at: item.at,
        repeat: Repeat.none,
        remind: item.remind,
        muted: item.muted,
        done: true,
        doneAt: now,
      ));
      var d = _advance(item.at, item.repeat);
      while (!d.isAfter(now)) {
        d = _advance(d, item.repeat);
      }
      item.at = d;
    }
    notifyListeners();
    await _save();
  }

  List<ScheduleItem> removeMany(Iterable<String> ids) {
    final set = ids.toSet();
    final removed = _all.where((x) => set.contains(x.id)).toList();
    _all.removeWhere((x) => set.contains(x.id));
    notifyListeners();
    _save();
    return removed;
  }

  Future<void> restoreMany(List<ScheduleItem> items) async {
    _all.addAll(items);
    notifyListeners();
    await _save();
  }
}

final scheduleStore = ScheduleStore();
