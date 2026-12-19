import 'package:flutter/material.dart';

import 'notes_data.dart';
import 'theme.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String okLabel,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: card,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(okLabel, style: const TextStyle(color: danger)),
        ),
      ],
    ),
  );
  return r ?? false;
}

class _Pill extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;
  const _Pill({required this.text, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent : card,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            color: selected ? onAccent : textMain,
          ),
        ),
      ),
    );
  }
}

/* ------------------------------ DAFTAR CATATAN ------------------------------ */

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _search = TextEditingController();
  String _filter = 'Semua';
  final Set<String> _selected = {};

  bool get _selecting => _selected.isNotEmpty;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showUndo(List<String> ids, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        persist: false,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: accent,
          onPressed: () => noteStore.restore(ids),
        ),
      ),
    );
  }

  Future<void> _openEditor([Note? note]) async {
    final trashedId = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: note)),
    );
    if (trashedId != null && mounted) {
      _showUndo([trashedId], 'Dipindah ke sampah');
    }
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _selectAll(List<Note> visible) {
    final ids = visible.map((n) => n.id).toSet();
    setState(() {
      if (_selected.containsAll(ids)) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(ids);
      }
    });
  }

  Future<void> _trashSelected() async {
    final ids = _selected.toList();
    setState(() => _selected.clear());
    await noteStore.moveToTrash(ids);
    if (mounted) _showUndo(ids, '${ids.length} catatan dipindah ke sampah');
  }

  Widget _normalHeader(int trashCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          const Expanded(
            child: Text(
              'Catatan',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
            ),
          ),
          IconButton(
            tooltip: 'Sampah',
            style: IconButton.styleFrom(backgroundColor: card),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TrashScreen()),
            ),
            icon: Badge(
              isLabelVisible: trashCount > 0,
              label: Text('$trashCount'),
              backgroundColor: accent,
              textColor: onAccent,
              child: const Icon(Icons.delete_outline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectionHeader(List<Note> visible) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Batalkan pilihan',
            onPressed: () => setState(() => _selected.clear()),
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Text(
              '${_selected.length} dipilih',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
            ),
          ),
          IconButton(
            tooltip: 'Pilih semua',
            style: IconButton.styleFrom(
                backgroundColor: card, foregroundColor: accent),
            onPressed: () => _selectAll(visible),
            icon: const Icon(Icons.checklist),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Pindahkan ke sampah',
            style: IconButton.styleFrom(
                backgroundColor: accent, foregroundColor: onAccent),
            onPressed: _trashSelected,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(() => _selected.clear());
      },
      child: Scaffold(
        floatingActionButton: _selecting
            ? null
            : FloatingActionButton(
                onPressed: () => _openEditor(),
                backgroundColor: accent,
                foregroundColor: onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.add),
              ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: noteStore,
            builder: (context, _) {
              final query = _search.text.trim().toLowerCase();
              final notes = noteStore.active.where((n) {
                if (_filter != 'Semua' && n.label != _filter) return false;
                if (query.isEmpty) return true;
                return n.title.toLowerCase().contains(query) ||
                    n.body.toLowerCase().contains(query);
              }).toList();
              final trashCount = noteStore.trashed.length;

              return Column(
                children: [
                  _selecting
                      ? _selectionHeader(notes)
                      : _normalHeader(trashCount),
                  if (!_selecting) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        cursorColor: accent,
                        decoration: InputDecoration(
                          hintText: 'Cari catatan',
                          prefixIcon: const Icon(Icons.search, color: accent),
                          filled: true,
                          fillColor: card,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Row(
                        children: [
                          for (final l in ['Semua', ...noteLabels]) ...[
                            _Pill(
                              text: l,
                              selected: _filter == l,
                              onTap: () => setState(() => _filter = l),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ] else
                    const SizedBox(height: 16),
                  Expanded(
                    child: notes.isEmpty
                        ? const Center(
                            child: Text('Belum ada catatan.',
                                style: TextStyle(color: textMuted)),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                            itemCount: notes.length,
                            itemBuilder: (context, i) {
                              final n = notes[i];
                              return _NoteCard(
                                note: n,
                                selecting: _selecting,
                                selected: _selected.contains(n.id),
                                onTap: () => _selecting
                                    ? _toggle(n.id)
                                    : _openEditor(n),
                                onLongPress: () => _toggle(n.id),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final Note note;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _NoteCard({
    required this.note,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final c = noteColors[note.color];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accent : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Material(
            color: c.tint,
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: c.color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            if (selecting) ...[
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected ? accent : Colors.transparent,
                                  border: Border.all(
                                    color: selected ? accent : textFaint,
                                    width: 1.5,
                                  ),
                                ),
                                child: selected
                                    ? const Icon(Icons.check,
                                        size: 15, color: onAccent)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    note.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500),
                                  ),
                                  if (note.body.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      note.body,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 13, color: textMuted),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(note.label,
                                          style: TextStyle(
                                              fontSize: 12, color: c.color)),
                                      Text(formatDate(note.updatedAt),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: textFaint)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* --------------------------------- EDITOR --------------------------------- */

class NoteEditorScreen extends StatefulWidget {
  final Note? note;
  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late int _color;
  late String _label;
  String? _error;

  bool get _isNew => widget.note == null;

  bool get _dirty {
    final n = widget.note;
    if (n == null) {
      return _title.text.trim().isNotEmpty || _body.text.trim().isNotEmpty;
    }
    return _title.text != n.title ||
        _body.text != n.body ||
        _color != n.color ||
        _label != n.label;
  }

  @override
  void initState() {
    super.initState();
    final n = widget.note;
    _title = TextEditingController(text: n?.title ?? '');
    _body = TextEditingController(text: n?.body ?? '');
    _color = n?.color ?? 0;
    _label = n?.label ?? noteLabels.first;
    _title.addListener(_changed);
    _body.addListener(_changed);
  }

  void _changed() => setState(() => _error = null);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<bool> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Isi judul dulu');
      return false;
    }
    final n = widget.note;
    if (n == null) {
      await noteStore.upsert(Note(
        id: noteStore.newId(),
        title: title,
        body: _body.text.trim(),
        label: _label,
        color: _color,
        updatedAt: DateTime.now(),
      ));
    } else {
      n.title = title;
      n.body = _body.text.trim();
      n.label = _label;
      n.color = _color;
      n.updatedAt = DateTime.now();
      await noteStore.upsert(n);
    }
    return true;
  }

  Future<String?> _askLeave() {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: card,
        title: const Text('Simpan perubahan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('discard'),
            child: const Text('Buang', style: TextStyle(color: danger)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('save'),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _trash() async {
    final n = widget.note;
    if (n == null) {
      Navigator.of(context).pop();
      return;
    }
    await noteStore.moveToTrash([n.id]);
    if (mounted) Navigator.of(context).pop(n.id);
  }

  Widget _menuContent(StateSetter setMenu) {
    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Warna',
              style: TextStyle(fontSize: 12, color: textMuted)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < noteColors.length; i++)
                GestureDetector(
                  onTap: () {
                    setState(() => _color = i);
                    setMenu(() {});
                  },
                  child: Container(
                    width: 34,
                    height: 34,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: noteColors[i].color,
                      border: Border.all(
                        color: _color == i ? textMain : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Label',
              style: TextStyle(fontSize: 12, color: textMuted)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final l in noteLabels) ...[
                _Pill(
                  text: l,
                  selected: _label == l,
                  onTap: () {
                    setState(() => _label = l);
                    setMenu(() {});
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.note;
    final stamp =
        n == null ? 'Baru, waktu otomatis' : 'Diubah ${formatDate(n.updatedAt)}';

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final choice = await _askLeave();
        if (!mounted) return;
        if (choice == 'save') {
          final ok = await _save();
          if (ok && mounted) Navigator.of(context).pop();
        } else if (choice == 'discard') {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Text(
                        _isNew ? 'Catatan baru' : 'Edit catatan',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (!_isNew)
                      IconButton(
                        tooltip: 'Pindahkan ke sampah',
                        onPressed: _trash,
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _title,
                              cursorColor: accent,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w500),
                              decoration: const InputDecoration(
                                hintText: 'Judul',
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          PopupMenuButton<int>(
                            tooltip: 'Pengaturan catatan',
                            color: menuBg,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            icon: const Icon(Icons.more_vert),
                            itemBuilder: (context) => [
                              PopupMenuItem<int>(
                                enabled: false,
                                child: StatefulBuilder(
                                  builder: (context, setMenu) =>
                                      _menuContent(setMenu),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 1, color: Color(0xFF2E3540)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: noteColors[_color].color,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(_label,
                              style: const TextStyle(
                                  fontSize: 12, color: textMuted)),
                          const SizedBox(width: 8),
                          const Text('·',
                              style: TextStyle(
                                  fontSize: 12, color: textFaint)),
                          const SizedBox(width: 8),
                          const Icon(Icons.schedule,
                              size: 13, color: textMuted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(stamp,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: TextField(
                      controller: _body,
                      cursorColor: accent,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Tulis sesuatu',
                        filled: true,
                        fillColor: card,
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(_error!,
                          style:
                              const TextStyle(fontSize: 13, color: danger)),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        final ok = await _save();
                        if (ok && mounted) Navigator.of(context).pop();
                      },
                      child: const Text('Simpan',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w500)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* --------------------------------- SAMPAH --------------------------------- */

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: noteStore,
          builder: (context, _) {
            final items = noteStore.trashed;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Expanded(
                        child: Text('Sampah',
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w500)),
                      ),
                      if (items.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            final ok = await confirmDialog(
                              context,
                              title: 'Kosongkan sampah?',
                              message:
                                  'Semua catatan di sampah akan dihapus permanen dan tidak bisa dipulihkan.',
                              okLabel: 'Kosongkan',
                            );
                            if (ok) await noteStore.emptyTrash();
                          },
                          child: const Text('Kosongkan',
                              style: TextStyle(color: danger)),
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Text(
                    'Catatan di sini dihapus permanen setelah 30 hari.',
                    style: TextStyle(fontSize: 12, color: textMuted),
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Text('Sampah kosong.',
                              style: TextStyle(color: textMuted)),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: items.length,
                          itemBuilder: (context, i) =>
                              _TrashCard(note: items[i]),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TrashCard extends StatelessWidget {
  final Note note;
  const _TrashCard({required this.note});

  @override
  Widget build(BuildContext context) {
    final c = noteColors[note.color];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          color: card,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: c.color),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text(
                          'Sisa ${noteStore.daysLeft(note)} hari sebelum dihapus permanen',
                          style: const TextStyle(
                              fontSize: 12, color: textMuted),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: onAccent,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => noteStore.restore([note.id]),
                              child: const Text('Pulihkan',
                                  style: TextStyle(fontSize: 13)),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: danger,
                                side: const BorderSide(color: danger),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                  context,
                                  title: 'Hapus permanen?',
                                  message:
                                      'Catatan ini tidak bisa dipulihkan lagi.',
                                  okLabel: 'Hapus',
                                );
                                if (ok) await noteStore.deleteForever(note.id);
                              },
                              child: const Text('Hapus permanen',
                                  style: TextStyle(fontSize: 13)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
