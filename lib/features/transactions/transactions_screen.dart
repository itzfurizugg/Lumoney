import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/balance_utils.dart';
import '../../core/utils/currency_format.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_fade_in.dart';
import 'transaction_form_screen.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Dompet anda')),
      body: txAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (transactions) {
          final tt = Theme.of(context).textTheme;
          final cs = Theme.of(context).colorScheme;

          return AppFadeIn(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                ),
                ...wallets.map((w) {
                  final bal = walletBalance(w, transactions);
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: CircleAvatar(
                        backgroundColor: Color(w.color),
                        child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 20),
                      ),
                      title: Text(w.name, style: tt.titleSmall),
                      trailing: Text(
                        CurrencyFormat.idr(bal),
                        style: tt.titleSmall?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => TransactionFormScreen.show(context),
        child: const Icon(Icons.add),
      ),
    );
  }

}
