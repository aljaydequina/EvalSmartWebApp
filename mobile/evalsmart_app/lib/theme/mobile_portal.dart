import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Shared presentation only. Roles retain their existing state and callbacks.
class MobilePortalScope extends InheritedWidget {
  const MobilePortalScope({super.key, required super.child});
  static bool active(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MobilePortalScope>() != null;
  @override
  bool updateShouldNotify(MobilePortalScope oldWidget) => false;
}

class MobilePortalStyle {
  static BoxDecoration get panel => BoxDecoration(
    color: AppColors.surfaceHighlight,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.border.withValues(alpha: .65)),
    boxShadow: [
      BoxShadow(
        color: AppColors.shadow.withValues(alpha: .06),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ],
  );

  static ThemeData theme(ThemeData base) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return base.copyWith(
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: AppColors.surfaceHighlight,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primarySoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ),
      scaffoldBackgroundColor: AppColors.background,
      cardTheme: CardThemeData(
        color: AppColors.surfaceHighlight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: AppColors.surfaceHighlight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
          backgroundColor: AppColors.primaryStart,
          foregroundColor: Colors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
          elevation: 0,
          backgroundColor: AppColors.primaryStart,
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
          foregroundColor: AppColors.primaryStart,
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.primaryStart,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: .6,
      ),
    );
  }
}

class MobilePortalScaffold extends StatelessWidget {
  const MobilePortalScaffold({
    super.key,
    required this.body,
    required this.bottomNavigationBar,
    this.title,
    this.drawer,
  });
  final Widget body, bottomNavigationBar;
  final String? title;
  final Widget? drawer;

  @override
  Widget build(BuildContext context) => MobilePortalScope(
    child: Theme(
      data: MobilePortalStyle.theme(Theme.of(context)),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: title == null
            ? null
            : AppBar(
                backgroundColor: AppColors.surfaceHighlight,
                foregroundColor: AppColors.textDark,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                centerTitle: false,
                titleSpacing: drawer == null ? 20 : 0,
                title: Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1),
                  child: Divider(height: 1),
                ),
              ),
        drawer: drawer == null
            ? null
            : Drawer(
                width:
                    MediaQuery.sizeOf(context).width.clamp(0, 340).toDouble() *
                    .9,
                backgroundColor: AppColors.navigationPrimary,
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: IntrinsicHeight(child: drawer!),
                      ),
                    ),
                  ),
                ),
              ),
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.background, AppColors.surfaceMuted],
            ),
          ),
          child: SafeArea(top: title == null, bottom: false, child: body),
        ),
        bottomNavigationBar: bottomNavigationBar,
      ),
    ),
  );
}

class MobilePortalNavigation extends StatelessWidget {
  const MobilePortalNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.items = const [],
    this.destinations,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<BottomNavigationBarItem> items;
  final List<Widget>? destinations;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surfaceHighlight,
      border: Border(top: BorderSide(color: AppColors.border, width: .7)),
    ),
    child: NavigationBarTheme(
      data: NavigationBarThemeData(
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.primaryEnd
                : AppColors.textGray,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.primaryStart
                : AppColors.textGray,
            size: 23,
          ),
        ),
      ),
      child: NavigationBar(
        backgroundColor: AppColors.surfaceHighlight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primarySoft,
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations:
            destinations ??
            [
              for (final item in items)
                NavigationDestination(
                  icon: item.icon,
                  selectedIcon: item.activeIcon,
                  label: item.label ?? '',
                  tooltip: item.tooltip ?? item.label,
                ),
            ],
      ),
    ),
  );
}

class MobilePortalHeader extends StatelessWidget {
  const MobilePortalHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.eyebrow = 'OPTIQ',
    this.actions = const [],
  });
  final String title, subtitle, eyebrow;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: AppColors.primaryStart,
            fontSize: 10,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 21,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ],
    ),
  );
}

