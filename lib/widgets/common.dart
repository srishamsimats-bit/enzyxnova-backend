import 'package:flutter/material.dart';
import '../core/theme.dart';

/// A padded white card with the app's single border + shadow recipe.
class EnzyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? background;
  final Color? borderColor;

  const EnzyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Insets.m),
    this.onTap,
    this.background,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background ?? Palette.white,
        borderRadius: Radii.card,
        border: Border.all(color: borderColor ?? Palette.line),
        boxShadow: kSoftShadow,
      ),
      child: child,
    );
    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      borderRadius: Radii.card,
      child: body,
    );
  }
}

/// Section heading with optional trailing action.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const SectionHeader({super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Rounded tag. Tone drives the colour so meaning is never colour-only —
/// the label always carries the same information.
enum TagTone { teal, lavender, pink, yellow, success, warn, danger, neutral }

class EnzyTag extends StatelessWidget {
  final String label;
  final TagTone tone;
  final IconData? icon;
  const EnzyTag({super.key, required this.label, this.tone = TagTone.teal, this.icon});

  (Color, Color) get _colors => switch (tone) {
        TagTone.teal => (const Color(0x1A20B2AA), Palette.darkTeal),
        TagTone.lavender => (Palette.softLavender, const Color(0xFF6C4FA8)),
        TagTone.pink => (Palette.softPink, const Color(0xFFB0517A)),
        TagTone.yellow => (const Color(0x33FFD84D), const Color(0xFF8A6A08)),
        TagTone.success => (const Color(0x1A1FA97F), Palette.success),
        TagTone.warn => (const Color(0x1FE0A227), Palette.warn),
        TagTone.danger => (const Color(0x1AE2685F), Palette.danger),
        TagTone.neutral => (Palette.lightBg, Palette.mutedText),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.chip),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(color: fg, fontSize: 12.2, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Big number + label tile used on dashboards and result summaries.
class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final String? unit;
  final Color accent;
  final VoidCallback? onTap;

  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.unit,
    this.accent = Palette.teal,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return EnzyCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 26, height: 4,
              decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -1),
                ),
              ),
              if (unit != null && unit!.isNotEmpty) ...[
                const SizedBox(width: 3),
                Flexible(
                  child: Text(unit!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Confidence / score bar with the value spoken in the label.
class ScoreBar extends StatelessWidget {
  final String label;
  final int value; // 0–100
  final Color color;
  const ScoreBar({
    super.key,
    required this.label,
    required this.value,
    this.color = Palette.teal,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
            Text('$value%',
                style: TextStyle(fontSize: 12.6, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: value / 100,
            minHeight: 8,
            backgroundColor: Palette.lightBg,
            valueColor: AlwaysStoppedAnimation(color),
            semanticsLabel: label,
            semanticsValue: '$value percent',
          ),
        ),
      ],
    );
  }
}

/// Label/value row used in every detail panel.
class DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasise;
  const DetailRow({super.key, required this.label, required this.value, this.emphasise = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                fontWeight: emphasise ? FontWeight.w700 : FontWeight.w500,
                color: Palette.darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple data table with the app's borders.
class EnzyTable extends StatelessWidget {
  final List<List<String>> rows; // first row = header
  const EnzyTable({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final header = rows.first;
    final body = rows.skip(1).toList();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: Palette.softLavender,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                for (final h in header)
                  Expanded(
                    child: Text(h,
                        style: const TextStyle(
                            fontSize: 12.4, fontWeight: FontWeight.w700, color: Palette.darkText)),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < body.length; i++)
            Container(
              color: i.isEven ? Palette.white : Palette.lightBg,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  for (final cell in body[i])
                    Expanded(
                      child: Text(cell, style: const TextStyle(fontSize: 13, height: 1.35)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Empty state — an invitation to act, not a shrug.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Insets.l),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                  color: Palette.softLavender, shape: BoxShape.circle),
              child: Icon(icon, size: 30, color: Palette.darkTeal),
            ),
            const SizedBox(height: Insets.m),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            if (actionLabel != null) ...[
              const SizedBox(height: Insets.m),
              SizedBox(
                width: 220,
                child: FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Brand wordmark. The X carries the teal so the mark stays recognisable.
class EnzyLogo extends StatelessWidget {
  final double size;
  const EnzyLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size * 1.5,
          height: size * 1.5,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Palette.teal, Palette.darkTeal],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(size * 0.45),
          ),
          alignment: Alignment.center,
          child: Text('E',
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.85,
                fontWeight: FontWeight.w800,
              )),
        ),
        SizedBox(width: size * 0.45),
        Text.rich(
          TextSpan(
            style: TextStyle(
                fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -0.5,
                color: Palette.darkText),
            children: const [
              TextSpan(text: 'Enzy'),
              TextSpan(text: 'X', style: TextStyle(color: Palette.teal)),
              TextSpan(text: 'Nova'),
            ],
          ),
        ),
      ],
    );
  }
}
