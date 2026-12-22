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

class HarvestParsed {
  final bool running;
  final int? harvested;
  const HarvestParsed({required this.running, required this.harvested});
}

final RegExp _statusPattern =
    RegExp(r'Status\s*:\s*[^A-Za-z]*([A-Za-z]+)', caseSensitive: false);
final RegExp _harvestedPattern =
    RegExp(r'Harvested:\s*([\d.,]+)', caseSensitive: false);

bool _isHarvest(String text) =>
    text.toLowerCase().contains('auto harvest webhook');

bool _isMine(String text) => text.toLowerCase().contains('fuyu');

/// Membaca pesan Auto Harvest. Hanya milik FUYU yang dicatat.
/// Status RUNNING dianggap Running; selain itu dianggap Stopped.
HarvestParsed? parseHarvest(String text) {
  if (!_isHarvest(text) || !_isMine(text)) return null;
  final word = _statusPattern.firstMatch(text)?.group(1)?.toUpperCase();
  final hv = _harvestedPattern.firstMatch(text);
  int? harvested;
  if (hv != null) {
    harvested = int.tryParse(hv.group(1)!.replaceAll(RegExp(r'[.,]'), ''));
  }
  return HarvestParsed(running: word == 'RUNNING', harvested: harvested);
}

class HarvestEntry {
  final String uid;
  final bool running;
  final int? harvested;
  final DateTime time;

  /// Selisih detik dari notifikasi sebelumnya (null untuk yang pertama).
  final int? runtimeSec;

  const HarvestEntry({
    required this.uid,
    required this.running,
    required this.harvested,
    required this.time,
    required this.runtimeSec,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'running': running,
        'harvested': harvested,
        'time': time.millisecondsSinceEpoch,
        'runtimeSec': runtimeSec,
      };

  factory HarvestEntry.fromJson(Map<String, dynamic> j) => HarvestEntry(
        uid: j['uid'] as String,
        running: j['running'] as bool,
        harvested: j['harvested'] as int?,
        time: DateTime.fromMillisecondsSinceEpoch(j['time'] as int),
        runtimeSec: j['runtimeSec'] as int?,
      );
}

class HarvestStore extends ChangeNotifier {
  static const _key = 'harvest_v1';
  static const _keyLastRaw = 'harvest_last_raw';
  static const _keyLastResult = 'harvest_last_result';
  static const _keyLastAt = 'harvest_last_at';
  static const maxEntries = 20;

  final List<HarvestEntry> _entries = [];

  /// Terbaru di atas.
  List<HarvestEntry> get entries => List.unmodifiable(_entries);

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
          ..addAll(data
              .map((e) => HarvestEntry.fromJson(Map<String, dynamic>.from(e as Map))));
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
      if (at != null) await prefs.setInt(_keyLastAt, at.millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat harvest: $e');
    }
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
      running: p.running,
      harvested: p.harvested,
      time: time,
      runtimeSec: runtime,
    ));
    _entries.sort((a, b) => b.time.compareTo(a.time));
    if (_entries.length > maxEntries) {
      _entries.removeRange(maxEntries, _entries.length);
    }
    lastResult = 'Tercatat';
    notifyListeners();
    await _save();
  }
}

final harvestStore = HarvestStore();
