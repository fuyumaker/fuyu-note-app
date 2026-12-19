import 'dart:async';

import 'package:flutter/material.dart';

import 'notification_service.dart';
import 'schedule_data.dart';
import 'theme.dart';

const _mutedGray = Color(0x59E4F2F6);

void _snack(ScaffoldMessengerState messenger, String text,
    {String? actionLabel, VoidCallback? onAction}) {
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      persist: false,
      duration: const Duration(seconds: 4),
      action: actionLabel == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              textColor: accent,
              onPressed: onAction ?? () {},
            ),
    ),
  );
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final Set<String> _selected = {};
  Timer? _timer;

  bool get _selecting => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    scheduleStore.processOverdue();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      scheduleStore.processOverdue();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _selectAll() {
    final ids = [
      ...scheduleStore.active.map((x) => x.id),
      ...scheduleStore.history.map((x) => x.id),
    ];
    setState(() {
      if (_selected.length == ids.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(ids);
      }
    });
  }

  void _deleteSelected() {
    final ids = _selected.toList();
    setState(() => _selected.clear());
    final removed = scheduleStore.removeMany(ids);
    _snack(
      ScaffoldMessenger.of(context),
      '${removed.length} jadwal dihapus',
      actionLabel: 'Urungkan',
      onAction: () => scheduleStore.restoreMany(removed),
    );
  }

  Future<void> _openSheet([ScheduleItem? item]) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(child: _ScheduleSheet(item: item)),
      ),
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (result == 'saved') {
      _snack(messenger, 'Jadwal tersimpan');
    } else if (result == 'delete' && item != null) {
      final removed = scheduleStore.removeMany([item.id]);
      _snack(
        messenger,
        'Jadwal dihapus',
        actionLabel: 'Urungkan',
        onAction: () => scheduleStore.restoreMany(removed),
      );
    }
  }

  Widget _selectionHeader() {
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
            child: Text('${_selected.length} dipilih',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
          ),
          IconButton(
            tooltip: 'Pilih semua',
            style: IconButton.styleFrom(
                backgroundColor: card, foregroundColor: accent),
            onPressed: _selectAll,
            icon: const Icon(Icons.checklist),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Hapus jadwal terpilih',
            style: IconButton.styleFrom(
                backgroundColor: accent, foregroundColor: onAccent),
            onPressed: _deleteSelected,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  Widget _normalHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          const Text('Jadwal',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _nextCard(ScheduleItem? next) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: accent, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0x2E0B1A22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.play_arrow_rounded,
                size: 28, color: onAccent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: next == null
                ? const Text('Belum ada jadwal berikutnya',
                    style: TextStyle(
                        fontWeight: FontWeight.w500, color: onAccent))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadwal berikutnya · ${relativeFuture(next.at)}',
                        style: const TextStyle(fontSize: 12, color: onAccent),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${next.title} · ${timeText(next.at)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: onAccent),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _row(ScheduleItem x, {required bool isHistory}) {
    final selected = _selected.contains(x.id);
    final selecting = _selecting;

    Widget leading;
    if (selecting) {
      leading = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? accent : Colors.transparent,
          border: Border.all(color: selected ? accent : textFaint, width: 1.5),
        ),
        child: selected
            ? const Icon(Icons.check, size: 15, color: onAccent)
            : null,
      );
    } else if (isHistory) {
      leading = Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: accent),
        child: const Icon(Icons.check, size: 15, color: onAccent),
      );
    } else {
      leading = InkWell(
        customBorder: const CircleBorder(),
        onTap: () async {
          await scheduleStore.complete(x);
          if (mounted) {
            _snack(ScaffoldMessenger.of(context), 'Dipindah ke riwayat');
          }
        },
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: textFaint, width: 1.5),
          ),
        ),
      );
    }

    final sub = isHistory
        ? agoText(x.doneAt ?? x.at)
        : [
            timeText(x.at),
            if (x.repeat != Repeat.none) repeatLabel(x.repeat),
          ].join(' · ');

    final content = Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onLongPress: () => _toggle(x.id),
          onTap: selecting ? () => _toggle(x.id) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        x.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          decoration:
                              isHistory ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(sub,
                          style:
                              const TextStyle(fontSize: 12, color: textMuted)),
                    ],
                  ),
                ),
                if (!selecting && !isHistory) ...[
                  IconButton(
                    tooltip: x.muted
                        ? 'Aktifkan notifikasi'
                        : 'Matikan notifikasi',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      x.muted = !x.muted;
                      await scheduleStore.update(x);
                      if (mounted) {
                        _snack(
                          ScaffoldMessenger.of(context),
                          x.muted
                              ? 'Notifikasi dimatikan, jadwal tetap ada'
                              : 'Notifikasi diaktifkan',
                        );
                      }
                    },
                    icon: Icon(
                      x.muted
                          ? Icons.notifications_off_outlined
                          : Icons.notifications_active_outlined,
                      color: x.muted ? _mutedGray : accent,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Pengaturan jadwal',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openSheet(x),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return isHistory ? Opacity(opacity: 0.5, child: content) : content;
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
                onPressed: () => _openSheet(),
                backgroundColor: accent,
                foregroundColor: onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.add),
              ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: scheduleStore,
            builder: (context, _) {
              final active = scheduleStore.active;
              final history = scheduleStore.history;
              final children = <Widget>[];

              if (!_selecting) {
                children.add(_nextCard(scheduleStore.next));
                children.add(const SizedBox(height: 4));
              }

              String? lastKey;
              for (final x in active) {
                final key = dayLabel(x.at);
                if (key != lastKey) {
                  children.add(Padding(
                    padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
                    child: Text(key,
                        style: const TextStyle(fontSize: 13, color: accent)),
                  ));
                  lastKey = key;
                }
                children.add(_row(x, isHistory: false));
              }

              if (active.isEmpty) {
                children.add(const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text('Belum ada jadwal.',
                        style: TextStyle(color: textMuted)),
                  ),
                ));
              }

              if (history.isNotEmpty) {
                children.add(const Padding(
                  padding: EdgeInsets.fromLTRB(0, 22, 0, 10),
                  child: Row(
                    children: [
                      Icon(Icons.history, size: 18, color: textFaint),
                      SizedBox(width: 8),
                      Text('Riwayat pengingat',
                          style: TextStyle(fontSize: 15)),
                    ],
                  ),
                ));
                for (final x in history) {
                  children.add(_row(x, isHistory: true));
                }
              }

              return Column(
                children: [
                  _selecting ? _selectionHeader() : _normalHeader(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                      children: children,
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

/* ------------------------------ FORM JADWAL ------------------------------ */

class _ScheduleSheet extends StatefulWidget {
  final ScheduleItem? item;
  const _ScheduleSheet({this.item});

  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<_ScheduleSheet> {
  late final TextEditingController _title;
  late DateTime _date;
  late TimeOfDay _time;
  late Repeat _repeat;
  late int _remind;
  String? _error;
  String? _testMsg;

  @override
  void initState() {
    super.initState();
    final x = widget.item;
    final base = x?.at ?? DateTime.now().add(const Duration(hours: 1));
    _title = TextEditingController(text: x?.title ?? '');
    _date = DateTime(base.year, base.month, base.day);
    _time = TimeOfDay(hour: base.hour, minute: x == null ? 0 : base.minute);
    _repeat = x?.repeat ?? Repeat.none;
    _remind = x?.remind ?? 10;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _test() async {
    final title = _title.text.trim().isEmpty ? 'Jadwal baru' : _title.text.trim();
    final ok = await NotificationService.showTest(title);
    if (!mounted) return;
    setState(() => _testMsg = ok
        ? 'Notifikasi contoh dikirim. Cek bagian atas layar dan bilah notifikasi.'
        : 'Notifikasi belum diizinkan. Buka Pengaturan HP > Aplikasi > FUYU APP > Notifikasi, lalu aktifkan.');
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Isi judul dulu');
      return;
    }
    final at = DateTime(
        _date.year, _date.month, _date.day, _time.hour, _time.minute);
    final x = widget.item;
    if (x == null) {
      scheduleStore.add(ScheduleItem(
        id: scheduleStore.newId(),
        title: title,
        at: at,
        repeat: _repeat,
        remind: _remind,
      ));
    } else {
      x.title = title;
      x.at = at;
      x.repeat = _repeat;
      x.remind = _remind;
      scheduleStore.update(x);
    }
    Navigator.of(context).pop('saved');
  }

  Widget _pill(String text, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent : bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 13, color: selected ? onAccent : textMain)),
      ),
    );
  }

  Widget _pickerBox(String label, String value, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: textMuted)),
          const SizedBox(height: 6),
          Material(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(value, style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    editing ? 'Pengaturan jadwal' : 'Jadwal baru',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Judul pengingat',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: _title,
              onChanged: (_) => setState(() => _error = null),
              cursorColor: accent,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Judul jadwal',
                filled: true,
                fillColor: bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _pickerBox('Tanggal', dateText(_date), Icons.calendar_today,
                    _pickDate),
                const SizedBox(width: 10),
                _pickerBox(
                  'Jam',
                  '${_time.hour.toString().padLeft(2, '0')}.${_time.minute.toString().padLeft(2, '0')}',
                  Icons.schedule,
                  _pickTime,
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Ulangi',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in Repeat.values)
                  _pill(repeatLabel(r), _repeat == r,
                      () => setState(() => _repeat = r)),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Ingatkan',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in remindOptions)
                  _pill(m == 0 ? remindLabel(m) : '${remindLabel(m)} sebelum',
                      _remind == m, () => setState(() => _remind = m)),
              ],
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _test,
              icon: const Icon(Icons.notifications_active_outlined, size: 18),
              label: const Text('Coba notifikasi sekarang'),
            ),
            if (_testMsg != null)
              Text(_testMsg!,
                  style: const TextStyle(fontSize: 12, color: textMuted)),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!,
                    style: const TextStyle(fontSize: 13, color: danger)),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (editing) ...[
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: danger,
                      side: const BorderSide(color: danger),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => Navigator.of(context).pop('delete'),
                    child: const Text('Hapus'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _save,
                    child: const Text('Simpan',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
