import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/balance_utils.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/app_fade_in.dart';
import 'wallet_detail_screen.dart';
import 'wallet_hero.dart';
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
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final w = wallets[i];
                final bal = walletBalance(w, txs);
                return WalletHero(
                  wallet: w,
                  balance: bal,
                  progress: 0,
                  onTap: () =>
                      Navigator.push(context, WalletDetailScreen.route(w.id)),
                );
                /* ExpressivePress(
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
                ); */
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
}
