import 'package:flutter/material.dart';
import 'theme.dart';

class Heading extends StatelessWidget {
  const Heading(this.lead, {this.accent = '', this.size = 44, super.key});
  final String lead;
  final String accent;
  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(
        style: serif(size),
        children: [
          TextSpan(text: lead),
          if (accent.isNotEmpty)
            TextSpan(text: accent, style: serif(size, color: P.coral, italic: true)),
        ],
      ));
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 10),
        child: Text(text.toUpperCase(), style: label(11.5, color: P.soft)),
      );
}

class FlatCard extends StatelessWidget {
  const FlatCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.color = P.card,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: P.outline),
            ),
            child: child,
          ),
        ),
      );
}

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.small = false,
    this.fill = false,
    this.color = P.coral,
  });
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool small;
  final bool fill; // stretch to available width
  final Color color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: P.navy, width: 1.5),
          boxShadow: const [
            BoxShadow(color: P.navy, offset: Offset(0, 4), blurRadius: 0)
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: small ? 12 : 26, vertical: small ? 9 : 14),
              child: Row(
                mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: P.navy),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(text.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: label(small ? 11 : 12.5)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PillChip extends StatelessWidget {
  const PillChip(this.text, this.selected, this.onTap, {super.key});
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? P.coral : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: P.navy, width: 1.2)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(text.toUpperCase(), style: label(10.5)),
          ),
        ),
      );
}

class ProgressBar extends StatelessWidget {
  const ProgressBar(this.value, {super.key});
  final double value;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 10,
          color: P.lavender,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                color: P.coral,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ),
      );
}

class PageWrap extends StatelessWidget {
  const PageWrap({super.key, required this.itemCount, required this.itemBuilder});
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  factory PageWrap.list({Key? key, required List<Widget> children}) =>
      PageWrap(key: key, itemCount: children.length, itemBuilder: (c, i) => children[i]);

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
              itemCount: itemCount,
              itemBuilder: itemBuilder,
            ),
          ),
        ),
      );
}
