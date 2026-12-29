import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/rupiah_input_formatter.dart';

const int _kMaxRupiahDigits = 15;

/// Nominal field with inline keypad. Other fields keep system keyboard.
class RupiahField extends StatefulWidget {
  const RupiahField({
    super.key,
    required this.controller,
    this.decoration,
    this.style,
    this.validator,
    this.enabled = true,
    this.showKeypadIcon = true,
    this.alwaysShowKeypad = false,
  });

  final TextEditingController controller;
  final InputDecoration? decoration;
  final TextStyle? style;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final bool showKeypadIcon;
  final bool alwaysShowKeypad;

  @override
  State<RupiahField> createState() => _RupiahFieldState();
}

class _RupiahFieldState extends State<RupiahField> {
  bool _keypadOpen = false;
  late String _digits;

  @override
  void initState() {
    super.initState();
    _digits = _canonicalDigits(
      RupiahInputFormatter.digitsOf(widget.controller.text),
    );
  }

  void _commit() {
    final text = _digits.isEmpty ? '' : RupiahInputFormatter.format(_digits);
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _append(String input) {
    final next = _canonicalDigits('$_digits$input');
    if (next.length > _kMaxRupiahDigits) return;
    HapticFeedback.selectionClick();
    setState(() {
      _digits = next;
      _commit();
    });
  }

  void _clear() {
    if (_digits.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _digits = '';
      _commit();
    });
  }

  void _deleteLast() {
    if (_digits.isEmpty) return;
    HapticFeedback.selectionClick();
    final next = _digits.length == 1
        ? ''
        : _canonicalDigits(_digits.substring(0, _digits.length - 1));
    setState(() {
      _digits = next;
      _commit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = widget.decoration ?? const InputDecoration();
    final decoration =
        widget.showKeypadIcon &&
            !widget.alwaysShowKeypad &&
            base.suffixIcon == null
        ? base.copyWith(
            suffixIcon: Icon(
              _keypadOpen ? Icons.keyboard_hide_rounded : Icons.dialpad_rounded,
              size: 20,
              color: cs.onSurfaceVariant,
            ),
          )
        : base;
    final keypadOpen = widget.alwaysShowKeypad || _keypadOpen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          readOnly: true,
          showCursor: false,
          enableInteractiveSelection: false,
          style: widget.style,
          decoration: decoration,
          validator: widget.validator,
          onTap: widget.enabled && !widget.alwaysShowKeypad
              ? () => setState(() => _keypadOpen = !_keypadOpen)
              : null,
        ),
        AnimatedSize(
          duration: AppMotion.medium,
          curve: AppMotion.emphasized,
          child: keypadOpen
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _InlineKeypad(
                    digits: _digits,
                    onAppend: _append,
                    onClear: _clear,
                    onBackspace: _deleteLast,
                    onDone: () => setState(() => _keypadOpen = false),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

String _canonicalDigits(String raw) {
  if (raw.isEmpty) return '';
  final stripped = raw.replaceFirst(RegExp(r'^0+'), '');
  return stripped.isEmpty ? '0' : stripped;
}

class _InlineKeypad extends StatelessWidget {
  const _InlineKeypad({
    required this.digits,
    required this.onAppend,
    required this.onClear,
    required this.onBackspace,
    required this.onDone,
  });

  final String digits;
  final ValueChanged<String> onAppend;
  final VoidCallback onClear;
  final VoidCallback onBackspace;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rows = const [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['000', '0', 'backspace'],
    ];

    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Masukkan nominal',
                    style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                TextButton(onPressed: onDone, child: const Text('Selesai')),
              ],
            ),
            const SizedBox(height: 2),
            for (final row in rows) ...[
              Row(
                children: [
                  for (var i = 0; i < row.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Key(
                        label: row[i],
                        onTap: row[i] == 'backspace'
                            ? onBackspace
                            : () => onAppend(row[i]),
                        onLongPress: row[i] == 'backspace' ? onClear : null,
                      ),
                    ),
                  ],
                ],
              ),
              if (row != rows.last) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, this.onLongPress});

  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.large),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.large),
        ),
        child: SizedBox(
          height: 50,
          child: Center(
            child: label == 'backspace'
                ? Icon(
                    Icons.backspace_outlined,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  )
                : Text(
                    label,
                    style: TextStyle(
                      color: cs.onSurface,
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
