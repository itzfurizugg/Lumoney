import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../data/providers.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/ledger.dart';
import '../wallets/wallet_form_screen.dart';

class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  static const setupDoneKey = 'setup_done';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletsProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: walletsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (wallets) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(AppShapes.extraLarge),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 38,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Siapkan dompet pertama', style: tt.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  'Tambahkan cash, bank, atau e-wallet untuk mulai mencatat keuangan.',
                  style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ActionChip(
                      avatar: Icon(
                        AppIcons.resolve('cash'),
                        size: 18,
                        color: const Color(0xFF2E7D32),
                      ),
                      label: const Text('Cash'),
                      onPressed: () => _quickAdd(
                        context,
                        ref,
                        name: 'Cash',
                        icon: 'cash',
                        color: 0xFF2E7D32,
                      ),
                    ),
                    ActionChip(
                      avatar: Icon(
                        AppIcons.resolve('bank'),
                        size: 18,
                        color: const Color(0xFF1565C0),
                      ),
                      label: const Text('Bank'),
                      onPressed: () => _quickAdd(
                        context,
                        ref,
                        name: 'Bank',
                        icon: 'bank',
                        color: 0xFF1565C0,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Kustom'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const WalletFormScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const LedgerSectionTitle('Dompet kamu'),
                const SizedBox(height: 10),
                if (wallets.isEmpty)
                  Card(
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppShapes.largeIncreased,
                      ),
                      side: BorderSide(
                        color: cs.outlineVariant.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Belum ada dompet. Tambahkan minimal satu dompet untuk mulai.',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  ...wallets.map((w) {
                    final color = Color(w.color);
                    final onColor =
                        ThemeData.estimateBrightnessForColor(color) ==
                            Brightness.dark
                        ? Colors.white
                        : const Color(0xFF171717);
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppShapes.largeIncreased,
                        ),
                        side: BorderSide(
                          color: cs.outlineVariant.withValues(alpha: 0.45),
                        ),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(
                              AppShapes.medium,
                            ),
                          ),
                          child: Icon(
                            AppIcons.resolve(w.icon),
                            color: onColor,
                            size: 21,
                          ),
                        ),
                        title: Text(w.name, style: tt.titleSmall),
                        subtitle: Text(
                          'Saldo awal: ${CurrencyFormat.idr(w.initialBalance)}',
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: wallets.isEmpty ? null : () => _finish(context),
                  child: const Text('Mulai'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _quickAdd(
    BuildContext context,
    WidgetRef ref, {
    required String name,
    required String icon,
    required int color,
  }) async {
    final existing = ref.read(walletsProvider).valueOrNull ?? [];
    if (existing.any((w) => w.name.toLowerCase() == name.toLowerCase())) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Dompet $name sudah ada')));
      return;
    }
    await WalletRepository(ref.read(databaseProvider))
        .create(name: name, icon: icon, color: color, initialBalance: 0);
  }

  Future<void> _finish(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(setupDoneKey, true);
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppShell()),
      (_) => false,
    );
  }
}
