import 'package:material_ui/material_ui.dart';

import '../app_icons.dart';

class IconColorPicker extends StatelessWidget {
  const IconColorPicker({
    super.key,
    required this.icon,
    required this.color,
    required this.onIconChanged,
    required this.onColorChanged,
  });

  final String icon;
  final int color;
  final ValueChanged<String> onIconChanged;
  final ValueChanged<int> onColorChanged;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final colors = <int>{color, ...AppPalette.colors}.toList();
    final selectedIcon = AppIcons.canonicalKey(icon);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Color(color),
                shape: BoxShape.circle,
              ),
              child: Icon(
                AppIcons.resolve(selectedIcon),
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Text('Pratinjau', style: tt.titleSmall),
          ],
        ),
        const SizedBox(height: 16),
        Text('Ikon', style: tt.titleSmall),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final choice in AppIcons.choices)
                Tooltip(
                  message: choice.label,
                  child: Semantics(
                    selected: selectedIcon == choice.key,
                    button: true,
                    label: choice.label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onIconChanged(choice.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selectedIcon == choice.key
                              ? Color(color).withValues(alpha: 0.14)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selectedIcon == choice.key
                                ? Color(color)
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          choice.icon,
                          size: 21,
                          color: selectedIcon == choice.key
                              ? Color(color)
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Warna', style: tt.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in colors)
              Semantics(
                selected: color == c,
                button: true,
                label: 'Warna',
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => onColorChanged(c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color == c ? cs.onSurface : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: color == c
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 20,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
