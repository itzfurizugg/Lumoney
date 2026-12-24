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
import '../features/transactions/transaction_form_screen.dart';
import '../features/voice/voice_input_screen.dart';
import '../features/wallets/wallets_screen.dart';
import 'theme.dart';

class LumoneyApp extends ConsumerWidget {
  const LumoneyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final useDynamic = settings.colorMode == AppColorMode.system;
        return MaterialApp(
          title: 'Lumoney',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(colorScheme: useDynamic ? lightDynamic : null),
          darkTheme: AppTheme.dark(
            colorScheme: useDynamic ? darkDynamic : null,
          ),
          themeMode: settings.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 300),
          themeAnimationCurve: Curves.easeOutCubic,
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

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  bool _addOpen = false;
  late final AnimationController _menuController;

  @override
  void initState() {
    super.initState();
    _menuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _menuController.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (index == _index) {
      _closeAdd();
      return;
    }
    HapticFeedback.selectionClick();
    _closeAdd();
    setState(() => _index = index);
  }

  void _toggleAdd() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_addOpen) {
      _closeAdd();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _addOpen = true);
    _menuController.forward();
  }

  void _closeAdd() {
    if (!_addOpen) return;
    setState(() => _addOpen = false);
    _menuController.reverse();
  }

  void _openTransactionForm(String type) {
    _closeAdd();
    TransactionFormScreen.show(context, initialType: type);
  }

  Future<void> _openVoiceInput() async {
    _closeAdd();
    HapticFeedback.heavyImpact();
    await VoiceInputScreen.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final safeBottom = bottomInset > 12 ? bottomInset : 12.0;
    const navBarHeight = 74.0;
    final navTotal = safeBottom + navBarHeight;

    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: _index,
            children: [
              TickerMode(enabled: _index == 0, child: const HomeScreen()),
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
            minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: _FloatingNavBar(
              selectedIndex: _index,
              onSelected: _onDestinationSelected,
              addOpen: _addOpen,
              onAddTap: _toggleAdd,
              onAddLongPress: _openVoiceInput,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: navTotal,
          child: AnimatedBuilder(
            animation: _menuController,
            builder: (context, _) {
              final value = _menuController.value;
              if (value <= 0.001) return const SizedBox.shrink();
              return IgnorePointer(
                ignoring: !_addOpen,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _closeAdd,
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.24 * value),
                  ),
                ),
              );
            },
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: navTotal + 4,
          child: IgnorePointer(
            ignoring: !_addOpen,
            child: AnimatedBuilder(
              animation: _menuController,
              builder: (context, _) {
                final progress = _menuController.value;
                if (progress <= 0.001 && !_addOpen) {
                  return const SizedBox.shrink();
                }
                const actions = <({String label, IconData icon, String type})>[
                  (
                    label: 'Dana Masuk',
                    icon: Icons.south_west_rounded,
                    type: 'income',
                  ),
                  (
                    label: 'Dana Keluar',
                    icon: Icons.north_east_rounded,
                    type: 'expense',
                  ),
                  (
                    label: 'Transfer',
                    icon: Icons.swap_horiz_rounded,
                    type: 'transfer',
                  ),
                ];
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final action = actions[i];
                          final begin = (actions.length - 1 - i) * 0.08;
                          final interval = Interval(
                            begin,
                            begin + 0.72,
                            curve: Curves.easeOutCubic,
                          );
                          final t = interval.transform(
                            progress.clamp(0.0, 1.0),
                          );
                          return Transform.translate(
                            offset: Offset(0, 16 * (1 - t)),
                            child: Opacity(
                              opacity: t.clamp(0.0, 1.0),
                              child: _QuickAddAction(
                                label: action.label,
                                icon: action.icon,
                                onTap: () => _openTransactionForm(action.type),
                              ),
                            ),
                          );
                        },
                      ),
                      if (i < actions.length - 1) const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                    _QuickAddHint(progress: progress),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAddAction extends StatelessWidget {
  const _QuickAddAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: cs.surfaceContainerHigh,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: cs.onSurfaceVariant, size: 19),
              const SizedBox(width: 10),
              Text(label, style: tt.labelLarge?.copyWith(color: cs.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAddHint extends StatelessWidget {
  const _QuickAddHint({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final t = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    return Opacity(
      opacity: t,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
        ),
        child: Text(
          'Tahan + untuk input suara',
          style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.addOpen,
    required this.onAddTap,
    required this.onAddLongPress,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool addOpen;
  final VoidCallback onAddTap;
  final VoidCallback onAddLongPress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 74,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Container(
                height: 68,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  color: cs.surfaceContainerHigh,
                  border: Border.all(
                    color: cs.onSurface.withValues(alpha: 0.08),
                  ),
                ),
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
                    const SizedBox(width: 78),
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
          Positioned(
            bottom: 5,
            child: _AddFab(
              open: addOpen,
              onTap: onAddTap,
              onLongPress: onAddLongPress,
            ),
          ),
        ],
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
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: cs.primary.withValues(alpha: 0.08),
        highlightColor: cs.primary.withValues(alpha: 0.05),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: 44,
              height: 29,
              decoration: BoxDecoration(
                color: selected ? cs.secondaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                selected ? selectedIcon : icon,
                size: 21,
                color: selected ? cs.onSecondaryContainer : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              style: tt.labelSmall!.copyWith(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? cs.onSurface : cs.onSurfaceVariant,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddFab extends StatefulWidget {
  const _AddFab({
    required this.open,
    required this.onTap,
    required this.onLongPress,
  });

  final bool open;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<_AddFab> createState() => _AddFabState();
}

class _AddFabState extends State<_AddFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Tambah transaksi. Tekan lama untuk input suara',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: cs.primary,
            ),
            child: AnimatedRotation(
              turns: widget.open ? 0.125 : 0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: Icon(Icons.add_rounded, color: cs.onPrimary, size: 30),
            ),
          ),
        ),
      ),
    );
  }
}
