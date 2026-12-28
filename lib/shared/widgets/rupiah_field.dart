import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: keypadOpen
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _InlineKeypad(
                    digits: _digits,
                    onAppend: _append,
                    onClear: _clear,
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
  });

  final String digits;
  final ValueChanged<String> onAppend;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final rows = const [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['000', '0', 'backspace'],
    ];

    return Material(
      // color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            const SizedBox(height: 8),
            for (final row in rows) ...[
              Row(
                children: [
                  for (var i = 0; i < row.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Key(
                        label: row[i],
                        onTap: row[i] == 'backspace'
                            ? onClear
                            : () => onAppend(row[i]),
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
  const _Key({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 48,
          child: Center(
            child: label == 'backspace'
                ? const Icon(Icons.backspace_outlined, size: 20)
                : Text(
                    label,
                    style: TextStyle(
                      color: cs.onSurface,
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
