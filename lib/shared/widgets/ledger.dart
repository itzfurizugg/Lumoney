import 'package:material_ui/material_ui.dart';

/// Short accent mark used beside section titles and key figures.
///
/// It is the app's small "ledger tick": one consistent mark that ties the
/// screens back to the ink-ledger direction without decorating every surface.
class LedgerTick extends StatelessWidget {
  const LedgerTick({super.key, this.height = 18, this.color});

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: height,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class LedgerSectionTitle extends StatelessWidget {
  const LedgerSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        const LedgerTick(),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: tt.titleMedium)),
        ?trailing,
      ],
    );
  }
}
