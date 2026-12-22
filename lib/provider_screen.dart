import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'harvest_data.dart';
import 'notif_listener.dart';
import 'schedule_data.dart' show timeText;
import 'theme.dart';

class ProviderScreen extends StatefulWidget {
  const ProviderScreen({super.key});

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen> {
  bool _enabled = true;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: harvestStore,
          builder: (context, _) {
            final items = harvestStore.entries;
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
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Text(
                    '20 notifikasi terakhir. Yang lebih lama terhapus otomatis.',
                    style: TextStyle(fontSize: 12, color: textMuted),
                  ),
                ),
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
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40, horizontal: 12),
                    child: Text(
                      'Belum ada riwayat. Notifikasi Auto Harvest dari Discord akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: textMuted, height: 1.5),
                    ),
                  )
                else
                  for (final e in items) _HarvestCard(entry: e),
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

class _HarvestCard extends StatelessWidget {
  final HarvestEntry entry;
  const _HarvestCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final statusColor = e.running ? moneyIn : moneyOut;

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
                          color: statusColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        e.running ? 'Running' : 'Stopped',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: statusColor),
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
