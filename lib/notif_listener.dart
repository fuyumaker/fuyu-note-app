import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const seaBankPackage = 'id.co.bankbkemobile.digitalbank';

/// Hasil pembacaan satu notifikasi menjadi transaksi.
class ParsedTxn {
  final bool isIncome;
  final int amount;
  final String title;
  const ParsedTxn({
    required this.isIncome,
    required this.amount,
    required this.title,
  });
}

int? _parseAmount(String s) {
  var t = s.trim();
  final comma = t.indexOf(',');
  if (comma >= 0) t = t.substring(0, comma);
  t = t.replaceAll('.', '');
  final v = int.tryParse(t);
  return (v == null || v <= 0) ? null : v;
}

final RegExp _qrisPattern = RegExp(
  r'Pembayaran QRIS untuk\s+(.+?)\s+sebesar\s+(?:Rp\.?\s*)?([\d.,]+?)\s+telah berhasil',
  caseSensitive: false,
);

final RegExp _transferOutPattern = RegExp(
  r'transfer real-time senilai\s+(?:Rp\.?\s*)?([\d.,]+)',
  caseSensitive: false,
);

final RegExp _transferInPattern = RegExp(
  r'menerima transfer saldo senilai\s+(?:Rp\.?\s*)?([\d.,]+)',
  caseSensitive: false,
);

final RegExp _warningPattern = RegExp(
  r'\s*Jika kamu tidak melakukan ini[^.]*\.?',
  caseSensitive: false,
);

/// Membuang kalimat peringatan yang tidak dibutuhkan dari teks notifikasi.
String cleanNotifText(String s) => s.replaceAll(_warningPattern, '').trim();

/// Membaca notifikasi SeaBank. Hanya format yang sudah dikenal yang dibaca;
/// selain itu hasilnya null (tidak menebak).
ParsedTxn? parseSeaBank(String title, String text) {
  final body = text.trim();

  final qris = _qrisPattern.firstMatch(body);
  if (qris != null) {
    final amount = _parseAmount(qris.group(2)!);
    if (amount != null) {
      return ParsedTxn(
        isIncome: false,
        amount: amount,
        title: 'QRIS · ${qris.group(1)!.trim()}',
      );
    }
  }
  final out = _transferOutPattern.firstMatch(body);
  if (out != null) {
    final amount = _parseAmount(out.group(1)!);
    if (amount != null) {
      return ParsedTxn(
        isIncome: false,
        amount: amount,
        title: 'Transfer keluar',
      );
    }
  }

  final inc = _transferInPattern.firstMatch(body);
  if (inc != null) {
    final amount = _parseAmount(inc.group(1)!);
    if (amount != null) {
      return ParsedTxn(
        isIncome: true,
        amount: amount,
        title: 'Transfer masuk',
      );
    }
  }
  return null;
}

class CapturedNotif {
  final String pkg;
  final String title;
  final String text;
  final String big;
  final String key;
  final DateTime time;

  const CapturedNotif({
    required this.pkg,
    required this.title,
    required this.text,
    required this.big,
    required this.key,
    required this.time,
  });

  String get cleanText => cleanNotifText(text);
  String get cleanBig => cleanNotifText(big);
  String get fullText => cleanBig.isNotEmpty ? cleanBig : cleanText;

  ParsedTxn? get parsed => parseSeaBank(title, fullText);

  String get uid => '$key|${time.millisecondsSinceEpoch}';

  Map<String, dynamic> toJson() => {
        'pkg': pkg,
        'title': title,
        'text': text,
        'big': big,
        'key': key,
        'time': time.millisecondsSinceEpoch,
      };

  factory CapturedNotif.fromJson(Map<String, dynamic> j) => CapturedNotif(
        pkg: (j['pkg'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        text: (j['text'] ?? '') as String,
        big: (j['big'] ?? '') as String,
        key: (j['key'] ?? '') as String,
        time: DateTime.fromMillisecondsSinceEpoch((j['time'] as num).toInt()),
      );
}

/// Jembatan ke kode Android (layanan pembaca notifikasi).
class NotifBridge {
  NotifBridge._();
  static const MethodChannel _ch = MethodChannel('fuyu/notif');

  static Future<bool> isEnabled() async {
    try {
      return (await _ch.invokeMethod<bool>('isEnabled')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openSettings() async {
    try {
      await _ch.invokeMethod<void>('openSettings');
    } catch (e) {
      debugPrint('openSettings gagal: $e');
    }
  }

  static Future<void> openAppInfo() async {
    try {
      await _ch.invokeMethod<void>('openAppInfo');
    } catch (e) {
      debugPrint('openAppInfo gagal: $e');
    }
  }

  static Future<List<CapturedNotif>> drain() async {
    try {
      final s = await _ch.invokeMethod<String>('drain');
      if (s == null || s.isEmpty) return [];
      final list = jsonDecode(s) as List<dynamic>;
      return list
          .map((e) => CapturedNotif.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      debugPrint('drain gagal: $e');
      return [];
    }
  }
}

/// Daftar notifikasi mentah yang tertangkap (untuk layar uji).
class NotifLog extends ChangeNotifier {
  static const _key = 'raw_notifs_v1';
  static const _max = 100;
  final List<CapturedNotif> items = [];

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as List<dynamic>;
        items
          ..clear()
          ..addAll(data.map(
              (e) => CapturedNotif.fromJson(Map<String, dynamic>.from(e as Map))));
      }
    } catch (e) {
      debugPrint('Gagal memuat log notifikasi: $e');
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode(items.map((x) => x.toJson()).toList()));
    } catch (e) {
      debugPrint('Gagal menyimpan log notifikasi: $e');
    }
  }

  /// Mengambil notifikasi baru dari layanan Android.
  Future<void> pull() async {
    final fresh = await NotifBridge.drain();
    if (fresh.isEmpty) return;
    final known = items.map((x) => x.uid).toSet();
    final added = fresh.where((x) => !known.contains(x.uid)).toList()
      ..sort((a, b) => b.time.compareTo(a.time));
    if (added.isEmpty) return;
    items.insertAll(0, added);
    if (items.length > _max) items.removeRange(_max, items.length);
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    items.clear();
    notifyListeners();
    await _save();
  }
}

final notifLog = NotifLog();
