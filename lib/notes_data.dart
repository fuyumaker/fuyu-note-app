import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

String formatDate(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.day} ${_months[d.month - 1]} ${d.year}, ${two(d.hour)}.${two(d.minute)}';
}

class Note {
  String id;
  String title;
  String body;
  String label;
  int color;
  DateTime updatedAt;
  DateTime? deletedAt;

  Note({
    required this.id,
    required this.title,
    required this.body,
    required this.label,
    required this.color,
    required this.updatedAt,
    this.deletedAt,
  });

  bool get inTrash => deletedAt != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'label': label,
        'color': color,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'deletedAt': deletedAt?.millisecondsSinceEpoch,
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        label: j['label'] as String,
        color: j['color'] as int,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(j['updatedAt'] as int),
        deletedAt: j['deletedAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(j['deletedAt'] as int),
      );
}

class NoteStore extends ChangeNotifier {
  static const _key = 'notes_v1';
  static const trashDays = 30;
  final List<Note> _all = [];

  List<Note> get active {
    final list = _all.where((n) => !n.inTrash).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  List<Note> get trashed {
    final list = _all.where((n) => n.inTrash).toList();
    list.sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
    return list;
  }

  int daysLeft(Note n) {
    final passed = DateTime.now().difference(n.deletedAt!).inDays;
    final left = trashDays - passed;
    return left < 0 ? 0 : left;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as List<dynamic>;
        _all
          ..clear()
          ..addAll(data.map((e) => Note.fromJson(e as Map<String, dynamic>)));
      }
      final before = _all.length;
      _all.removeWhere((n) =>
          n.inTrash &&
          DateTime.now().difference(n.deletedAt!).inDays >= trashDays);
      if (_all.length != before) {
        await _save();
      }
    } catch (e) {
      debugPrint('Gagal memuat catatan: $e');
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_all.map((n) => n.toJson()).toList());
      await prefs.setString(_key, raw);
    } catch (e) {
      debugPrint('Gagal menyimpan catatan: $e');
    }
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> upsert(Note note) async {
    final i = _all.indexWhere((n) => n.id == note.id);
    if (i < 0) {
      _all.add(note);
    } else {
      _all[i] = note;
    }
    notifyListeners();
    await _save();
  }

  Future<void> moveToTrash(List<String> ids) async {
    final now = DateTime.now();
    for (final n in _all) {
      if (ids.contains(n.id)) n.deletedAt = now;
    }
    notifyListeners();
    await _save();
  }

  Future<void> restore(List<String> ids) async {
    for (final n in _all) {
      if (ids.contains(n.id)) n.deletedAt = null;
    }
    notifyListeners();
    await _save();
  }

  Future<void> deleteForever(String id) async {
    _all.removeWhere((n) => n.id == id);
    notifyListeners();
    await _save();
  }

  Future<void> emptyTrash() async {
    _all.removeWhere((n) => n.inTrash);
    notifyListeners();
    await _save();
  }
}

final noteStore = NoteStore();
