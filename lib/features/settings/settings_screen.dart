import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/app_bar_back_button.dart';
import '../categories/categories_screen.dart';
import '../wallets/wallets_screen.dart';
import 'appearance_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
            child: Text(
              'Umum',
              style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.palette_outlined,
                    color: cs.onSurfaceVariant,
                  ),
                  title: Text('Tampilan', style: tt.titleSmall),
                  subtitle: const Text('Mode tema & warna aplikasi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AppearanceSettingsScreen(),
                    ),
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                ),
                ListTile(
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: cs.onSurfaceVariant,
                  ),
                  title: Text('Dompet', style: tt.titleSmall),
                  subtitle: const Text('Kelola dompet cash, bank, dan lainnya'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WalletsScreen()),
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                ),
                ListTile(
                  leading: Icon(
                    Icons.category_outlined,
                    color: cs.onSurfaceVariant,
                  ),
                  title: Text('Kategori', style: tt.titleSmall),
                  subtitle: const Text(
                    'Kelola kategori pemasukan & pengeluaran',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: cs.onSurfaceVariant),
              title: Text('Tentang', style: tt.titleSmall),
              subtitle: const Text('Lumoney 0.1.0'),
            ),
          ),
        ],
      ),
    );
  }
}
