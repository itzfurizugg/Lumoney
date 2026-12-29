import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/theme_settings_provider.dart';
import '../../core/utils/currency_format.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/ledger.dart';
import '../categories/categories_screen.dart';
import '../wallets/wallets_screen.dart';
import 'appearance_settings_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarBackButton(),
        leadingWidth: 60,
        title: const Text('Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: LedgerSectionTitle('Umum'),
          ),
          Card(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
              side: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: const _SettingsIcon(icon: Icons.palette_outlined),
                  title: Text('Tampilan', style: tt.titleSmall),
                  subtitle: const Text('Mode tema & warna aplikasi'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AppearanceSettingsScreen(),
                    ),
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: const _SettingsIcon(icon: Icons.payments_outlined),
                  title: Text('Format mata uang', style: tt.titleSmall),
                  subtitle: Text(
                    ref.watch(themeSettingsProvider).currencyStyle.label,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showCurrencyPicker(context, ref),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: const _SettingsIcon(
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                  title: Text('Dompet', style: tt.titleSmall),
                  subtitle: const Text('Kelola dompet cash, bank, dan lainnya'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WalletsScreen()),
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: const _SettingsIcon(icon: Icons.category_outlined),
                  title: Text('Kategori', style: tt.titleSmall),
                  subtitle: const Text(
                    'Kelola kategori pemasukan & pengeluaran',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                  ),
                ),
              ],
            ),
          ),
          Card(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
              side: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: const _SettingsIcon(icon: Icons.info_outline_rounded),
              title: Text('Tentang', style: tt.titleSmall),
              subtitle: const Text('Lumoney 0.1.0'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCurrencyPicker(BuildContext context, WidgetRef ref) async {
    final current = ref.read(themeSettingsProvider).currencyStyle;
    final selected = await showModalBottomSheet<CurrencyStyle>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Format mata uang')),
            for (final style in CurrencyStyle.values)
              ListTile(
                leading: Icon(
                  style == current
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: style == current
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                title: Text(style.label),
                subtitle: Text('${style.symbol} 1.000'),
                onTap: () => Navigator.pop(context, style),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(themeSettingsProvider.notifier).setCurrencyStyle(selected);
    }
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(AppShapes.medium),
      ),
      child: Icon(
        icon,
        color: Theme.of(context).brightness == Brightness.dark
            ? cs.secondary
            : cs.primary,
        size: 21,
      ),
    );
  }
}
