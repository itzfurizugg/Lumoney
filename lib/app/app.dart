import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/providers.dart';
import '../data/theme_settings_provider.dart';
import '../features/home/home_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/savings/savings_screen.dart';
import '../features/setup/setup_screen.dart';
import '../features/wallets/wallets_screen.dart';
import '../shared/widgets/expressive_press.dart';
import 'theme.dart';

const _navSurface = Color(0xFF1C1C1E);

class LumoneyApp extends ConsumerWidget {
  const LumoneyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final useDynamic = settings.colorMode == AppColorMode.system;
        final lightScheme = useDynamic && lightDynamic != null
            ? AppTheme.expressiveScheme(lightDynamic.primary, Brightness.light)
            : null;
        final darkScheme = useDynamic && darkDynamic != null
            ? AppTheme.expressiveScheme(darkDynamic.primary, Brightness.dark)
            : null;
        return MaterialApp(
          title: 'Lumoney',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(colorScheme: lightScheme),
          darkTheme: AppTheme.dark(colorScheme: darkScheme),
          themeMode: settings.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 300),
          themeAnimationCurve: AppMotion.emphasized,
          home: const SetupGate(),
        );
      },
    );
  }
}

class SetupGate extends ConsumerStatefulWidget {
  const SetupGate({super.key});

  @override
  ConsumerState<SetupGate> createState() => _SetupGateState();
}

class _SetupGateState extends ConsumerState<SetupGate> {
  bool? _setupDone;
  ProviderSubscription<AsyncValue<List<Wallet>>>? _walletSub;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void dispose() {
    _walletSub?.close();
    super.dispose();
  }

  Future<void> _resolve() async {
    final prefs = await SharedPreferences.getInstance();
    final marked = prefs.getBool(SetupScreen.setupDoneKey) ?? false;
    if (marked) {
      if (mounted) setState(() => _setupDone = true);
      return;
    }
    _walletSub = ref.listenManual(walletsProvider, (prev, next) async {
      if (_setupDone != null) return;
      final wallets = next.valueOrNull;
      if (wallets == null) return;
      _walletSub?.close();
      if (wallets.isNotEmpty) {
        final p = await SharedPreferences.getInstance();
        await p.setBool(SetupScreen.setupDoneKey, true);
        if (mounted) setState(() => _setupDone = true);
      } else {
        if (mounted) setState(() => _setupDone = false);
      }
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final done = _setupDone;
    if (done == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return done ? const AppShell() : const SetupScreen();
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _onDestinationSelected(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          TickerMode(
            enabled: _index == 0,
            child: HomeScreen(active: _index == 0),
          ),
          TickerMode(enabled: _index == 1, child: const WalletsScreen()),
          TickerMode(enabled: _index == 2, child: const SavingsScreen()),
          TickerMode(
            enabled: _index == 3,
            child: InsightsScreen(active: _index == 3),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: _FloatingNavBar(
          selectedIndex: _index,
          onSelected: _onDestinationSelected,
        ),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: _navSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: StadiumBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    label: 'Beranda',
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    selected: selectedIndex == 0,
                    onTap: () => onSelected(0),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    label: 'Dompet',
                    icon: Icons.account_balance_wallet_outlined,
                    selectedIcon: Icons.account_balance_wallet_rounded,
                    selected: selectedIndex == 1,
                    onTap: () => onSelected(1),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    label: 'Celengan',
                    icon: Icons.savings_outlined,
                    selectedIcon: Icons.savings_rounded,
                    selected: selectedIndex == 2,
                    onTap: () => onSelected(2),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    label: 'Wawasan',
                    icon: Icons.insights_outlined,
                    selectedIcon: Icons.insights_rounded,
                    selected: selectedIndex == 3,
                    onTap: () => onSelected(3),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final accent = cs.primaryFixed;
    final color = selected ? accent : Colors.white.withValues(alpha: 0.72);
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: SizedBox(
          height: 64,
          child: ExpressivePress(
            pressedScale: 0.94,
            child: InkWell(
              onTap: onTap,
              customBorder: const StadiumBorder(),
              splashColor: accent.withValues(alpha: 0.12),
              highlightColor: accent.withValues(alpha: 0.06),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: selected ? 1 : 0.92,
                      duration: AppMotion.medium,
                      curve: AppMotion.emphasized,
                      child: Icon(
                        selected ? selectedIcon : icon,
                        size: 22,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedDefaultTextStyle(
                      duration: AppMotion.medium,
                      curve: AppMotion.emphasized,
                      style: tt.labelSmall!.copyWith(
                        fontSize: 10.5,
                        height: 1.15,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: color,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, maxLines: 1, softWrap: false),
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
