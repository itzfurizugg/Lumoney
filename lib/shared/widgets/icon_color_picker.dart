import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../app_icons.dart';
import 'expressive_press.dart';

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
              duration: AppMotion.medium,
              curve: AppMotion.emphasized,
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Color(color),
                borderRadius: BorderRadius.circular(AppShapes.large),
              ),
              child: Icon(
                AppIcons.resolve(selectedIcon),
                color:
                    ThemeData.estimateBrightnessForColor(Color(color)) ==
                        Brightness.dark
                    ? Colors.white
                    : const Color(0xFF171717),
                size: 25,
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
            borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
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
                    child: ExpressivePress(
                      pressedScale: 0.96,
                      child: InkWell(
                        customBorder: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppShapes.medium),
                        ),
                        onTap: () => onIconChanged(choice.key),
                        child: AnimatedContainer(
                          duration: AppMotion.medium,
                          curve: AppMotion.emphasized,
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: selectedIcon == choice.key
                                ? Color(color).withValues(alpha: 0.16)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppShapes.medium,
                            ),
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
                child: ExpressivePress(
                  pressedScale: 0.95,
                  haptic: true,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onColorChanged(c),
                    child: AnimatedContainer(
                      duration: AppMotion.medium,
                      curve: AppMotion.emphasized,
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: color == c
                              ? cs.onSurface
                              : cs.outlineVariant.withValues(alpha: 0.35),
                          width: color == c ? 2.5 : 1,
                        ),
                      ),
                      child: color == c
                          ? Icon(
                              Icons.check_rounded,
                              color:
                                  ThemeData.estimateBrightnessForColor(
                                        Color(c),
                                      ) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : const Color(0xFF171717),
                              size: 20,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
