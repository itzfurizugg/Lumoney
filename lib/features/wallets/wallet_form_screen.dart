import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/rupiah_input_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/expressive_press.dart';
import '../../shared/widgets/icon_color_picker.dart';
import '../../shared/widgets/rupiah_field.dart';

class WalletFormScreen extends ConsumerStatefulWidget {
  const WalletFormScreen({super.key, this.wallet});
  final Wallet? wallet;

  @override
  ConsumerState<WalletFormScreen> createState() => _WalletFormScreenState();
}

class _WalletFormScreenState extends ConsumerState<WalletFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController(text: '0');
  String _icon = 'wallet';
  int _color = 0xFF1565C0;
  bool _saving = false;

  static const _presets = <({String label, String icon, int color})>[
    (label: 'Cash', icon: 'cash', color: 0xFF2E7D32),
    (label: 'Bank', icon: 'bank', color: 0xFF1565C0),
    (label: 'E-Wallet', icon: 'wallet', color: 0xFF00897B),
  ];

  @override
  void initState() {
    super.initState();
    final w = widget.wallet;
    if (w != null) {
      _nameCtrl.text = w.name;
      _balanceCtrl.text = RupiahInputFormatter.format(
        w.initialBalance.toString(),
      );
      _icon = AppIcons.canonicalKey(w.icon);
      _color = w.color;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.wallet != null;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarBackButton(),
        leadingWidth: 60,
        title: Text(isEdit ? 'Edit Dompet' : 'Tambah Dompet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!isEdit) ...[
              Text('Tipe cepat', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _presets.map((p) {
                  final selected = _nameCtrl.text == p.label && _icon == p.icon;
                  final color = Color(p.color);
                  final foreground =
                      ThemeData.estimateBrightnessForColor(color) ==
                          Brightness.dark
                      ? Colors.white
                      : const Color(0xFF171717);
                  return ExpressivePress(
                    haptic: true,
                    pressedScale: 0.98,
                    child: ChoiceChip(
                      avatar: Icon(
                        AppIcons.resolve(p.icon),
                        size: 17,
                        color: selected ? foreground : color,
                      ),
                      label: Text(p.label),
                      labelStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(
                            color: selected
                                ? foreground
                                : Theme.of(context).colorScheme.onSurface,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                      selected: selected,
                      selectedColor: color,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerLow,
                      side: BorderSide(
                        color: selected ? color : color.withValues(alpha: 0.3),
                        width: selected ? 1.5 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppShapes.small),
                      ),
                      onSelected: (_) => setState(() {
                        _nameCtrl.text = p.label;
                        _icon = p.icon;
                        _color = p.color;
                      }),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama dompet'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            RupiahField(
              controller: _balanceCtrl,
              decoration: const InputDecoration(
                labelText: 'Saldo awal (Rp)',
                prefixText: 'Rp ',
              ),
              validator: (v) {
                final n = int.tryParse(
                  (v ?? '').replaceAll('.', '').replaceAll(',', ''),
                );
                if (n == null || n < 0) return 'Saldo tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 22),
            IconColorPicker(
              icon: _icon,
              color: _color,
              onIconChanged: (icon) => setState(() => _icon = icon),
              onColorChanged: (color) => setState(() => _color = color),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = WalletRepository(ref.read(databaseProvider));
    final balance = int.parse(
      _balanceCtrl.text.replaceAll('.', '').replaceAll(',', ''),
    );
    final w = widget.wallet;
    if (w == null) {
      await repo.create(
        name: _nameCtrl.text.trim(),
        icon: _icon,
        color: _color,
        initialBalance: balance,
      );
    } else {
      await repo.updateWallet(
        w,
        name: _nameCtrl.text.trim(),
        icon: _icon,
        color: _color,
        initialBalance: balance,
      );
    }
    if (mounted) Navigator.of(context).pop(true);
  }
}
