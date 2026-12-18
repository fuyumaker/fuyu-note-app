import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'finance_data.dart';
import 'notes_screen.dart' show confirmDialog;
import 'notif_screen.dart';
import 'theme.dart';

String money(int n) => financeStore.hidden ? '••••••' : formatRupiah(n);

class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final formatted = formatRupiah(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

Future<void> _showSheet(BuildContext context, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(child: child),
    ),
  );
}

Future<void> showMoveSheet(BuildContext context) =>
    _showSheet(context, const _MoveSheet());

void _snack(ScaffoldMessengerState messenger, String text) {
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );
}

Widget _amountText(String value,
    {required double rpSize, required double size}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text('Rp',
          style: TextStyle(fontSize: rpSize, fontWeight: FontWeight.w500)),
      const SizedBox(width: 5),
      Text(value,
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w500)),
    ],
  );
}

/* ------------------------------ KARTU SALDO ------------------------------ */

class BalanceCard extends StatelessWidget {
  final VoidCallback? onOpenSaldo;
  final VoidCallback? onOpenHistory;
  const BalanceCard({super.key, this.onOpenSaldo, this.onOpenHistory});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: financeStore,
      builder: (context, _) {
        final hide = financeStore.hidden;
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Material(
            color: accent,
            child: InkWell(
              onTap: onOpenSaldo,
              child: Stack(
              children: [
                const Positioned(
                  right: -18,
                  top: 30,
                  child: Icon(Icons.ac_unit,
                      size: 150, color: Color(0x140B1A22)),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(color: onAccent),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Text('Total Saldo',
                                  style: TextStyle(fontSize: 15)),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: hide
                                  ? 'Tampilkan nominal'
                                  : 'Sembunyikan nominal',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => financeStore.setHidden(!hide),
                              icon: Icon(
                                hide ? Icons.visibility_off : Icons.visibility,
                                color: onAccent,
                                size: 22,
                              ),
                            ),
                            const Spacer(),
                            if (onOpenHistory != null)
                              InkWell(
                                onTap: onOpenHistory,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: accentDark,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('Riwayat',
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500)),
                                      Icon(Icons.chevron_right,
                                          size: 16, color: onAccent),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: _amountText(
                            money(financeStore.mainBalance),
                            rpSize: 18,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(height: 0.5, color: const Color(0x4D0B1A22)),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => showMoveSheet(context),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Text('Tabungan',
                                              style: TextStyle(fontSize: 14)),
                                          Icon(Icons.chevron_right,
                                              size: 16, color: onAccent),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      _amountText(
                                        money(financeStore.savings),
                                        rpSize: 13,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 1),
                                      child: Text('Pengeluaran',
                                          style: TextStyle(fontSize: 14)),
                                    ),
                                    const SizedBox(height: 4),
                                    _amountText(
                                      money(financeStore.totalExpense),
                                      rpSize: 13,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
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
        );
      },
    );
  }
}

/* ------------------------------ BARIS TRANSAKSI ------------------------------ */

class TxnTile extends StatelessWidget {
  final Txn txn;
  const TxnTile({super.key, required this.txn});

  void _open(BuildContext context) {
    if (!txn.seen) financeStore.update(txn.copyWith(seen: true));
    showTxnEditSheet(context, txn);
  }

  Widget _pill(String text, Color fg, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: fg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = txn.type == TxType.income;
    final isExpense = txn.type == TxType.expense;
    final isMove = !isIncome && !isExpense;

    final Color color = isMove ? accent : (isIncome ? moneyIn : moneyOut);
    final Color tint =
        isMove ? moveTint : (isIncome ? moneyInTint : moneyOutTint);
    final IconData icon = isMove
        ? Icons.swap_horiz
        : (isIncome ? Icons.south_west : categoryIcon(txn.category));
    final String title = isMove ? 'Pindah saldo' : txn.title;
    final String sub = isMove
        ? (txn.type == TxType.moveToSavings
            ? 'Saldo utama → Tabungan'
            : 'Tabungan → Saldo utama')
        : (isIncome ? 'Pemasukan' : txn.category);
    final String sign = isMove ? '' : (isIncome ? '+' : '-');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: txn.seen ? Colors.transparent : accent,
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isMove ? null : () => _open(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('$sub · ${formatTxnDate(txn.date)}',
                              style: const TextStyle(
                                  fontSize: 12, color: textFaint)),
                          if (txn.auto)
                            _pill('${txn.source} · otomatis', accent, moveTint),
                          if (txn.edited)
                            _pill('Diedit', textMuted, menuBg),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(
                  financeStore.hidden
                      ? '${sign}Rp ••••'
                      : '${sign}Rp ${formatRupiah(txn.amount)}',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500, color: color),
                ),
                IconButton(
                  tooltip: 'Hapus transaksi',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Hapus transaksi?',
                      message: 'Saldo akan dihitung ulang tanpa transaksi ini.',
                      okLabel: 'Hapus',
                    );
                    if (ok) await financeStore.remove(txn.id);
                  },
                  icon: const Icon(Icons.delete_outline,
                      size: 18, color: textFaint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnseenBanner extends StatelessWidget {
  final int count;
  final String actionLabel;
  final VoidCallback onTap;
  const _UnseenBanner({
    required this.count,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: moveTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count transaksi otomatis baru. Periksa nominalnya.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------ HALAMAN SALDO ------------------------------ */

class SaldoScreen extends StatelessWidget {
  const SaldoScreen({super.key});

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: null,
            tooltip: 'Tambah pengeluaran',
            onPressed: () =>
                _showSheet(context, const _AddSheet(isIncome: false)),
            backgroundColor: card,
            foregroundColor: moneyOut,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: moneyOut, width: 1.5),
            ),
            child: const Icon(Icons.remove),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: null,
            tooltip: 'Tambah pemasukan',
            onPressed: () =>
                _showSheet(context, const _AddSheet(isIncome: true)),
            backgroundColor: accent,
            foregroundColor: onAccent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.add),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: financeStore,
          builder: (context, _) {
            final now = DateTime.now();
            final items = financeStore.monthItems(now.year, now.month);
            final pin = items
                .where((x) => x.type == TxType.income)
                .fold<int>(0, (s, x) => s + x.amount);
            final pout = items
                .where((x) => x.type == TxType.expense)
                .fold<int>(0, (s, x) => s + x.amount);
            final maxV = pin > pout ? pin : pout;
            final recent = financeStore.recent(5);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Expanded(
                      child: Text('Saldo',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w500)),
                    ),
                    IconButton(
                      tooltip: 'Pembaca notifikasi bank',
                      style: IconButton.styleFrom(backgroundColor: card),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const NotifScreen()),
                      ),
                      icon: const Icon(Icons.account_balance_outlined,
                          color: accent),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const BalanceCard(),
                const SizedBox(height: 18),
                if (financeStore.unseenAuto > 0) ...[
                  _UnseenBanner(
                    count: financeStore.unseenAuto,
                    actionLabel: 'Periksa',
                    onTap: () => _openHistory(context),
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ringkasan bulan ini',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 14),
                      _BarRow(
                          label: 'Pemasukan',
                          value: pin,
                          maxValue: maxV,
                          color: moneyIn),
                      const SizedBox(height: 12),
                      _BarRow(
                          label: 'Pengeluaran',
                          value: pout,
                          maxValue: maxV,
                          color: moneyOut),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                InkWell(
                  onTap: () => _openHistory(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: const [
                        Expanded(
                            child:
                                Text('Riwayat', style: TextStyle(fontSize: 16))),
                        Text('Lihat semua',
                            style: TextStyle(fontSize: 13, color: accent)),
                        Icon(Icons.chevron_right, size: 18, color: accent),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text('Belum ada transaksi.',
                          style: TextStyle(color: textMuted)),
                    ),
                  )
                else
                  for (final t in recent) TxnTile(txn: t),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  final String label;
  final int value;
  final int maxValue;
  final Color color;
  const _BarRow({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = maxValue <= 0 ? 0.0 : value / maxValue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 13, color: textMuted)),
            Text(financeStore.hidden ? 'Rp ••••' : 'Rp ${formatRupiah(value)}',
                style: const TextStyle(fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            color: bg,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction.clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ),
        ),
      ],
    );
  }
}

/* ------------------------------ LAYAR RIWAYAT ------------------------------ */

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _shift(int delta) {
    final d = DateTime(_year, _month + delta);
    setState(() {
      _year = d.year;
      _month = d.month;
    });
  }

  Future<void> _pickMonth() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _MonthPicker(year: _year, month: _month),
    );
    if (picked != null) {
      setState(() {
        _year = picked.year;
        _month = picked.month;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final canNext =
        !DateTime(_year, _month + 1).isAfter(DateTime(now.year, now.month));

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: financeStore,
          builder: (context, _) {
            final items = financeStore.monthItems(_year, _month);
            final pin = items
                .where((x) => x.type == TxType.income)
                .fold<int>(0, (s, x) => s + x.amount);
            final pout = items
                .where((x) => x.type == TxType.expense)
                .fold<int>(0, (s, x) => s + x.amount);

            final children = <Widget>[];
            String? lastKey;
            for (final x in items) {
              final key =
                  '${x.date.day} ${monthLong[x.date.month - 1]} ${x.date.year}';
              if (key != lastKey) {
                children.add(Padding(
                  padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
                  child: Text(key,
                      style:
                          const TextStyle(fontSize: 12, color: textMuted)),
                ));
                lastKey = key;
              }
              children.add(TxnTile(txn: x));
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Text('Riwayat',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Bulan sebelumnya',
                        style: IconButton.styleFrom(backgroundColor: card),
                        onPressed: () => _shift(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Material(
                          color: card,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickMonth,
                            child: SizedBox(
                              height: 48,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.calendar_month,
                                      size: 18, color: accent),
                                  const SizedBox(width: 8),
                                  Text('${monthLong[_month - 1]} $_year',
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500)),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.expand_more,
                                      size: 18, color: textMuted),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Bulan berikutnya',
                        style: IconButton.styleFrom(backgroundColor: card),
                        onPressed: canNext ? () => _shift(1) : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryBox(
                            label: 'Pemasukan',
                            value: pin,
                            color: moneyIn,
                            tint: moneyInTint),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SummaryBox(
                            label: 'Pengeluaran',
                            value: pout,
                            color: moneyOut,
                            tint: moneyOutTint),
                      ),
                    ],
                  ),
                ),
                if (financeStore.unseenAuto > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: _UnseenBanner(
                      count: financeStore.unseenAuto,
                      actionLabel: 'Tandai dicek',
                      onTap: financeStore.markAllSeen,
                    ),
                  ),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_long_outlined,
                                  size: 36, color: accent),
                              SizedBox(height: 8),
                              Text('Tidak ada transaksi di bulan ini.',
                                  style: TextStyle(color: textMuted)),
                            ],
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          children: children,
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

class _SummaryBox extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final Color tint;
  const _SummaryBox({
    required this.label,
    required this.value,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: tint, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: textMuted)),
          const SizedBox(height: 4),
          Text(
            financeStore.hidden ? 'Rp ••••' : 'Rp ${formatRupiah(value)}',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w500, color: color),
          ),
        ],
      ),
    );
  }
}

