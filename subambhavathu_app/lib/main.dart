import 'package:flutter/material.dart';
import 'screens.dart';
import 'theme.dart';

void main() => runApp(const SubambhavathuApp());

class SubambhavathuApp extends StatelessWidget {
  const SubambhavathuApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Subambhavathu',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const SplashGate(),
      );
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool ready = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => ready = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        child: ready
            ? const Shell(key: ValueKey('shell'))
            : const Scaffold(
                key: ValueKey('splash'),
                backgroundColor: AppColors.purple,
                body: Center(
                    child: Image(
                        image: AssetImage('assets/images/splash.png'),
                        fit: BoxFit.contain)),
              ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  void goTab(int i) => setState(() => index = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(goTab: goTab),
      const ServicesScreen(),
      enquiryForm(heading: 'Enquire Now'),
      const PurohitsScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/images/icon.png', height: 34)),
          const SizedBox(width: 10),
          const Text('Subambhavathu'),
        ]),
      ),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: Container(
        color: AppColors.purple,
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(children: [
              _item(0, Icons.home, 'Home'),
              _item(1, Icons.auto_awesome, 'Services'),
              Expanded(
                child: GestureDetector(
                  onTap: () => goTab(2),
                  child: Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.gold,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.add,
                          color: AppColors.purple, size: 30),
                    ),
                  ),
                ),
              ),
              _item(3, Icons.people, 'Purohits'),
              _item(4, Icons.menu, 'More'),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData icon, String label) {
    final on = index == i;
    final color = on ? AppColors.gold : Colors.white70;
    return Expanded(
      child: InkWell(
        onTap: () => goTab(i),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(color: color, fontSize: 11.5)),
        ]),
      ),
    );
  }
}
