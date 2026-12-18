import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'finance_data.dart';
import 'schedule_data.dart' show timeText;
import 'theme.dart';

/// Membungkus beranda. Menggeser beranda ke kanan membuka panel riwayat
/// transaksi (hanya untuk dilihat) dengan latar yang memburam.
class HistoryDrawerHost extends StatefulWidget {
  final Widget child;
  const HistoryDrawerHost({super.key, required this.child});

  @override
  State<HistoryDrawerHost> createState() => _HistoryDrawerHostState();
}

class _HistoryDrawerHostState extends State<HistoryDrawerHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, value: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _c.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _onUpdate(DragUpdateDetails d, double width) {
    if (width <= 0) return;
    _c.value = (_c.value + d.delta.dx / width).clamp(0.0, 1.0);
  }

  void _settle(double velocityPx, double width) {
    final v = width <= 0 ? 0.0 : velocityPx / width;
    final bool open;
    if (v > 0.9) {
      open = true;
    } else if (v < -0.9) {
      open = false;
    } else {
      open = _c.value > 0.45;
    }
    _animateTo(open ? 1.0 : 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (d) => _onUpdate(d, width),
          onHorizontalDragEnd: (d) =>
              _settle(d.velocity.pixelsPerSecond.dx, width),
          onHorizontalDragCancel: () => _animateTo(_c.value > 0.45 ? 1.0 : 0.0),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final p = _c.value;
              return PopScope(
                canPop: p <= 0.001,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) _animateTo(0);
                },
                child: Stack(
                  children: [
                    widget.child,
                    if (p > 0.001) ...[
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(
                            sigmaX: p * 14,
                            sigmaY: p * 14,
                          ),
                          child: ColoredBox(
                            color: Color.fromRGBO(0, 0, 0, 0.4 * p),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(-width * (1 - p), 0),
                          child: RepaintBoundary(
                            child: _HistoryPanel(onClose: () => _animateTo(0)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

String _groupLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return '${d.day} ${monthLong[d.month - 1]} ${d.year}';
}

enum _Filter { all, income, expense }

class _HistoryPanel extends StatefulWidget {
  final VoidCallback onClose;
  const _HistoryPanel({required this.onClose});

  @override
  State<_HistoryPanel> createState() => _HistoryPanelState();
}

class _HistoryPanelState extends State<_HistoryPanel> {
  _Filter _filter = _Filter.all;

  Widget _chip(String text, _Filter f) {
    final on = _filter == f;
    return GestureDetector(
      onTap: () => setState(() => _filter = f),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: on ? accent : const Color(0x1AE4F2F6),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: TextStyle(fontSize: 13, color: on ? onAccent : textMain),
        ),
      ),
    );
  }

  Widget _row(Txn t) {
    final isIncome = t.type == TxType.income;
    final color = isIncome ? moneyIn : moneyOut;
    final time = timeText(t.date);
    final sub = t.auto
        ? '${t.source} · $time'
        : (isIncome ? 'Pemasukan · $time' : '${t.category} · $time');
    final sign = isIncome ? '+' : '-';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14E4F2F6), width: 0.5)),
      ),
      child: Row(
        children: [
          Icon(isIncome ? Icons.south_west : Icons.north_east,
              size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 2),
                Text(sub,
                    style: const TextStyle(fontSize: 12, color: textFaint)),
              ],
            ),
          ),
          Text(
            financeStore.hidden
                ? '${sign}Rp ••••'
                : '${sign}Rp ${formatRupiah(t.amount)}',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w500, color: color),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x80121317), Color(0x61121317)],
        ),
      ),
      child: SafeArea(
        child: Material(
          type: MaterialType.transparency,
          child: ListenableBuilder(
            listenable: financeStore,
            builder: (context, _) {
              final all = financeStore.recent(100000).where((t) =>
                  t.type == TxType.income || t.type == TxType.expense);
              final items = all.where((t) {
                if (_filter == _Filter.income) return t.type == TxType.income;
                if (_filter == _Filter.expense) return t.type == TxType.expense;
                return true;
              }).toList();

              final children = <Widget>[];
              String? lastKey;
              for (final t in items) {
                final key = _groupLabel(t.date);
                if (key != lastKey) {
                  children.add(Padding(
                    padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
                    child: Text(key,
                        style: const TextStyle(
                            fontSize: 13, color: textMuted)),
                  ));
                  lastKey = key;
                }
                children.add(_row(t));
              }

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Tutup riwayat',
                          style: IconButton.styleFrom(
                              backgroundColor: const Color(0x1AE4F2F6)),
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Riwayat transaksi',
                              style: TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
                    child: Row(
                      children: [
                        _chip('Semua', _Filter.all),
                        const SizedBox(width: 8),
                        _chip('Pemasukan', _Filter.income),
                        const SizedBox(width: 8),
                        _chip('Pengeluaran', _Filter.expense),
                      ],
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? const Center(
                            child: Text('Belum ada transaksi.',
                                style: TextStyle(color: textMuted)),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                            children: children,
                          ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 8, 18, 14),
                    child: Row(
                      children: [
                        Icon(Icons.visibility_outlined,
                            size: 14, color: textFaint),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Hanya untuk dilihat. Geser ke kiri untuk menutup.',
                            style: TextStyle(fontSize: 12, color: textFaint),
                          ),
                        ),
                      ],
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
