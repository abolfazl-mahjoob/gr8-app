import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/gr8_brand_mark.dart';
import '../components/gr8_icon.dart';
import '../motion/gr8_motion.dart';
import '../theme/brand_theme_control.dart';
import '../tokens/brand_metrics.dart';

class Gr8Destination {
  const Gr8Destination({
    required this.label,
    required this.glyph,
    required this.onTap,
    this.selected = false,
    this.showInBottomNavigation = true,
    this.showInSidebar = true,
  });

  final String label;
  final Gr8Glyph glyph;
  final VoidCallback? onTap;
  final bool selected;
  final bool showInBottomNavigation;
  final bool showInSidebar;
}

/// Shared shell for the learning experience. Destinations are supplied by
/// the authenticated route owner, not inferred from presentation state.
class Gr8Workspace extends StatelessWidget {
  const Gr8Workspace({
    required this.title,
    required Widget this.child,
    this.leading,
    this.actions = const [],
    this.trailingActions = const [],
    this.destinations = const [],
    super.key,
  }) : slivers = const [];

  const Gr8Workspace.slivers({
    required this.title,
    required this.slivers,
    this.leading,
    this.actions = const [],
    this.trailingActions = const [],
    this.destinations = const [],
    super.key,
  }) : child = null;

  final String title;
  final Widget? child;
  final List<Widget> slivers;
  final Widget? leading;
  final List<Widget> actions;
  final List<Widget> trailingActions;
  final List<Gr8Destination> destinations;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final expanded = width >= BrandMetrics.expandedWidth;
      final compact = width < BrandMetrics.compactWidth;
      final sidebar = destinations.isNotEmpty && !compact;
      final padding = BrandMetrics.contentInset(width);
      final colors = Theme.of(context).colorScheme;
      return Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
        },
        child: Scaffold(
          drawer: destinations.isEmpty || sidebar
              ? null
              : Drawer(
                  backgroundColor: colors.surface,
                  child: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        const Gr8BrandMark(width: 88),
                        const SizedBox(height: 24),
                        for (final item in destinations)
                          _DestinationTile(
                            item: item,
                            onTap: item.onTap == null
                                ? null
                                : () {
                                    Navigator.of(context).pop();
                                    item.onTap!();
                                  },
                          ),
                      ],
                    ),
                  ),
                ),
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (sidebar)
                  _SideNavigation(
                    destinations: destinations,
                    expanded: expanded,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Gr8WorkspaceHeader(
                        expanded: expanded,
                        title: sidebar && expanded
                            ? Text(title)
                            : Gr8BrandMark(width: width < 360 ? 70 : 76),
                        leading: leading,
                        actions: actions,
                        trailingActions: trailingActions,
                        showMenu: destinations.isNotEmpty && !sidebar,
                      ),
                      Expanded(
                        child: Gr8DestinationMotion.wrapBody(
                          context,
                          child == null
                              ? LayoutBuilder(
                                  builder: (context, body) {
                                    final inset =
                                        ((body.maxWidth -
                                                    BrandMetrics
                                                        .contentMaxWidth) /
                                                2)
                                            .clamp(padding, double.infinity)
                                            .toDouble();
                                    return CustomScrollView(
                                      slivers: [
                                        SliverPadding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: inset,
                                            vertical: padding,
                                          ),
                                          sliver: SliverMainAxisGroup(
                                            slivers: slivers,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                )
                              : SingleChildScrollView(
                                  padding: EdgeInsets.all(padding),
                                  child: Align(
                                    alignment: Alignment.topCenter,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: BrandMetrics.contentMaxWidth,
                                      ),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: child,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      if (compact && destinations.isNotEmpty)
                        _BottomNavigation(
                          destinations: destinations
                              .where((item) => item.showInBottomNavigation)
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Shared header chrome for the learner shell and course workspace.
/// Navigation capabilities remain owned by the caller.
class Gr8WorkspaceHeader extends StatelessWidget {
  const Gr8WorkspaceHeader({
    required this.title,
    required this.expanded,
    this.leading,
    this.actions = const [],
    this.trailingActions = const [],
    this.showMenu = false,
    super.key,
  });

  final Widget title;
  final bool expanded;
  final Widget? leading;
  final List<Widget> actions;
  final List<Widget> trailingActions;
  final bool showMenu;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: expanded ? 72 : 64,
    child: Builder(
      builder: (context) => AppBar(
        primary: false,
        toolbarHeight: expanded ? 72 : 64,
        automaticallyImplyLeading: false,
        leading: leading,
        titleSpacing: MediaQuery.sizeOf(context).width < 360 ? 10 : 16,
        title: title,
        actions: [
          ...actions,
          if (BrandThemeControl.maybeOf(context) case final control?)
            Gr8IconAction(
              glyph: BrandThemeControl.toggleGlyph(
                Theme.of(context).brightness,
              ),
              tooltip: 'تغییر پوسته',
              onPressed: () => control.onToggle(Theme.of(context).brightness),
            ),
          ...trailingActions,
          if (showMenu)
            Gr8IconAction(
              glyph: Gr8Glyph.menu,
              tooltip: 'منوی اپ',
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          const SizedBox(width: 10),
        ],
      ),
    ),
  );
}

class Gr8IconAction extends StatelessWidget {
  const Gr8IconAction({
    required this.glyph,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final Gr8Glyph glyph;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Center(
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            foregroundColor: colors.onSurface,
            hoverColor: colors.primary.withValues(alpha: .08),
            focusColor: colors.primary.withValues(alpha: .16),
            minimumSize: const Size.square(BrandMetrics.touchTarget),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
          icon: Gr8Icon(glyph),
        ),
      ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({required this.destinations, required this.expanded});

  final List<Gr8Destination> destinations;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      key: const Key('gr8-side-navigation'),
      width: expanded ? 230 : 76,
      decoration: BoxDecoration(
        color: colors.surface,
        border: BorderDirectional(
          end: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: expanded ? 14 : 7,
          vertical: expanded ? 20 : 14,
        ),
        children: [
          Center(
            child: Gr8BrandMark(
              width: expanded ? 88 : 44,
              symbol: !expanded,
            ),
          ),
          const SizedBox(height: 16),
          for (final item in destinations.where((item) => item.showInSidebar))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _DestinationTile(item: item, iconOnly: !expanded),
            ),
        ],
      ),
    );
  }
}

class _DestinationTile extends StatelessWidget {
  const _DestinationTile({
    required this.item,
    this.iconOnly = false,
    this.onTap,
  });

  final Gr8Destination item;
  final bool iconOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = item.onTap == null
        ? colors.onSurfaceVariant.withValues(alpha: .55)
        : item.selected
        ? colors.primary
        : colors.onSurfaceVariant;
    return Semantics(
      enabled: item.onTap != null,
      selected: item.selected,
      button: true,
      label: item.label,
      child: Material(
        color: item.selected ? colors.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
        child: InkWell(
          borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
          onTap: onTap ?? item.onTap,
          focusColor: colors.primary.withValues(alpha: .16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: iconOnly
                  ? Center(child: Gr8Icon(item.glyph, color: color))
                  : Row(
                      children: [
                        Gr8Icon(item.glyph, color: color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: color,
                            ),
                          ),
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

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.destinations});

  final List<Gr8Destination> destinations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      key: const Key('gr8-bottom-navigation'),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        children: [
          for (final item in destinations)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Semantics(
                  enabled: item.onTap != null,
                  selected: item.selected,
                  button: true,
                  child: Material(
                    color: item.selected
                        ? colors.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: item.onTap,
                      focusColor: colors.primary.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 54),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (item.selected)
                                Container(
                                  width: 20,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                )
                              else
                                const SizedBox(height: 3),
                              const SizedBox(height: 3),
                              Gr8Icon(
                                item.glyph,
                                color: item.onTap == null
                                    ? colors.onSurfaceVariant.withValues(
                                        alpha: .55,
                                      )
                                    : item.selected
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.label,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: item.onTap == null
                                      ? colors.onSurfaceVariant.withValues(
                                          alpha: .55,
                                        )
                                      : item.selected
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
