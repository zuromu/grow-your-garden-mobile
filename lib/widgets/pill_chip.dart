import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The Figma Kit chip (M / Chip): 36 high, fully round, Bold 14.
/// [check] shows a tick when selected; use it only for "pick any" groups.
class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.selected, required this.onTap, this.check = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool check;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.brand : Colors.white,
      shape: StadiumBorder(side: selected ? BorderSide.none : const BorderSide(color: AppColors.line)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(widthFactor: 1, child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (check && selected) ...[const Icon(Icons.check, size: 16, color: Colors.white), const SizedBox(width: 6)],
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.ink)),
          ])),
        ),
      ),
    ),
  );
}

/// A horizontal row that fades into the page colour on its right edge,
/// so it reads as "there is more to scroll".
class FadingRow extends StatelessWidget {
  const FadingRow({super.key, required this.children, this.color = AppColors.page});
  final List<Widget> children;
  final Color color;

  @override
  Widget build(BuildContext context) => Stack(children: [
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(right: 32),
      child: Row(children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), children[i]],
      ]),
    ),
    Positioned(right: 0, top: 0, bottom: 0, width: 40, child: IgnorePointer(child: DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withValues(alpha: 0), color])),
    ))),
  ]);
}
