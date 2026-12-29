import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/rupiah_input_formatter.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/expressive_press.dart';
import '../../shared/widgets/rupiah_field.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.transaction,
    this.scrollController,
    this.initialType,
  });
  final Transaction? transaction;
  final ScrollController? scrollController;
  final String? initialType;

  static Future<void> show(
    BuildContext context, {
    Transaction? transaction,
    String? initialType,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: AnimationStyle(
        duration: AppMotion.long,
        reverseDuration: AppMotion.medium,
        curve: AppMotion.emphasized,
        reverseCurve: AppMotion.emphasizedAccelerate,
      ),
      builder: (_) => TransactionFormScreen(
        transaction: transaction,
        initialType: initialType,
      ),
    );
  }

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _titleFocus = FocusNode();
  String _type = 'expense';
  String? _walletId;
  String? _toWalletId;
  String? _categoryId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  int _page = 0;
  bool _forward = true;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    if (tx != null) {
      _type = tx.type;
      _titleCtrl.text = tx.title;
      _amountCtrl.text = RupiahInputFormatter.format(tx.amount.toString());
      _noteCtrl.text = tx.note;
      _walletId = tx.walletId;
      _toWalletId = tx.toWalletId;
      _categoryId = tx.categoryId;
      _date = tx.date;
    } else if (widget.initialType != null) {
      _type = widget.initialType!;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _forward = page > _page;
      _page = page;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusForPage(page));
  }

  void _focusForPage(int page) {
    if (!mounted) return;
    if (page == 2) {
      _titleFocus.requestFocus();
    }
  }

  void _nextFromAmount() {
    final n = int.tryParse(
      _amountCtrl.text.replaceAll('.', '').replaceAll(',', ''),
    );
    if (n == null || n <= 0) {
      _snack('Nominal harus lebih dari 0');
      return;
    }
    _goTo(1);
  }

  void _nextFromWallet() {
    if (_walletId == null) {
      _snack('Pilih dompet terlebih dahulu');
      return;
    }
    if (_type == 'transfer' && _toWalletId == null) {
      _snack('Pilih dompet tujuan');
      return;
    }
    _goTo(2);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final filteredCategories = categories
        .where((c) => c.type == _type)
        .toList();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final isEdit = widget.transaction != null;
    final formTitle = isEdit
        ? 'Edit Transaksi'
        : switch (_type) {
            'income' => 'Tambah Dana Masuk',
            'transfer' => 'Transfer',
            _ => 'Tambah Dana Keluar',
          };

    if (_walletId == null && wallets.isNotEmpty) _walletId = wallets.first.id;
    if (_type != 'transfer' &&
        _categoryId != null &&
        filteredCategories.every((c) => c.id != _categoryId)) {
      _categoryId = null;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text(formTitle, style: tt.titleLarge)),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: AppMotion.emphasized,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= _page
                            ? cs.primary
                            : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  if (i < 2) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.75,
            ),
            child: AnimatedSize(
              duration: AppMotion.medium,
              curve: AppMotion.emphasized,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: AppMotion.medium,
                switchInCurve: AppMotion.emphasized,
                switchOutCurve: AppMotion.emphasizedAccelerate,
                transitionBuilder: (child, animation) {
                  final offset = Tween<Offset>(
                    begin: Offset(_forward ? 0.08 : -0.08, 0),
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(position: offset, child: child),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_page),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: switch (_page) {
                      0 => _buildAmountPage(tt, cs),
                      1 => _buildWalletCategoryPage(
                        tt,
                        cs,
                        wallets,
                        filteredCategories,
                      ),
                      _ => _buildDetailsPage(tt, cs, isEdit),
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountPage(TextTheme tt, ColorScheme cs) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Nominal', style: tt.titleMedium),
        const SizedBox(height: 12),
        RupiahField(
          controller: _amountCtrl,
          alwaysShowKeypad: true,
          style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: tt.titleLarge?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 32),
        FilledButton(onPressed: _nextFromAmount, child: const Text('Lanjut')),
      ],
    );
  }

  Widget _colorChoiceChip({
    required ColorScheme cs,
    required String icon,
    required String label,
    required int colorValue,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final accent = AppColors.readableAccent(Color(colorValue), brightness);
    final foreground =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : const Color(0xFF171717);
    return ExpressivePress(
      haptic: true,
      pressedScale: 0.98,
      child: ChoiceChip(
        showCheckmark: false,
        avatar: Icon(
          AppIcons.resolve(icon),
          size: 17,
          color: selected ? foreground : accent,
        ),
        label: Text(label),
        labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: selected ? foreground : cs.onSurface,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
        selected: selected,
        selectedColor: accent,
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        side: BorderSide(
          color: selected
              ? accent
              : accent.withValues(alpha: isDark ? 0.48 : 0.3),
          width: selected ? 1.5 : 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.small),
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _buildWalletCategoryPage(
    TextTheme tt,
    ColorScheme cs,
    List<Wallet> wallets,
    List<Category> filteredCategories,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _type == 'transfer' ? 'Dari dompet' : 'Dompet',
          style: tt.titleMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in wallets)
              _colorChoiceChip(
                cs: cs,
                icon: w.icon,
                label: w.name,
                colorValue: w.color,
                selected: _walletId == w.id,
                onTap: () => setState(() {
                  _walletId = w.id;
                  if (_toWalletId == w.id) _toWalletId = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (_type == 'transfer') ...[
          Text('Ke dompet', style: tt.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in wallets.where((w) => w.id != _walletId))
                _colorChoiceChip(
                  cs: cs,
                  icon: w.icon,
                  label: w.name,
                  colorValue: w.color,
                  selected: _toWalletId == w.id,
                  onTap: () => setState(() => _toWalletId = w.id),
                ),
            ],
          ),
        ] else ...[
          Text('Kategori', style: tt.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in filteredCategories)
                _colorChoiceChip(
                  cs: cs,
                  icon: c.icon,
                  label: c.name,
                  colorValue: c.color,
                  selected: _categoryId == c.id,
                  onTap: () => setState(() => _categoryId = c.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _goTo(0),
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _nextFromWallet,
                child: const Text('Lanjut'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailsPage(TextTheme tt, ColorScheme cs, bool isEdit) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Detail', style: tt.titleMedium),
        const SizedBox(height: 12),
        TextFormField(
          controller: _titleCtrl,
          focusNode: _titleFocus,
          decoration: const InputDecoration(labelText: 'Judul'),
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _noteCtrl,
          decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
          maxLines: 3,
        ),
        const SizedBox(height: 8),
        Material(
          color: cs.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text('Tanggal'),
            subtitle: Text(
              DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(_date),
            ),
            trailing: Icon(
              Icons.calendar_month_rounded,
              color: cs.onSurfaceVariant,
            ),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (d == null || !mounted) return;
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(_date),
              );
              if (!mounted) return;
              setState(
                () => _date = DateTime(
                  d.year,
                  d.month,
                  d.day,
                  t?.hour ?? _date.hour,
                  t?.minute ?? _date.minute,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _goTo(1),
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      _snack('Judul wajib diisi');
      return;
    }
    if (_walletId == null) {
      _snack('Pilih dompet terlebih dahulu');
      return;
    }
    final amount = int.tryParse(
      _amountCtrl.text.replaceAll('.', '').replaceAll(',', ''),
    );
    if (amount == null || amount <= 0) {
      _snack('Nominal harus lebih dari 0');
      return;
    }
    if (_type == 'transfer' && _toWalletId == null) {
      _snack('Pilih dompet tujuan');
      return;
    }
    setState(() => _saving = true);
    final repo = TransactionRepository(ref.read(databaseProvider));
    final tx = widget.transaction;
    if (tx == null) {
      await repo.create(
        type: _type,
        title: title,
        amount: amount,
        walletId: _walletId!,
        toWalletId: _type == 'transfer' ? _toWalletId : null,
        categoryId: _type == 'transfer' ? null : _categoryId,
        date: _date,
        note: _noteCtrl.text.trim(),
      );
    } else {
      await repo.updateTransaction(
        tx,
        type: _type,
        title: title,
        amount: amount,
        walletId: _walletId!,
        toWalletId: _type == 'transfer' ? _toWalletId : null,
        clearToWalletId: _type != 'transfer',
        categoryId: _type == 'transfer' ? null : _categoryId,
        clearCategoryId: _type == 'transfer',
        date: _date,
        note: _noteCtrl.text.trim(),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }
}
