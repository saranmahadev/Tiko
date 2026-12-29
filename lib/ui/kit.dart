import 'package:material_ui/material_ui.dart';

import '../design/theme.dart';

/// The pieces every screen is made of.

/// A page: a large header, a scrolling column and an optional footer.
class TPage extends StatelessWidget {
  const TPage({
    super.key,
    required this.title,
    required this.children,
    this.sub,
    this.actions = const [],
    this.footer,
    this.bottomSpace = 24,
  });

  final String title;
  final String? sub;
  final List<Widget> actions;
  final List<Widget> children;
  final Widget? footer;
  final double bottomSpace;

  @override
  Widget build(BuildContext context) {
    final back = Navigator.of(context).canPop();
    final text = Theme.of(context).textTheme;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sub != null) Text(sub!, style: text.bodySmall),
        Semantics(header: true, child: Text(title, style: text.headlineMedium)),
      ],
    );
    final buttons = [
      for (final a in actions)
        Padding(padding: const EdgeInsets.only(left: 8), child: a),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(18, 16, 18, bottomSpace),
          children: [
            if (back) ...[
              Row(
                children: [
                  RoundButton(
                    Icons.arrow_back,
                    'Back',
                    onTap: () => Navigator.maybePop(context),
                  ),
                  const Spacer(),
                  ...buttons,
                ],
              ),
              const SizedBox(height: 14),
              heading,
            ] else
              // Buttons drop under the title when large text needs the room.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8,
                children: [
                  heading,
                  Wrap(children: buttons),
                ],
              ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
      bottomNavigationBar: footer == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: footer,
              ),
            ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, this.label, {super.key, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    icon: Icon(icon, size: 22),
    style: IconButton.styleFrom(
      backgroundColor: Tone.of(context).card,
      minimumSize: const Size(48, 48),
    ),
  );
}

/// A rounded surface; [hero] is the one dark panel a screen may open with.
class TCard extends StatelessWidget {
  const TCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.hero = false,
    this.selected = false,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 10),
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool hero;
  final bool selected;
  final EdgeInsets padding;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final tone = Tone.of(context);
    final radius = BorderRadius.circular(hero ? 24 : 18);
    Widget body = Padding(padding: padding, child: child);
    if (hero) {
      body = IconTheme.merge(
        data: IconThemeData(color: tone.onHero),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: tone.onHero),
          child: body,
        ),
      );
    }
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: tone.shadow,
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: hero ? tone.hero : tone.card,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: selected
                ? BorderSide(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 2,
                  )
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: SizedBox(width: double.infinity, child: body),
          ),
        ),
      ),
    );
  }
}

/// Rows in one card, separated by hairlines.
class Group extends StatelessWidget {
  const Group(this.rows, {super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => TCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) Divider(height: 1, color: Tone.of(context).line),
          row,
        ],
      ],
    ),
  );
}

/// An icon, a name, and what it is set to.
class Line extends StatelessWidget {
  const Line(
    this.label, {
    super.key,
    required this.icon,
    this.value,
    this.hint,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? hint;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.titleMedium),
                    if (hint != null) Text(hint!, style: text.bodySmall),
                  ],
                ),
              ),
              if (value != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.38,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      style: text.bodyMedium,
                    ),
                  ),
                ),
              if (trailing != null)
                trailing!
              else if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.label, {super.key, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(label, style: text.titleMedium),
            ),
          ),
          if (trailing != null) Text(trailing!, style: text.bodySmall),
        ],
      ),
    );
  }
}

/// A full-width choice in a sheet.
class Option extends StatelessWidget {
  const Option(
    this.label, {
    super.key,
    required this.icon,
    required this.onTap,
    this.sub,
    this.on = false,
  });

  final IconData icon;
  final String label;
  final String? sub;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final fg = on ? s.onPrimary : s.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: on,
        child: Material(
          color: on ? s.primary : Tone.of(context).card,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 22, color: fg),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium!
                            .copyWith(color: fg),
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub!,
                        style: Theme.of(context).textTheme.bodySmall!
                            .copyWith(color: on ? fg : s.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small tappable label that is filled when chosen.
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    required this.onTap,
    this.icon,
    this.on = false,
  });

  final String label;
  final IconData? icon;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    avatar: icon == null
        ? null
        : Icon(
            icon,
            size: 16,
            color: on
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurface,
          ),
    label: Text(label),
    selected: on,
    onSelected: (_) => onTap(),
  );
}

/// A round or square tick.
class Tick extends StatelessWidget {
  const Tick({
    super.key,
    required this.done,
    required this.label,
    required this.onChanged,
    this.size = 28,
    this.square = false,
  });

  final bool done;
  final String label;
  final double size;
  final bool square;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      checked: done,
      label: label,
      child: InkResponse(
        onTap: () => onChanged(!done),
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: done ? s.primary : null,
                shape: square ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: square ? BorderRadius.circular(9) : null,
                border: done
                    ? null
                    : Border.all(color: s.onSurfaceVariant, width: 2),
              ),
              child: done
                  ? Icon(Icons.check, size: size * 0.66, color: s.onPrimary)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Progress on a hero panel or a page.
class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.hero = false});

  final double value;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final tone = Tone.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 9,
        color: hero ? tone.onHero : null,
        backgroundColor: hero ? tone.heroTrack : tone.line,
      ),
    );
  }
}

/// A dashed-feeling prompt where there is nothing yet.
class Blank extends StatelessWidget {
  const Blank(this.text, {super.key, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.2,
          ),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    ),
  );
}

/// A bottom sheet with a handle and a title; the column scrolls if tall.
Future<T?> openSheet<T>(
  BuildContext context,
  String title,
  List<Widget> Function(BuildContext) children,
) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      18,
      0,
      18,
      16 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ...children(context),
      ],
    ),
  ),
);
