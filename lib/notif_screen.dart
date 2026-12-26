import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'finance_data.dart' show financeStore, formatRupiah, formatTxnDate;
import 'notif_listener.dart';
import 'theme.dart';

class NotifScreen extends StatefulWidget {
  const NotifScreen({super.key});

  @override
  State<NotifScreen> createState() => _NotifScreenState();
}

class _NotifScreenState extends State<NotifScreen>
    with WidgetsBindingObserver {
  bool _enabled = false;
  NotifStatus? _st;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    notifLog.load().then((_) => _refresh());
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final st = await NotifBridge.status();
    await notifLog.pull();
    if (mounted) {
      setState(() {
        _st = st;
        _enabled = st.enabled;
      });
    }
  }

  void _copy(String text, String msg) {
    Clipboard.setData(ClipboardData(text: text));
    final m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  String _format(CapturedNotif n) {
    final p = n.parsed;
    final buf = StringBuffer()
      ..writeln('[SeaBank · ${formatTxnDate(n.time)}]')
      ..writeln('Judul: ${n.title}')
      ..writeln('Isi: ${n.cleanText}');
    if (n.cleanBig.isNotEmpty && n.cleanBig != n.cleanText) {
      buf.writeln('Teks lengkap: ${n.cleanBig}');
    }
    buf.write(p == null
        ? 'Terbaca: belum dikenali'
        : 'Terbaca: ${p.isIncome ? 'Pemasukan' : 'Pengeluaran'} Rp${formatRupiah(p.amount)} · ${p.title}');
    return buf.toString();
  }

  Widget _step(int n, bool done, String title, String desc, String button,
      VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? accent : bg,
            ),
            child: done
                ? const Icon(Icons.check, size: 15, color: onAccent)
                : Text('$n',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 3),
                Text(desc,
                    style: const TextStyle(
                        fontSize: 12, color: textMuted, height: 1.45)),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: done ? bg : accent,
                    foregroundColor: done ? textMain : onAccent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: onTap,
                  child: Text(button, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _notifCard(CapturedNotif n) {
    final p = n.parsed;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: card, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_outlined,
                  size: 16, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text('SeaBank · ${formatTxnDate(n.time)}',
                    style: const TextStyle(fontSize: 12, color: textMuted)),
              ),
              IconButton(
                tooltip: 'Salin teks',
                visualDensity: VisualDensity.compact,
                onPressed: () => _copy(_format(n), 'Teks disalin'),
                icon: const Icon(Icons.copy, size: 18, color: textMuted),
              ),
            ],
          ),
          Text(n.title,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(
              n.cleanText.isNotEmpty ? n.cleanText : n.cleanBig,
              style: const TextStyle(fontSize: 13)),
          if (n.cleanText.isNotEmpty &&
              n.cleanBig.isNotEmpty &&
              n.cleanBig != n.cleanText) ...[
            const SizedBox(height: 6),
            Text('Teks lengkap: ${n.cleanBig}',
                style: const TextStyle(fontSize: 11, color: textFaint)),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: p == null ? bg : (p.isIncome ? moneyInTint : moneyOutTint),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              p == null
                  ? 'Belum dikenali, tidak dicatat'
                  : 'Terbaca: ${p.isIncome ? 'Pemasukan' : 'Pengeluaran'} Rp ${formatRupiah(p.amount)} · ${p.title}',
              style: TextStyle(
                fontSize: 12,
                color: p == null
                    ? textMuted
                    : (p.isIncome ? moneyIn : moneyOut),
              ),
            ),
          ),
          if (p != null) ...[
            const SizedBox(height: 8),
            if (financeStore.hasAuto(n.time, n.fullText))
              const Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: moneyIn),
                  SizedBox(width: 6),
                  Text('Sudah tercatat di saldo',
                      style: TextStyle(fontSize: 12, color: textMuted)),
                ],
              )
            else
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => notifLog.recordNow(n),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Catat sekarang',
                    style: TextStyle(fontSize: 13)),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([notifLog, financeStore]),
          builder: (context, _) {
            final items = notifLog.items;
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
                      child: Text('Pembaca notifikasi',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _enabled ? moneyInTint : moneyOutTint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _enabled
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_rounded,
                        size: 28,
                        color: _enabled ? moneyIn : moneyOut,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _enabled
                                  ? 'Pembaca aktif'
                                  : 'Pembaca belum aktif',
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _enabled
                                  ? 'Notifikasi SeaBank akan tercatat di bawah.'
                                  : 'Selesaikan langkah di bawah dulu.',
                              style: const TextStyle(
                                  fontSize: 12, color: textMuted),
                            ),
                            if (_enabled && _st != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _st!.connected && _st!.connectedAt != null
                                    ? 'Layanan terhubung sejak ${formatTxnDate(_st!.connectedAt!)}'
                                    : 'Layanan belum terhubung',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: _st!.connected ? textMuted : moneyOut),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _st!.lastEvent == null
                                    ? 'Belum pernah menangkap notifikasi'
                                    : 'Terakhir menangkap notifikasi: ${formatTxnDate(_st!.lastEvent!)}',
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: accent,
                                  side: const BorderSide(color: accent),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: () async {
                                  await NotifBridge.rebind();
                                  await Future<void>.delayed(
                                      const Duration(seconds: 2));
                                  await _refresh();
                                },
                                icon: const Icon(Icons.sync, size: 16),
                                label: const Text('Sambungkan ulang',
                                    style: TextStyle(fontSize: 13)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: card, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Langkah penyiapan',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 14),
                      _step(
                        1,
                        _enabled,
                        'Izinkan setelan terbatas',
                        'Wajib untuk aplikasi hasil install APK di Android 13 ke atas. Buka Info aplikasi, tekan ⋮ di pojok kanan atas, lalu pilih Izinkan setelan terbatas.',
                        'Buka Info aplikasi',
                        NotifBridge.openAppInfo,
                      ),
                      _step(
                        2,
                        _enabled,
                        'Aktifkan akses notifikasi',
                        'Cari FUYU APP di daftar, lalu nyalakan. Android menampilkan peringatan, dan itu normal.',
                        'Buka pengaturan akses',
                        NotifBridge.openSettings,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: card, borderRadius: BorderRadius.circular(16)),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Aplikasi yang dipantau',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500)),
                      SizedBox(height: 10),
                      Text('SeaBank ($seaBankPackage)',
                          style: TextStyle(fontSize: 13)),
                      SizedBox(height: 8),
                      Text(
                        'Hanya notifikasi dari aplikasi ini yang disimpan. Notifikasi aplikasi lain diabaikan dan tidak dibaca isinya.',
                        style: TextStyle(
                            fontSize: 12, color: textMuted, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Notifikasi terbaca',
                          style: TextStyle(fontSize: 16)),
                    ),
                    Text('${items.length} tersimpan',
                        style:
                            const TextStyle(fontSize: 12, color: textFaint)),
                  ],
                ),
                const SizedBox(height: 10),
                if (items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: onAccent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _copy(
                              items.map(_format).join('\n\n'),
                              'Semua teks disalin, tinggal tempel ke chat'),
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('Salin semua'),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: notifLog.clear,
                          child: const Text('Hapus daftar',
                              style: TextStyle(color: textMain)),
                        ),
                      ],
                    ),
                  ),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 24, horizontal: 8),
                    child: Text(
                      _enabled
                          ? 'Belum ada notifikasi. Transaksi SeaBank berikutnya akan muncul di sini.'
                          : 'Daftar akan terisi setelah pembaca aktif.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: textMuted, height: 1.5),
                    ),
                  )
                else
                  for (final n in items) _notifCard(n),
              ],
            );
          },
        ),
      ),
    );
  }
}
