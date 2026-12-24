import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'harvest_data.dart';
import 'notes_screen.dart' show confirmDialog;
import 'notif_listener.dart';
import 'schedule_data.dart' show timeText;
import 'theme.dart';

Color statusColor(HarvestStatus s) {
  switch (s) {
    case HarvestStatus.running:
      return moneyIn;
    case HarvestStatus.finished:
      return statusFinished;
    case HarvestStatus.stopped:
      return moneyOut;
  }
}

class ProviderScreen extends StatefulWidget {
  const ProviderScreen({super.key});

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen> {
  bool _enabled = true;
  bool _prevExpanded = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final en = await NotifBridge.isEnabled();
    await notifLog.pull();
    if (mounted) setState(() => _enabled = en);
  }

  Future<void> _confirmReset() async {
    final ok = await confirmDialog(
      context,
      title: 'Reset history',
      message: 'Anda yakin ingin menghapus semua history?',
      okLabel: 'Oke',
    );
    if (!ok || !mounted) return;
    await harvestStore.clearAll();
    if (!mounted) return;
    setState(() => _prevExpanded = false);
    final m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      const SnackBar(
        content: Text('Semua history dihapus'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    final m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      const SnackBar(
        content: Text('Teks disalin'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _countChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: moveTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12, color: accent)),
    );
  }

  Widget _previousSection(List<HarvestEntry> previous) {
    final oldest = previous.last;
    final newest = previous.first;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _prevExpanded = !_prevExpanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Row(
                  children: [
                    const Icon(Icons.history, size: 22, color: textMuted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Riwayat sebelumnya',
                              style: TextStyle(fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(
                            '${previous.length} notifikasi · ${formatStamp(oldest.time)} – ${timeText(newest.time)}',
                            style: const TextStyle(
                                fontSize: 12, color: textFaint),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _prevExpanded ? Icons.expand_less : Icons.expand_more,
                      color: textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _prevExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                    child: Column(
                      children: [
                        const Divider(height: 1, color: Color(0xFF2E3540)),
                        for (var i = 0; i < previous.length; i++)
                          _CompactRow(
                            entry: previous[i],
                            last: i == previous.length - 1,
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: harvestStore,
          builder: (context, _) {
            final current = harvestStore.current;
            final previous = harvestStore.previous;
            final seen = harvestStore.lastSeenAt;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Expanded(
                      child: Text('Provider',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w500)),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: danger),
                      onPressed:
                          harvestStore.entries.isEmpty ? null : _confirmReset,
                      icon: const Icon(Icons.restart_alt, size: 20),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (!_enabled)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                    decoration: BoxDecoration(
                      color: moneyOutTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 20, color: moneyOut),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Akses notifikasi belum aktif, jadi riwayat tidak bisa terisi.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: NotifBridge.openSettings,
                          child: const Text('Aktifkan'),
                        ),
                      ],
                    ),
                  ),
                if (current.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40, horizontal: 12),
                    child: Text(
                      'Belum ada riwayat. Notifikasi Auto Harvest dari Discord akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textMuted, height: 1.5),
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                    child: Row(
                      children: [
                        const Text('Siklus saat ini',
                            style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        _countChip(
                            '${current.length}/${HarvestStore.cycleSize}'),
                      ],
                    ),
                  ),
                  for (final e in current) _HarvestCard(entry: e),
                  if (previous.isNotEmpty) _previousSection(previous),
                ],
                if (seen != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi harvest terakhir diterima: ${formatStamp(seen)}',
                          style:
                              const TextStyle(fontSize: 12, color: textMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          harvestStore.lastResult,
                          style:
                              const TextStyle(fontSize: 12, color: textFaint),
                        ),
                        if (harvestStore.lastResult.startsWith('Dilewati'))
                          TextButton.icon(
                            onPressed: () => _copy(harvestStore.lastRaw),
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Salin teks terakhir'),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Baris ringkas untuk siklus sebelumnya.
class _CompactRow extends StatelessWidget {
  final HarvestEntry entry;
  final bool last;
  const _CompactRow({required this.entry, required this.last});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final color = statusColor(e.status);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: Color(0x14E4F2F6), width: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(statusLabel(e.status),
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: color)),
                    const SizedBox(width: 8),
                    Text('Harvested ${e.harvested ?? '—'}',
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Runtime ${formatRuntime(e.runtimeSec)}',
                    style: const TextStyle(fontSize: 11, color: textFaint)),
              ],
            ),
          ),
          Text(
            formatStamp(e.time),
            style: const TextStyle(
                fontFamily: 'monospace', fontSize: 11, color: textMuted),
          ),
        ],
      ),
    );
  }
}

class _HarvestCard extends StatelessWidget {
  final HarvestEntry entry;
  const _HarvestCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final color = statusColor(e.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: const Color(0x33E4F2F6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: moveTint,
                        ),
                        child: const Icon(Icons.campaign_outlined,
                            size: 20, color: accent),
                      ),
                      const SizedBox(width: 10),
                      const Text('Harvest History',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('APP',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: onAccent)),
                      ),
                      const Spacer(),
                      Text(timeText(e.time),
                          style:
                              const TextStyle(fontSize: 12, color: textFaint)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Auto Harvest Provider',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  const Text('User :', style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('👑', style: TextStyle(fontSize: 15)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: moveTint,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('@FUYU',
                            style: TextStyle(fontSize: 14, color: accent)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Status :', style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        statusLabel(e.status),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Target :', style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  const Row(
                    children: [
                      Icon(Icons.science_outlined, size: 18, color: accent),
                      SizedBox(width: 6),
                      Text('Science Farm', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '(Harvested: ${e.harvested ?? '—'})',
                    style: const TextStyle(fontSize: 14, color: textMuted),
                  ),
                  const SizedBox(height: 10),
                  const Text('Runtime :', style: TextStyle(fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 18, color: textMuted),
                      const SizedBox(width: 6),
                      Text(formatRuntime(e.runtimeSec),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF2E3540)),
                    ),
                    child: Text(
                      formatStamp(e.time),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 15,
                        color: moneyIn,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
