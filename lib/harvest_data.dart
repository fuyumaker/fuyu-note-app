import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _two(int v) => v.toString().padLeft(2, '0');

/// Contoh: 22/12/26 02:12
String formatStamp(DateTime d) =>
    '${_two(d.day)}/${_two(d.month)}/${_two(d.year % 100)} ${_two(d.hour)}:${_two(d.minute)}';

/// Contoh: 0h 6m 40s. Null ditampilkan sebagai tanda strip.
String formatRuntime(int? sec) {
  if (sec == null) return '—';
  final h = sec ~/ 3600;
  final m = (sec % 3600) ~/ 60;
  final s = sec % 60;
  return '${h}h ${m}m ${s}s';
}

enum HarvestStatus { running, stopped, finished }

String statusLabel(HarvestStatus s) {
  switch (s) {
    case HarvestStatus.running:
      return 'Running';
    case HarvestStatus.stopped:
      return 'Stopped';
    case HarvestStatus.finished:
      return 'Finished';
  }
}

class HarvestParsed {
  final HarvestStatus status;
  final int? harvested;

  /// Penghitung di status, misalnya (2/20): index 2, total 20.
  final int? index;
  final int? total;
  const HarvestParsed({
    required this.status,
    required this.harvested,
    required this.index,
    required this.total,
  });
}

final RegExp _statusPattern =
    RegExp(r'Status\s*:\s*[^A-Za-z]*([A-Za-z]+)', caseSensitive: false);
final RegExp _counterPattern = RegExp(
  r'Status\s*:\s*[^A-Za-z]*[A-Za-z]+\s*\((\d+)\s*/\s*(\d+)\)',
  caseSensitive: false,
);
final RegExp _harvestedPattern =
    RegExp(r'Harvested:\s*([\d.,]+)', caseSensitive: false);

bool _isHarvest(String text) =>
    text.toLowerCase().contains('auto harvest webhook');

bool _isMine(String text) => text.toLowerCase().contains('fuyu');

/// Membaca pesan Auto Harvest milik FUYU.
/// RUNNING = Running, FINISHED = Finished, selain itu = Stopped.
HarvestParsed? parseHarvest(String input) {
  final text = input.replaceAll(RegExp(r'[\u00A0\u202F\u2007]'), ' ');
  if (!_isHarvest(text) || !_isMine(text)) return null;

  final word = _statusPattern.firstMatch(text)?.group(1)?.toUpperCase();
  final HarvestStatus status;
  if (word == 'RUNNING') {
    status = HarvestStatus.running;
  } else if (word == 'FINISHED') {
    status = HarvestStatus.finished;
  } else {
    status = HarvestStatus.stopped;
  }

  final hv = _harvestedPattern.firstMatch(text);
  int? harvested;
  if (hv != null) {
    harvested = int.tryParse(hv.group(1)!.replaceAll(RegExp(r'[.,]'), ''));
  }

  final cm = _counterPattern.firstMatch(text);
  final index = cm == null ? null : int.tryParse(cm.group(1)!);
  final total = cm == null ? null : int.tryParse(cm.group(2)!);

  return HarvestParsed(
    status: status,
    harvested: harvested,
    index: index,
    total: total,
  );
}

class HarvestEntry {
  final String uid;
  final HarvestStatus status;
  final int? harvested;
  final DateTime time;

  /// Selisih detik dari notifikasi sebelumnya (null untuk yang pertama).
  final int? runtimeSec;
  final int? index;
  final int? total;

  /// Nomor siklus (1, 2, 3, ...). Satu siklus maksimal 20 notifikasi.
  final int cycle;

  const HarvestEntry({
    required this.uid,
    required this.status,
    required this.harvested,
    required this.time,
    required this.runtimeSec,
    required this.index,
    required this.total,
    required this.cycle,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'status': status.name,
        'harvested': harvested,
        'time': time.millisecondsSinceEpoch,
        'runtimeSec': runtimeSec,
        'index': index,
        'total': total,
        'cycle': cycle,
      };

  factory HarvestEntry.fromJson(Map<String, dynamic> j) {
    final st = j['status'] as String?;
    final HarvestStatus status;
    if (st != null) {
      status = HarvestStatus.values.byName(st);
    } else {
      // data lama: hanya punya running / bukan running
      status = (j['running'] as bool? ?? false)
          ? HarvestStatus.running
          : HarvestStatus.stopped;
    }
    return HarvestEntry(
      uid: j['uid'] as String,
      status: status,
      harvested: j['harvested'] as int?,
      time: DateTime.fromMillisecondsSinceEpoch(j['time'] as int),
      runtimeSec: j['runtimeSec'] as int?,
      index: j['index'] as int?,
      total: j['total'] as int?,
      cycle: (j['cycle'] as int?) ?? 1,
    );
  }
}

class HarvestStore extends ChangeNotifier {
  static const _key = 'harvest_v1';
  static const _keyLastRaw = 'harvest_last_raw';
  static const _keyLastResult = 'harvest_last_result';
  static const _keyLastAt = 'harvest_last_at';

