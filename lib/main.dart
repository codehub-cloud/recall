import 'package:flutter/material.dart';
import 'cards.dart';
import 'curve.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'today.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const RecallGardenApp());
}

class RecallGardenApp extends StatelessWidget {
  const RecallGardenApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Recall Garden',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int idx = 0;

  static const items = [
    ('today', Icons.home_outlined),
    ('cards', Icons.style_outlined),
    ('curve', Icons.show_chart),
    ('settings', Icons.tune),
  ];

  Widget _page() => switch (idx) {
        0 => const TodayScreen(),
        1 => const CardsScreen(),
        2 => const CurveScreen(),
        _ => const SettingsScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 800;
    if (wide) {
      return Scaffold(
        body: Row(children: [
          Container(
            width: 232,
            decoration: BoxDecoration(
              color: P.sand,
              border: Border(right: BorderSide(color: P.outline)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 28, 18, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset('assets/icon.png', width: 52, height: 52),
                  ),
                  const SizedBox(height: 14),
                  Text.rich(TextSpan(style: serif(32), children: [
                    const TextSpan(text: 'recall '),
                    TextSpan(text: 'garden', style: serif(32, color: P.coral, italic: true)),
                  ])),
                  const SizedBox(height: 28),
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: idx == i ? P.coral : Colors.transparent,
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => setState(() => idx = i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(children: [
                              Icon(items[i].$2, size: 20, color: P.navy),
                              const SizedBox(width: 12),
                              Text(items[i].$1.toUpperCase(), style: label(12)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
          Expanded(child: _page()),
        ]),
      );
    }
    return Scaffold(
      body: _page(),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: P.sand,
          border: Border(top: BorderSide(color: P.outline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => idx = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
                          decoration: BoxDecoration(
                            color: idx == i ? P.coral : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Icon(items[i].$2, size: 22, color: P.navy),
                        ),
                        const SizedBox(height: 3),
                        Text(items[i].$1.toUpperCase(), style: label(9.5)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
