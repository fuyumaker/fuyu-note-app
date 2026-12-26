import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finance_data.dart';
import 'harvest_data.dart';

const seaBankPackage = 'id.co.bankbkemobile.digitalbank';
const discordPackage = 'com.discord';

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
  r'melakukan transfer(?: real-time)? senilai\s+(?:Rp\.?\s*)?([\d.,]+)(?:\s+kepada\s+(.+?)\s+pada\s)?',
  caseSensitive: false,
);

final RegExp _transferInPattern = RegExp(
  r'menerima transfer saldo senilai\s+(?:Rp\.?\s*)?([\d.,]+)',
  caseSensitive: false,
);

final RegExp _vaPattern = RegExp(
  r'pembayaran virtual account sebesar\s+(?:Rp\.?\s*)?([\d.,]+)\s+kepada\s+(.+?)\s+pada\s',
  caseSensitive: false,
);

final RegExp _danaMasukPattern = RegExp(
  r'menerima dana sebesar\s+(?:Rp\.?\s*)?([\d.,]+)\s+dari\s+(.+?)\s+pada\s',
  caseSensitive: false,
);

final RegExp _warningPattern = RegExp(
  r'\s*Jika kamu tidak melakukan ini[^.]*\.?',
  caseSensitive: false,
);

/// Membuang kalimat peringatan yang tidak dibutuhkan dari teks notifikasi.
String cleanNotifText(String s) => s
    .replaceAll(RegExp(r'[\u00A0\u202F\u2007]'), ' ')
    .replaceAll(_warningPattern, '')
    .trim();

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
      final to = out.group(2)?.trim();
      return ParsedTxn(
        isIncome: false,
        amount: amount,
        title: (to == null || to.isEmpty)
            ? 'Transfer keluar'
            : 'Transfer keluar · $to',
      );
    }
  }

  final va = _vaPattern.firstMatch(body);
  if (va != null) {
    final amount = _parseAmount(va.group(1)!);
    if (amount != null) {
      return ParsedTxn(
        isIncome: false,
        amount: amount,
        title: 'Virtual account · ${va.group(2)!.trim()}',
      );
    }
  }

  final dana = _danaMasukPattern.firstMatch(body);
  if (dana != null) {
    final amount = _parseAmount(dana.group(1)!);
    if (amount != null) {
      return ParsedTxn(
        isIncome: true,
        amount: amount,
        title: 'Dana masuk · ${dana.group(2)!.trim()}',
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
  final String msgs;

  const CapturedNotif({
    required this.pkg,
    required this.title,
    required this.text,
    required this.big,
    required this.key,
    required this.time,
    this.msgs = '',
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
        'msgs': msgs,
      };

  factory CapturedNotif.fromJson(Map<String, dynamic> j) => CapturedNotif(
        pkg: (j['pkg'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        text: (j['text'] ?? '') as String,
        big: (j['big'] ?? '') as String,
        key: (j['key'] ?? '') as String,
        time: DateTime.fromMillisecondsSinceEpoch((j['time'] as num).toInt()),
        msgs: (j['msgs'] ?? '') as String,
      );
}

class NotifStatus {
  final bool enabled;
  final bool connected;
  final DateTime? connectedAt;
  final DateTime? lastEvent;
  const NotifStatus({
    required this.enabled,
    required this.connected,
    required this.connectedAt,
    required this.lastEvent,
  });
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

  static DateTime? _ms(Object? v) {
    final n = (v is num) ? v.toInt() : 0;
    return n <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(n);
  }

  static Future<NotifStatus> status() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('status');
      if (m == null) {
        return const NotifStatus(
            enabled: false, connected: false, connectedAt: null, lastEvent: null);
      }
      return NotifStatus(
        enabled: m['enabled'] == true,
        connected: m['connected'] == true,
        connectedAt: _ms(m['connectedAt']),
        lastEvent: _ms(m['lastEvent']),
      );
    } catch (_) {
      return NotifStatus(
          enabled: await isEnabled(),
          connected: false,
          connectedAt: null,
          lastEvent: null);
    }
  }

  /// Meminta Android menyambungkan ulang layanan pembaca notifikasi.
  static Future<void> rebind() async {
    try {
      await _ch.invokeMethod<bool>('rebind');
    } catch (e) {
      debugPrint('rebind gagal: $e');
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

  bool _pulling = false;

  /// Mengambil notifikasi baru dari layanan Android, lalu mencatat
  /// yang dikenali sebagai transaksi otomatis.
  Future<void> pull() async {
    if (_pulling) return;
    _pulling = true;
    try {
      final all = await NotifBridge.drain();
      if (all.isEmpty) return;

      // Pesan Auto Harvest dari Discord masuk ke riwayat Provider.
      final discord = all.where((x) => x.pkg == discordPackage).toList()
        ..sort((a, b) => a.time.compareTo(b.time));
      for (final n in discord) {
        try {
          await harvestStore.addFromText(
            uid: n.uid,
            time: n.time,
            text: [n.title, n.text, n.big, n.msgs]
                .where((t) => t.isNotEmpty)
                .join('\n'),
          );
        } catch (e) {
          debugPrint('Gagal mencatat harvest: $e');
        }
      }

      final fresh = all.where((x) => x.pkg != discordPackage).toList();
      if (fresh.isEmpty) return;
      final known = items.map((x) => x.uid).toSet();
      final added = fresh.where((x) => !known.contains(x.uid)).toList()
        ..sort((a, b) => b.time.compareTo(a.time));
      if (added.isEmpty) return;
      items.insertAll(0, added);
      if (items.length > _max) items.removeRange(_max, items.length);
      notifyListeners();
      await _save();
      // dari yang terlama ke terbaru
      for (final n in added.reversed) {
        try {
          await _importAsTransaction(n);
        } catch (e) {
          debugPrint('Gagal mencatat transaksi: $e');
        }
      }
    } finally {
      _pulling = false;
    }
  }

  /// Mencatat satu notifikasi secara manual (bila belum tercatat).
  Future<bool> recordNow(CapturedNotif n) async {
    if (n.parsed == null) return false;
    if (financeStore.hasAuto(n.time, n.fullText)) return false;
    await _importAsTransaction(n);
    return true;
  }

  Future<void> _importAsTransaction(CapturedNotif n) async {
    final p = n.parsed;
    if (p == null) return;
    if (financeStore.hasAuto(n.time, n.fullText)) return;
    await financeStore.add(Txn(
      id: financeStore.newId(),
      type: p.isIncome ? TxType.income : TxType.expense,
      amount: p.amount,
      title: p.title,
      category: p.isIncome ? '' : 'Lainnya',
      date: n.time,
      auto: true,
      source: 'SeaBank',
      raw: n.fullText,
      seen: false,
    ));
  }

  Future<void> clear() async {
    items.clear();
    notifyListeners();
    await _save();
  }
}

final notifLog = NotifLog();

/// Menjalankan pengambilan notifikasi di seluruh aplikasi
/// (saat dibuka, saat kembali ke aplikasi, dan berkala).
class NotifImporter with WidgetsBindingObserver {
  NotifImporter._();
  static final NotifImporter _instance = NotifImporter._();
  static Timer? _timer;

  static Future<void> _reconnect() async {
    final st = await NotifBridge.status();
    if (st.enabled) await NotifBridge.rebind();
  }

  static void start() {
    WidgetsBinding.instance.addObserver(_instance);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => notifLog.pull());
    _reconnect();
    notifLog.load().then((_) => notifLog.pull());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconnect();
      notifLog.pull();
    }
  }
}
