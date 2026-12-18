import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../shared/context_ext.dart';

/// Bottom navigation with the main tabs. When they don't all fit (narrow
/// phones, or more tabs in the future) the bar slides sideways.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: l.navHome,
      ),
      NavigationDestination(
        icon: const Icon(Icons.groups_outlined),
        selectedIcon: const Icon(Icons.groups_rounded),
        label: l.navTeam,
      ),
      NavigationDestination(
        icon: const Icon(Icons.directions_run_outlined),
        selectedIcon: const Icon(Icons.directions_run_rounded),
        label: l.navTraining,
      ),
      NavigationDestination(
        icon: const Icon(Icons.sports_soccer_outlined),
        selectedIcon: const Icon(Icons.sports_soccer_rounded),
        label: l.navMatches,
      ),
      NavigationDestination(
        icon: const Icon(Icons.checkroom_outlined),
        selectedIcon: const Icon(Icons.checkroom_rounded),
        label: l.navEquipment,
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline_rounded),
        selectedIcon: const Icon(Icons.person_rounded),
        label: l.navProfile,
      ),
    ];
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: ScrollableNavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: destinations,
      ),
    );
  }
}

/// A [NavigationBar] that keeps every destination at least [minItemWidth]
/// wide. When they don't fit the screen, the bar scrolls sideways (swipe),
/// a soft fade shows there is more, and the selected tab is kept in view.
class ScrollableNavigationBar extends StatefulWidget {
  const ScrollableNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.minItemWidth = 84,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> destinations;
  final double minItemWidth;

  @override
  State<ScrollableNavigationBar> createState() =>
      _ScrollableNavigationBarState();
}

class _ScrollableNavigationBarState extends State<ScrollableNavigationBar> {
  final _controller = ScrollController();
  double _viewport = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant ScrollableNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(true));
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  // Redraws the fades at the edges.
  void _onScroll() => setState(() {});

  /// Scrolls so the selected tab is fully visible.
  void _reveal(bool animate) {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    final item = widget.minItemWidth;
    final start = widget.selectedIndex * item;
    final end = start + item;
    double? target;
    if (start < position.pixels) {
      target = start - item / 2;
    } else if (end > position.pixels + _viewport) {
      target = end - _viewport + item / 2;
    }
    if (target == null) return;
    target = target.clamp(0.0, position.maxScrollExtent);
    if (animate) {
      _controller.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      _controller.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bar = NavigationBar(
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      destinations: widget.destinations,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final needed = widget.destinations.length * widget.minItemWidth;
        if (needed <= constraints.maxWidth) return bar;

        final firstLayout = _viewport == 0;
        _viewport = constraints.maxWidth;
        if (firstLayout) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(false));
        }
        final background =
            NavigationBarTheme.of(context).backgroundColor ??
            Theme.of(context).colorScheme.surfaceContainer;
        final position = _controller.hasClients ? _controller.position : null;
        final moreLeft = position != null && position.pixels > 1;
        final moreRight =
            position == null || position.pixels < position.maxScrollExtent - 1;

        Widget fade({required bool left}) => Positioned(
          top: 0,
          bottom: 0,
          left: left ? 0 : null,
          right: left ? null : 0,
          width: 28,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: left ? Alignment.centerLeft : Alignment.centerRight,
                  end: left ? Alignment.centerRight : Alignment.centerLeft,
                  colors: [background, background.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
        );

        return ColoredBox(
          color: background,
          child: Stack(
            children: [
              SingleChildScrollView(
                key: const Key('navScroll'),
                controller: _controller,
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: needed, child: bar),
              ),
              if (moreLeft) fade(left: true),
              if (moreRight) fade(left: false),
            ],
          ),
        );
      },
    );
  }
}