/// Wrap-based rows allow text and values to grow without fixed-height clipping.
class MobileMetricGrid extends StatelessWidget {
  const MobileMetricGrid({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = children.length == 1 || scale > 1.35 || box.maxWidth < 320
          ? 1
          : box.maxWidth >= 760
          ? 4
          : 2;
      final width = (box.maxWidth - 12 * (columns - 1)) / columns;
      return Column(
        children: [
          for (var start = 0; start < children.length; start += columns) ...[
            if (start > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (
                    var i = start;
                    i < children.length && i < start + columns;
                    i++
                  ) ...[
                    if (i > start) const SizedBox(width: 12),
                    SizedBox(width: width, child: children[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class MobileMetricCard extends StatelessWidget {
  const MobileMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.detail = '',
    this.accent = AppColors.primaryStart,
  });
  final String title, value, detail;
  final IconData icon;
  final Color accent;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: MobilePortalStyle.panel,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: accent),
        ),
        const SizedBox(height: 14),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 23,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textGray,
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (detail.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            detail,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ],
    ),
  );
}

class MobileActionCard extends StatelessWidget {
  const MobileActionCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    required this.onTap,
    this.destructive = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool destructive;
  @override
  Widget build(BuildContext context) {
    final accent = destructive ? AppColors.error : AppColors.primaryStart;
    return Material(
      color: AppColors.surfaceHighlight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border, width: .7),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.textGray,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textGray,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MobileEmptyCard extends StatelessWidget {
  const MobileEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: MobilePortalStyle.panel,
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: AppColors.primaryStart, size: 26),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textGray,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}

class MobileActionTile extends StatelessWidget {
  const MobileActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle = '',
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfaceHighlight,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: AppColors.border, width: .7),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primaryStart, size: 25),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textGray,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class MobilePanel extends StatelessWidget {
  const MobilePanel({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.action,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final String? title, subtitle;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: MobilePortalStyle.panel,
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: const TextStyle(
                color: AppColors.textGray,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 8), action!],
          const SizedBox(height: 16),
        ],
        child,
      ],
    ),
  );
}

/// One mobile layout shared by all six role dashboards.
class MobileDashboardPage extends StatelessWidget {
  const MobileDashboardPage({
    super.key,
    required this.role,
    required this.name,
    required this.subtitle,
    required this.onRefresh,
    required this.metrics,
    required this.primaryAction,
    this.actions = const [],
    this.sections = const [],
    this.headerActions = const [],
    this.loading = false,
    this.error,
  });
  final String role, name, subtitle;
  final Future<void> Function() onRefresh;
  final List<Widget> metrics, actions, sections, headerActions;
  final Widget primaryAction;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: LayoutBuilder(
      builder: (context, box) {
        final gutter = box.maxWidth > 700 ? (box.maxWidth - 680) / 2 : 16.0;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 28),
          children: [
            MobilePortalHeader(
              eyebrow: role.toUpperCase(),
              title: 'Hello, $name',
              subtitle: subtitle,
              actions: headerActions,
            ),
            const SizedBox(height: 20),
            const MobileSectionHeading(
              title: 'At a glance',
              subtitle: 'Your latest overview',
            ),
            const SizedBox(height: 12),
            if (loading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(minHeight: 3),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MobileEmptyCard(
                  icon: Icons.cloud_off_outlined,
                  title: 'Overview unavailable',
                  subtitle: error!,
                ),
              ),
            MobileMetricGrid(children: metrics),
            const SizedBox(height: 20),
            primaryAction,
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 24),
              const MobileSectionHeading(
                title: 'Quick access',
                subtitle: 'Your everyday tools',
              ),
              const SizedBox(height: 12),
              MobileMetricGrid(children: actions),
            ],
            for (final section in sections) ...[
              const SizedBox(height: 24),
              section,
            ],
          ],
        );
      },
    ),
  );
}

class MobilePrimaryAction extends StatelessWidget {
  const MobilePrimaryAction({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.primaryStart,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 21,
            ),
          ],
        ),
      ),
    ),
  );
}

class MobileSectionHeading extends StatelessWidget {
  const MobileSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: const TextStyle(
                color: AppColors.textGray,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
      if (action != null) action!,
    ],
  );
}
