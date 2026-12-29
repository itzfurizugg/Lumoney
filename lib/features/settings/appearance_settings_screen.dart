import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/theme_settings_provider.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/ledger.dart';

class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final themeSettings = ref.watch(themeSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarBackButton(),
        leadingWidth: 60,
        title: const Text('Tampilan'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: LedgerSectionTitle('Mode tema'),
          ),
          Card(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
              side: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Otomatis'),
                    icon: Icon(Icons.brightness_auto),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Terang'),
                    icon: Icon(Icons.light_mode),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Gelap'),
                    icon: Icon(Icons.dark_mode),
                  ),
                ],
                selected: {themeSettings.themeMode},
                onSelectionChanged: (s) => ref
                    .read(themeSettingsProvider.notifier)
                    .setThemeMode(s.first),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: LedgerSectionTitle('Warna'),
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
                _ColorModeTile(
                  icon: Icons.color_lens_outlined,
                  title: 'Mengikuti sistem',
                  subtitle: 'Warna dinamis Material You (Android 12+)',
                  selected: themeSettings.colorMode == AppColorMode.system,
                  onTap: () => ref
                      .read(themeSettingsProvider.notifier)
                      .setColorMode(AppColorMode.system),
                ),
                Divider(
                  height: 1,
                  indent: 72,
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),
                _ColorModeTile(
                  icon: Icons.palette_outlined,
                  title: 'Plain',
                  subtitle: 'Warna hijau khas Lumoney',
                  selected: themeSettings.colorMode == AppColorMode.plain,
                  onTap: () => ref
                      .read(themeSettingsProvider.notifier)
                      .setColorMode(AppColorMode.plain),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(
              'Jika perangkat belum mendukung warna dinamis, Lumoney otomatis memakai warna Plain.',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorModeTile extends StatelessWidget {
  const _ColorModeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onTap: onTap,
      leading: AnimatedContainer(
        duration: AppMotion.medium,
        curve: AppMotion.emphasized,
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: selected ? cs.primaryContainer : cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppShapes.medium),
        ),
        child: Icon(
          icon,
          color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
          size: 21,
        ),
      ),
      title: Text(title, style: tt.titleSmall),
      subtitle: Text(
        subtitle,
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      ),
      trailing: Icon(
        selected
            ? Icons.check_circle_rounded
            : Icons.radio_button_unchecked_rounded,
        color: selected ? cs.primary : cs.outlineVariant,
      ),
    );
  }
}
