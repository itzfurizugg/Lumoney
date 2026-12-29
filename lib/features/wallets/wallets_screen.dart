import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/balance_utils.dart';
import '../../core/utils/currency_format.dart';
import '../../data/providers.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/app_fade_in.dart';
import '../../shared/widgets/expressive_press.dart';
import 'wallet_detail_screen.dart';
import 'wallet_form_screen.dart';

class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletsProvider);
    final txs = ref.watch(transactionsProvider).valueOrNull ?? [];
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canPop ? const AppBarBackButton() : null,
        leadingWidth: canPop ? 60 : null,
        title: const Text('Dompet'),
      ),
      body: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (wallets) {
          if (wallets.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(
                          AppShapes.extraLarge,
                        ),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 32,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada dompet. Tap + untuk menambah.',
                      textAlign: TextAlign.center,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return AppFadeIn(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: wallets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final w = wallets[i];
                final bal = walletBalance(w, txs);
                final color = Color(w.color);
                final onColor =
                    ThemeData.estimateBrightnessForColor(color) ==
                        Brightness.dark
                    ? Colors.white
                    : const Color(0xFF171717);
                return ExpressivePress(
                  pressedScale: 0.98,
                  child: Card(
                    margin: EdgeInsets.zero,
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
                      contentPadding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(AppShapes.large),
                        ),
                        child: Icon(
                          AppIcons.resolve(w.icon),
                          color: onColor,
                          size: 22,
                        ),
                      ),
                      title: Text(w.name, style: tt.titleMedium),
                      subtitle: Text(
                        CurrencyFormat.idr(bal),
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Hapus dompet',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () =>
                            _handleAction(context, ref, 'delete', w),
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WalletDetailScreen(walletId: w.id),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: canPop ? 0 : 88),
        child: FloatingActionButton(
          tooltip: 'Tambah dompet',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WalletFormScreen()),
          ),
          child: const Icon(Icons.add_rounded),
        ),
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    String action,
    dynamic wallet,
  ) async {
    final repo = WalletRepository(ref.read(databaseProvider));
    if (action == 'delete') {
      final ok = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (ctx) {
          final cs = Theme.of(ctx).colorScheme;
          final tt = Theme.of(ctx).textTheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Hapus dompet?', style: tt.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Dompet yang dihapus tidak bisa dikembalikan. Transaksi terkait bisa terpengaruh.',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Hapus'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
      if (ok == true) await repo.deleteWallet(wallet.id as String);
    }
  }
}
