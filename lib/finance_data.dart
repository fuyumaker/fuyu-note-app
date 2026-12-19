import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

const monthLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];

String formatRupiah(int n) {
  final negative = n < 0;
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return negative ? '-${buf.toString()}' : buf.toString();
}

int parseAmount(String s) => int.tryParse(s.replaceAll('.', '')) ?? 0;

String formatTxnDate(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.day} ${monthShort[d.month - 1]}, ${two(d.hour)}.${two(d.minute)}';
}

enum TxType { income, expense, moveToSavings, moveToMain }

class ExpenseCategory {
  final String name;
  final IconData icon;
  const ExpenseCategory(this.name, this.icon);
}

const expenseCategories = [
  ExpenseCategory('Makan', Icons.restaurant),
  ExpenseCategory('Bensin', Icons.local_gas_station),
  ExpenseCategory('Pulsa & kuota', Icons.smartphone),
  ExpenseCategory('Lainnya', Icons.more_horiz),
];

IconData categoryIcon(String name) {
  for (final c in expenseCategories) {
    if (c.name == name) return c.icon;
  }
  return Icons.more_horiz;
}

class Txn {
  final String id;
  final TxType type;
  final int amount;
  final String title;
  final String category;
  final DateTime date;

  /// Tercatat otomatis dari notifikasi bank.
  final bool auto;
  final String source;

  /// Teks notifikasi asli (hanya untuk transaksi otomatis).
  final String raw;
  final bool edited;

  /// false = transaksi otomatis yang belum diperiksa.
  final bool seen;

  const Txn({
    required this.id,
    required this.type,
    required this.amount,
    required this.title,
    required this.category,
    required this.date,
    this.auto = false,
    this.source = '',
    this.raw = '',
    this.edited = false,
    this.seen = true,
  });

  Txn copyWith({
    TxType? type,
    int? amount,
    String? title,
    String? category,
    bool? edited,
    bool? seen,
  }) =>
      Txn(
        id: id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        title: title ?? this.title,
        category: category ?? this.category,
        date: date,
        auto: auto,
        source: source,
        raw: raw,
        edited: edited ?? this.edited,
        seen: seen ?? this.seen,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'title': title,
        'category': category,
        'date': date.millisecondsSinceEpoch,
        'auto': auto,
        'source': source,
        'raw': raw,
        'edited': edited,
        'seen': seen,
      };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'] as String,
        type: TxType.values.byName(j['type'] as String),
        amount: j['amount'] as int,
        title: j['title'] as String,
        category: j['category'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        auto: (j['auto'] as bool?) ?? false,
        source: (j['source'] as String?) ?? '',
        raw: (j['raw'] as String?) ?? '',
        edited: (j['edited'] as bool?) ?? false,
        seen: (j['seen'] as bool?) ?? true,
      );
}

class FinanceStore extends ChangeNotifier {
  static const _keyTx = 'txns_v1';
  static const _keyHide = 'hide_amounts_v1';
  final List<Txn> _all = [];
  bool hidden = false;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      hidden = prefs.getBool(_keyHide) ?? false;
      final raw = prefs.getString(_keyTx);
      if (raw != null) {
        final data = jsonDecode(raw) as List<dynamic>;
        _all
          ..clear()
          ..addAll(data.map((e) => Txn.fromJson(e as Map<String, dynamic>)));
      }
    } catch (e) {
      debugPrint('Gagal memuat keuangan: $e');
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _keyTx, jsonEncode(_all.map((t) => t.toJson()).toList()));
    } catch (e) {
      debugPrint('Gagal menyimpan keuangan: $e');
    }
  }

  int _sum(TxType t) =>
      _all.where((x) => x.type == t).fold<int>(0, (s, x) => s + x.amount);

  int get totalIncome => _sum(TxType.income);
  int get totalExpense => _sum(TxType.expense);

  /// Tabungan = kantong terpisah, diisi lewat perpindahan saja.
  int get savings => _sum(TxType.moveToSavings) - _sum(TxType.moveToMain);

  /// Total Saldo = saldo utama.
  int get mainBalance => totalIncome - totalExpense - savings;

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  List<Txn> recent(int n) {
    final list = _all.toList()..sort((a, b) => b.date.compareTo(a.date));
    return list.take(n).toList();
  }

  List<Txn> monthItems(int year, int month) {
    final list = _all
        .where((x) => x.date.year == year && x.date.month == month)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  bool hasData(int year, int month) =>
      _all.any((x) => x.date.year == year && x.date.month == month);

  Future<void> add(Txn t) async {
    _all.add(t);
    notifyListeners();
    await _save();
  }

  int get unseenAuto => _all.where((x) => x.auto && !x.seen).length;

  /// Apakah transaksi otomatis dari notifikasi ini sudah tercatat.
  bool hasAuto(DateTime date, String raw) => _all.any((x) =>
      x.auto &&
      x.raw == raw &&
      x.date.millisecondsSinceEpoch == date.millisecondsSinceEpoch);

  Future<void> update(Txn t) async {
    final i = _all.indexWhere((x) => x.id == t.id);
    if (i < 0) return;
    _all[i] = t;
    notifyListeners();
    await _save();
  }

  Future<void> markAllSeen() async {
    for (var i = 0; i < _all.length; i++) {
      if (_all[i].auto && !_all[i].seen) {
        _all[i] = _all[i].copyWith(seen: true);
      }
    }
    notifyListeners();
    await _save();
  }

  Future<void> remove(String id) async {
    _all.removeWhere((x) => x.id == id);
    notifyListeners();
    await _save();
  }

  Future<void> setHidden(bool v) async {
    hidden = v;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHide, v);
    } catch (e) {
      debugPrint('Gagal menyimpan pengaturan: $e');
    }
  }
}

final financeStore = FinanceStore();
