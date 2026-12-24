import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/category_repository.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/icon_color_picker.dart';

class CategoryFormSheet extends ConsumerStatefulWidget {
  const CategoryFormSheet({super.key, this.category, required this.type});

  final Category? category;
  final String type;

  /// Opens the add/edit category popup as a draggable bottom sheet.
  /// The category type is taken automatically from the active section/page.
  static Future<bool?> show(
    BuildContext context, {
    Category? category,
    String type = 'expense',
  }) {
    final effectiveType = category?.type ?? type;
    final cs = Theme.of(context).colorScheme;
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: cs.surface,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 420),
        reverseDuration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (_) =>
          CategoryFormSheet(category: category, type: effectiveType),
    );
  }

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  late String _type;
  String _icon = 'tag';
  int _color = 0xFFBA1A1A;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _type = c?.type ?? (widget.type == 'income' ? 'income' : 'expense');
    _color = _type == 'income' ? 0xFF2E7D32 : 0xFFBA1A1A;
    if (c != null) {
      _nameCtrl.text = c.name;
      _icon = AppIcons.canonicalKey(c.icon);
      _color = c.color;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;
    final isIncome = _type == 'income';
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final accent = isIncome ? const Color(0xFF1B6B3A) : const Color(0xFFBA1A1A);
    final typeLabel = isIncome ? 'Pemasukan' : 'Pengeluaran';
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height - viewInsets;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: viewInsets),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: availableHeight * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEdit ? 'Edit Kategori' : 'Tambah Kategori',
                          style: tt.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              isIncome
                                  ? Icons.south_west_rounded
                                  : Icons.north_east_rounded,
                              size: 14,
                              color: accent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Kategori $typeLabel',
                              style: tt.labelLarge?.copyWith(color: accent),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Nama kategori',
                          prefixIcon: Icon(Icons.label_outline_rounded),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama wajib diisi'
                            : null,
                        onFieldSubmitted: (_) => _save(),
                      ),
                      const SizedBox(height: 20),
                      IconColorPicker(
                        icon: _icon,
                        color: _color,
                        onIconChanged: (icon) => setState(() => _icon = icon),
                        onColorChanged: (color) =>
                            setState(() => _color = color),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(
                  top: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.35),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = CategoryRepository(ref.read(databaseProvider));
    final existing = widget.category;
    if (existing == null) {
      await repo.create(
        name: _nameCtrl.text.trim(),
        type: _type,
        icon: _icon,
        color: _color,
      );
    } else {
      await repo.updateCategory(
        existing,
        name: _nameCtrl.text.trim(),
        type: _type,
        icon: _icon,
        color: _color,
      );
    }
    if (mounted) Navigator.of(context).pop(true);
  }
}