class _MonthPicker extends StatefulWidget {
  final int year;
  final int month;
  const _MonthPicker({required this.year, required this.month});

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.year;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final canNextYear = _year < now.year;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Pilih bulan',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: bg),
                  onPressed: () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('$_year',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500)),
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: bg),
                  onPressed: canNextYear ? () => setState(() => _year++) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.9,
              children: [
                for (var m = 1; m <= 12; m++)
                  _monthCell(context, m, now),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthCell(BuildContext context, int m, DateTime now) {
    final future = DateTime(_year, m).isAfter(DateTime(now.year, now.month));
    final selected = _year == widget.year && m == widget.month;
    final hasData = financeStore.hasData(_year, m);

    return Opacity(
      opacity: future ? 0.35 : 1,
      child: Material(
        color: selected ? accent : bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: future
              ? null
              : () => Navigator.of(context).pop(DateTime(_year, m)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                monthShort[m - 1],
                style: TextStyle(
                    fontSize: 14, color: selected ? onAccent : textMain),
              ),
              if (hasData && !selected)
                Positioned(
                  bottom: 5,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                        color: accent, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ------------------------- FORM PEMASUKAN / PENGELUARAN ------------------------- */

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  const _AmountField({required this.controller, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Text('Rp',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              cursorColor: accent,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
              decoration: const InputDecoration(
                hintText: '0',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const _Choice({
    required this.text,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent : bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: selected ? onAccent : textMain),
              const SizedBox(width: 6),
            ],
            Text(text,
                style: TextStyle(
                    fontSize: 13, color: selected ? onAccent : textMain)),
          ],
        ),
      ),
    );
  }
}

class _AddSheet extends StatefulWidget {
  final bool isIncome;
  const _AddSheet({required this.isIncome});

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _amount = TextEditingController();
  final _text = TextEditingController();
  String? _category;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _text.dispose();
    super.dispose();
  }

  void _fail(String msg) => setState(() => _error = msg);

  void _save() {
    final a = parseAmount(_amount.text);
    final text = _text.text.trim();
    if (a <= 0) return _fail('Isi nominal dulu');

    if (widget.isIncome) {
      if (text.isEmpty) return _fail('Tulis pemasukan ini dari mana');
      financeStore.add(Txn(
        id: financeStore.newId(),
        type: TxType.income,
        amount: a,
        title: text,
        category: '',
        date: DateTime.now(),
      ));
    } else {
      final cat = _category;
      if (cat == null) return _fail('Pilih kategori dulu');
      if (cat == 'Lainnya' && text.isEmpty) {
        return _fail('Tulis keterangannya');
      }
      if (a > financeStore.mainBalance) {
        return _fail('Total Saldo tidak cukup. Pindahkan dari tabungan dulu.');
      }
      financeStore.add(Txn(
        id: financeStore.newId(),
        type: TxType.expense,
        amount: a,
        title: cat == 'Lainnya' ? text : cat,
        category: cat,
        date: DateTime.now(),
      ));
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    _snack(messenger,
        widget.isIncome ? 'Pemasukan tersimpan' : 'Pengeluaran tersimpan');
  }

  @override
  Widget build(BuildContext context) {
    final income = widget.isIncome;
    final needText = income || _category == 'Lainnya';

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
                    income ? 'Tambah pemasukan' : 'Tambah pengeluaran',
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
            const Text('Nominal',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 6),
            _AmountField(
                controller: _amount,
                onChanged: (_) => setState(() => _error = null)),
            const SizedBox(height: 14),
            if (!income) ...[
              const Text('Kategori',
                  style: TextStyle(fontSize: 12, color: textMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in expenseCategories)
                    _Choice(
                      text: c.name,
                      icon: c.icon,
                      selected: _category == c.name,
                      onTap: () => setState(() {
                        _category = c.name;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            if (needText) ...[
              Text(
                income
                    ? 'Dari mana pemasukan ini?'
                    : 'Tulis kategori atau keterangan',
                style: const TextStyle(fontSize: 12, color: textMuted),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _text,
                onChanged: (_) => setState(() => _error = null),
                cursorColor: accent,
                decoration: InputDecoration(
                  hintText: income
                      ? 'Contoh: Gaji, uang saku, hadiah'
                      : 'Contoh: Parkir',
                  filled: true,
                  fillColor: bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!,
                    style: const TextStyle(fontSize: 13, color: danger)),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: income ? accent : moneyOut,
                  foregroundColor: onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _save,
                child: const Text('Simpan',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ------------------------------ POP UP PINDAH SALDO ------------------------------ */

class _MoveSheet extends StatefulWidget {
  const _MoveSheet();

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  bool _toSavings = true;
  final _amount = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int get _avail {
    final v = _toSavings ? financeStore.mainBalance : financeStore.savings;
    return v < 0 ? 0 : v;
  }

  int get _value => parseAmount(_amount.text);

  void _set(int v) {
    final text = v > 0 ? formatRupiah(v) : '';
    setState(() {
      _amount.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      _error = null;
    });
  }

  void _save() {
    final a = _value;
    if (a <= 0) {
      setState(() => _error = 'Isi nominal dulu');
      return;
    }
    if (a > _avail) {
      setState(() => _error = 'Nominal melebihi saldo yang tersedia');
      return;
    }
    financeStore.add(Txn(
      id: financeStore.newId(),
      type: _toSavings ? TxType.moveToSavings : TxType.moveToMain,
      amount: a,
      title: '',
      category: '',
      date: DateTime.now(),
    ));
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    _snack(messenger, 'Saldo dipindahkan');
  }

  Widget _balanceBox(String label, int value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 4),
            Text(financeStore.hidden ? 'Rp ••••' : 'Rp ${formatRupiah(value)}',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _directionButton(bool toSavings, String from, String to) {
    final on = _toSavings == toSavings;
    return Material(
      color: on ? accent : bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() => _toSavings = toSavings);
          _set(0);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(from,
                  style: TextStyle(
                      fontSize: 14, color: on ? onAccent : textMain)),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward,
                  size: 16, color: on ? onAccent : textMain),
              const SizedBox(width: 8),
              Text(to,
                  style: TextStyle(
                      fontSize: 14, color: on ? onAccent : textMain)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avail = _avail;
    final sliderValue = (_value > avail ? avail : _value).toDouble();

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
                const Expanded(
                  child: Text('Pindahkan saldo',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _balanceBox('Saldo utama', financeStore.mainBalance),
                const SizedBox(width: 10),
                _balanceBox('Tabungan', financeStore.savings),
              ],
            ),
            const SizedBox(height: 14),
            _directionButton(true, 'Saldo utama', 'Tabungan'),
            const SizedBox(height: 8),
            _directionButton(false, 'Tabungan', 'Saldo utama'),
            const SizedBox(height: 14),
            const Text('Nominal yang dipindahkan',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 6),
            _AmountField(
              controller: _amount,
              onChanged: (_) => setState(() => _error = null),
            ),
            Slider(
              value: sliderValue,
              min: 0,
              max: avail > 0 ? avail.toDouble() : 1,
              activeColor: accent,
              inactiveColor: bg,
              onChanged: avail > 0 ? (v) => _set(v.round()) : null,
            ),
            Row(
              children: [
                _Choice(
                    text: '25%',
                    selected: false,
                    onTap: () => _set((avail * 0.25).floor())),
                const SizedBox(width: 8),
                _Choice(
                    text: '50%',
                    selected: false,
                    onTap: () => _set((avail * 0.5).floor())),
                const SizedBox(width: 8),
                _Choice(
                    text: 'Semua', selected: false, onTap: () => _set(avail)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tersedia untuk dipindahkan: ${financeStore.hidden ? 'Rp ••••' : 'Rp ${formatRupiah(avail)}'}',
              style: const TextStyle(fontSize: 12, color: textMuted),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: const TextStyle(fontSize: 13, color: danger)),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _save,
                child: const Text('Pindahkan',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/* ------------------------------ FORM EDIT TRANSAKSI ------------------------------ */

Future<void> showTxnEditSheet(BuildContext context, Txn txn) =>
    _showSheet(context, _EditTxnSheet(txn: txn));

class _EditTxnSheet extends StatefulWidget {
  final Txn txn;
  const _EditTxnSheet({required this.txn});

  @override
  State<_EditTxnSheet> createState() => _EditTxnSheetState();
}

class _EditTxnSheetState extends State<_EditTxnSheet> {
  late final TextEditingController _amount;
  late final TextEditingController _title;
  late bool _isIncome;
  late String _category;
  String? _error;

  @override
  void initState() {
    super.initState();
    final t = widget.txn;
    _amount = TextEditingController(text: formatRupiah(t.amount));
    _title = TextEditingController(text: t.title);
    _isIncome = t.type == TxType.income;
    _category = t.category.isEmpty ? 'Lainnya' : t.category;
  }

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final t = widget.txn;
    final a = parseAmount(_amount.text);
    final title = _title.text.trim();
    if (a <= 0) {
      setState(() => _error = 'Isi nominal dulu');
      return;
    }
    if (title.isEmpty) {
      setState(() => _error = 'Isi keterangan dulu');
      return;
    }
    final newType = _isIncome ? TxType.income : TxType.expense;
    final newCat = _isIncome ? '' : _category;
    final changed = a != t.amount ||
        newType != t.type ||
        title != t.title ||
        newCat != t.category;

    financeStore.update(t.copyWith(
      type: newType,
      amount: a,
      title: title,
      category: newCat,
      edited: t.edited || changed,
      seen: true,
    ));
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    _snack(messenger, 'Perubahan disimpan, saldo dihitung ulang');
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus transaksi?',
      message: 'Saldo akan dihitung ulang tanpa transaksi ini.',
      okLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await financeStore.remove(widget.txn.id);
    _snack(messenger, 'Transaksi dihapus');
  }

  Widget _typeButton(String label, bool income) {
    final on = _isIncome == income;
    final Color activeColor = income ? moneyIn : moneyOut;
    return Expanded(
      child: Material(
        color: on ? activeColor : bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() {
            _isIncome = income;
            _error = null;
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 14, color: on ? onAccent : textMain)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.txn;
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
                const Expanded(
                  child: Text('Edit transaksi',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (t.auto && t.raw.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_outlined,
                            size: 14, color: accent),
                        const SizedBox(width: 6),
                        Text('Terbaca otomatis dari notifikasi ${t.source}',
                            style: const TextStyle(
                                fontSize: 12, color: accent)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(t.raw,
                        style: const TextStyle(
                            fontSize: 13, color: textMuted, height: 1.45)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Text('Jenis',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 6),
            Row(
              children: [
                _typeButton('Pemasukan', true),
                const SizedBox(width: 8),
                _typeButton('Pengeluaran', false),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Nominal',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 6),
            _AmountField(
              controller: _amount,
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            if (!_isIncome) ...[
              const Text('Kategori',
                  style: TextStyle(fontSize: 12, color: textMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in expenseCategories)
                    _Choice(
                      text: c.name,
                      icon: c.icon,
                      selected: _category == c.name,
                      onTap: () => setState(() => _category = c.name),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            const Text('Keterangan',
                style: TextStyle(fontSize: 12, color: textMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: _title,
              onChanged: (_) => setState(() => _error = null),
              cursorColor: accent,
              decoration: InputDecoration(
                filled: true,
                fillColor: bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Waktu: ${formatTxnDate(t.date)}',
                style: const TextStyle(fontSize: 12, color: textFaint)),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: const TextStyle(fontSize: 13, color: danger)),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: danger,
                    side: const BorderSide(color: danger),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _delete,
                  child: const Text('Hapus'),
                ),
                const SizedBox(width: 10),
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