  /// Satu siklus = satu putaran farm (maksimal 20 notifikasi).
  static const cycleSize = 20;

  final List<HarvestEntry> _entries = [];

  /// Terbaru di atas.
  List<HarvestEntry> get entries => List.unmodifiable(_entries);

  int get latestCycle {
    var m = 0;
    for (final e in _entries) {
      if (e.cycle > m) m = e.cycle;
    }
    return m;
  }

  /// Siklus yang sedang berjalan (terbaru di atas).
  List<HarvestEntry> get current {
    final c = latestCycle;
    return _entries.where((e) => e.cycle == c).toList();
  }

  /// Siklus sebelumnya (terbaru di atas).
  List<HarvestEntry> get previous {
    final c = latestCycle - 1;
    if (c < 1) return [];
    return _entries.where((e) => e.cycle == c).toList();
  }

  // Diagnostik: notifikasi harvest terakhir yang diterima (walau tidak dicatat).
  String lastRaw = '';
  String lastResult = '';
  DateTime? lastSeenAt;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as List<dynamic>;
        _entries
          ..clear()
          ..addAll(data.map(
              (e) => HarvestEntry.fromJson(Map<String, dynamic>.from(e as Map))));
        _entries.sort((a, b) => b.time.compareTo(a.time));
      }
      lastRaw = prefs.getString(_keyLastRaw) ?? '';
      lastResult = prefs.getString(_keyLastResult) ?? '';
      final at = prefs.getInt(_keyLastAt);
      lastSeenAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
    } catch (e) {
      debugPrint('Gagal memuat riwayat harvest: $e');
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode(_entries.map((e) => e.toJson()).toList()));
      await prefs.setString(_keyLastRaw, lastRaw);
      await prefs.setString(_keyLastResult, lastResult);
      final at = lastSeenAt;
      if (at != null) {
        await prefs.setInt(_keyLastAt, at.millisecondsSinceEpoch);
      } else {
        await prefs.remove(_keyLastAt);
      }
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat harvest: $e');
    }
  }

  /// Menentukan nomor siklus untuk notifikasi baru.
  int _cycleFor(HarvestParsed p, HarvestEntry? prev) {
    if (prev == null) return 1;
    final inPrevCycle = _entries.where((e) => e.cycle == prev.cycle).length;
    final newRound = prev.status == HarvestStatus.finished ||
        (p.index != null && prev.index != null && p.index! < prev.index!) ||
        (p.index == 1 && prev.index != 1) ||
        (p.total != null && prev.total != null && p.total != prev.total) ||
        inPrevCycle >= cycleSize;
    return newRound ? prev.cycle + 1 : prev.cycle;
  }

  Future<void> addFromText({
    required String uid,
    required DateTime time,
    required String text,
  }) async {
    final trimmed = text.trim();
    lastSeenAt = time;
    lastRaw = trimmed.length > 600 ? trimmed.substring(0, 600) : trimmed;

    final p = parseHarvest(trimmed);
    if (p == null) {
      lastResult = _isHarvest(trimmed) && !_isMine(trimmed)
          ? 'Dilewati: bukan milik FUYU'
          : 'Dilewati: format tidak dikenali';
      notifyListeners();
      await _save();
      return;
    }
    if (_entries.any((e) => e.uid == uid)) return;

    HarvestEntry? prev;
    for (final e in _entries) {
      if (e.time.isBefore(time) && (prev == null || e.time.isAfter(prev.time))) {
        prev = e;
      }
    }
    final runtime = prev == null ? null : time.difference(prev.time).inSeconds;

    _entries.add(HarvestEntry(
      uid: uid,
      status: p.status,
      harvested: p.harvested,
      time: time,
      runtimeSec: runtime,
      index: p.index,
      total: p.total,
      cycle: _cycleFor(p, prev),
    ));
    _entries.sort((a, b) => b.time.compareTo(a.time));

    // Simpan hanya siklus sekarang dan satu siklus sebelumnya.
    final latest = latestCycle;
    _entries.removeWhere((e) => e.cycle < latest - 1);
    if (_entries.length > cycleSize * 2) {
      _entries.removeRange(cycleSize * 2, _entries.length);
    }

    lastResult = 'Tercatat';
    notifyListeners();
    await _save();
  }

  /// Menghapus semua riwayat (reset).
  Future<void> clearAll() async {
    _entries.clear();
    lastRaw = '';
    lastResult = '';
    lastSeenAt = null;
    notifyListeners();
    await _save();
  }
}

final harvestStore = HarvestStore();
