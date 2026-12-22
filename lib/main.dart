import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'finance_data.dart';
import 'finance_screens.dart';
import 'frost_background.dart';
import 'harvest_data.dart';
import 'history_drawer.dart';
import 'intro_screen.dart';
import 'notes_data.dart';
import 'notes_screen.dart';
import 'notif_listener.dart';
import 'provider_screen.dart';
import 'notification_service.dart';
import 'schedule_data.dart';
import 'schedule_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await noteStore.load();
  await financeStore.load();
  await scheduleStore.load();
  await harvestStore.load();
  await NotificationService.init();
  NotifImporter.start();
  runApp(const RareOwlApp());
}

class RareOwlApp extends StatelessWidget {
  const RareOwlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FUYU APP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(primary: accent),
        textTheme: GoogleFonts.lexendTextTheme(ThemeData.dark().textTheme)
            .apply(bodyColor: textMain, displayColor: textMain),
        useMaterial3: true,
        snackBarTheme: SnackBarThemeData(
          backgroundColor: menuBg,
          contentTextStyle: const TextStyle(color: textMain, fontSize: 14),
          actionTextColor: accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const IntroGate(child: HomePage()),
    );
  }
}

class MenuItem {
  final String label;
  final IconData icon;
  const MenuItem(this.label, this.icon);
}

const menus = [
  MenuItem('Catatan', Icons.sticky_note_2_outlined),
  MenuItem('Jadwal', Icons.event_note_outlined),
  MenuItem('Provider', Icons.agriculture_outlined),
  MenuItem('Pengaturan', Icons.settings_outlined),
];

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void _open(BuildContext context, String name) {
    if (name == 'Catatan') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const NotesScreen()),
      );
      return;
    }
    if (name == 'Provider') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ProviderScreen()),
      );
      return;
    }
    if (name == 'Jadwal' || name == 'Jadwal berikutnya') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ScheduleScreen()),
      );
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$name: segera hadir')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HistoryDrawerHost(
        child: Stack(
          children: [
            const Positioned.fill(child: FrostBackground(strength: 0.85)),
            SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: introFinished,
                builder: (context, done, child) =>
                    Opacity(opacity: done ? 1.0 : 0.0, child: child),
                child: Image.asset(
                  'assets/logo.png',
                  height: 150,
                  errorBuilder: (context, error, stack) => const Text(
                    'FUYU APP',
                    style: TextStyle(
                        color: accent,
                        fontSize: 26,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Hello, fuyu',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            ListenableBuilder(
              listenable: scheduleStore,
              builder: (context, _) {
                final next = scheduleStore.next;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _open(context, 'Jadwal berikutnya'),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: accent, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                              color: const Color(0x2E0B1A22),
                              borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.play_arrow_rounded,
                              size: 30, color: onAccent),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: next == null
                              ? const Text('Belum ada jadwal berikutnya',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: onAccent))
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Jadwal berikutnya · ${relativeFuture(next.at)}',
                                      style: const TextStyle(
                                          fontSize: 12, color: onAccent),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${next.title} · ${timeText(next.at)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          color: onAccent),
                                    ),
                                  ],
                                ),
                        ),
                        const Icon(Icons.chevron_right, color: onAccent),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            const Text('Main Menu', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.2,
              children: [
                for (final m in menus)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _open(context, m.label),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                          color: card, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Icon(m.icon, color: accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(m.label,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            BalanceCard(
              onOpenSaldo: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SaldoScreen()),
              ),
              onOpenHistory: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
            ),
            const SizedBox(height: 28),
            const Text('Announcement', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            Container(
              height: 140,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: card, borderRadius: BorderRadius.circular(16)),
              child: const Text('Ringkasan hari ini akan muncul di sini.',
                  style: TextStyle(color: Colors.white70)),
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
