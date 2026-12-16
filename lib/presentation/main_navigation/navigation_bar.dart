import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:bridge/export_bridge.dart';
import 'package:cc_bridge/export_cc_bridge.dart' show getIt;
import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantLauncher;
import 'package:cc_mixin/export_cc_mixin.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/navigation/domain_router.gr.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import 'logic/navigation_bar_intro.dart';
import 'logic/navigation_logic_mixin.dart';

/// Main navigation view.
///
/// Layout: Phân bổ · (＋ Giao dịch) · Hồ sơ
/// History is accessible via the action button on the Giao dịch tab.
/// Budget is accessible from the Phân bổ tab ("Xem tất cả"), not a top-level tab.
///
/// Bottom bar or side rail by window size comes from
/// [CcAdaptiveNavigationScaffold]; this view only supplies the app's tabs,
/// splash, double back to exit and system bar style.
@RoutePage()
class NavigationBar extends StatefulWidget {
  const NavigationBar({super.key});

  @override
  State<NavigationBar> createState() => _NavigationBarState();
}

class _NavigationBarState extends State<NavigationBar>
    with CcDoubleBackToExitMixin, NavigationLogicMixin {
  // Bar index i is MainTab.values[i]; entry ("Giao dịch") sits in the middle
  // and is the tab the bar opens on. The rail still raises it.
  static final int _indexEntry = MainTab.entry.index;

  // Singleton to persist index across hot reload.
  static int? _persistentIndex;

  int get _currentIndex => _persistentIndex ?? _indexEntry;

  void _setIndex(int index) {
    _persistentIndex = index;
    handleTabRefresh(index);
    setState(() {});
  }

  late final MainTabContract _tabRequests = getIt<MainTabContract>();

  static const String _budgetIcon = 'assets/icon/nav_budget.webp';
  static const String _transactionIcon = 'assets/icon/nav_transaction.webp';
  static const String _profileIcon = 'assets/icon/nav_profile.webp';

  /// Opens and closes the frosted bar; see [CcGlassNavigationBar].
  final CcGlassNavigationController _barController =
      CcGlassNavigationController();

  @override
  void initState() {
    super.initState();
    _tabRequests.requestedTab.addListener(_showRequestedTab);
    mainShell.hasBarHeldHidden.addListener(_syncBarHold);
  }

  @override
  void dispose() {
    _tabRequests.requestedTab.removeListener(_showRequestedTab);
    mainShell.hasBarHeldHidden.removeListener(_syncBarHold);
    _barController.dispose();
    super.dispose();
  }

  /// Introduces the bar. The very first launch shows every tab and keeps them
  /// there, so a new user sees where they can go; every later launch opens the
  /// bar for a moment and lets it settle back to the current tab. The bar
  /// mounts collapsed and opens on the next frame, so the user watches it grow
  /// instead of finding it already open.
  @override
  void onContentReady() => unawaited(_introduceBar());

  Future<void> _introduceBar() async {
    var isFirstLaunch = false;
    try {
      isFirstLaunch = await const NavigationBarIntro().takeFirstLaunch();
    } on Exception {
      // Storage failed: treat it as a returning user, the quieter choice.
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      isFirstLaunch ? _barController.expand() : _barController.reveal();
    });
  }

  /// A feature (a voice dictation) wants the whole screen: the bar goes away
  /// and comes back when it is done.
  void _syncBarHold() {
    if (mainShell.hasBarHeldHidden.value) {
      _barController.holdHidden();
    } else {
      _barController.releaseHidden();
    }
  }

  void _showRequestedTab() {
    final tab = _tabRequests.requestedTab.value;
    if (tab == null || !mounted) return;
    _tabRequests.markShown();
    _setIndex(tab.index);
  }

  @override
  bool handleCustomNavigation() {
    if (_currentIndex != _indexEntry) {
      _setIndex(_indexEntry);
      return true;
    }
    return false;
  }

  @override
  bool get shouldEnableDoubleBackToExit => _currentIndex == _indexEntry;

  @override
  String get backPressMessage =>
      el.tr(PrjLocaleKeys.common_press_back_again_to_exit);

  @override
  void showBackPressHint(BuildContext context, String message) =>
      showDoubleBackPressSnackBar(context, message);

  /// The Pop icon [name] for an unselected tab; null keeps the Material icon.
  Widget Function(double size)? _popIcon(String name) => context.hasPopStyle
      ? (size) => PrjStyleIcon(
          popIcon: name,
          popSize: size * 1.05,
          child: const SizedBox.shrink(),
        )
      : null;

  /// A tab icon from the nav icon set: a white-on-clear image the bar tints
  /// with the selected or unselected colour. The Pop style draws the colour
  /// art [popIcon] instead, the same in both states (the bar marks the
  /// selected tab by size, shadow and label); the art leaves room for its own
  /// shadow, so it is drawn a little larger to match the glyphs.
  Widget Function(double size, Color color) _navIcon(
    String asset,
    String popIcon,
  ) =>
      (size, color) => PrjStyleIcon(
        popIcon: popIcon,
        popSize: size * 1.1,
        child: Image.asset(
          asset,
          width: size,
          height: size,
          color: color,
          colorBlendMode: BlendMode.srcIn,
          filterQuality: FilterQuality.high,
        ),
      );

  List<CcCurvedNavigationItem> get _destinations => [
    CcCurvedNavigationItem(
      inactiveIcon: Icons.pie_chart_outline,
      activeIcon: Icons.pie_chart,
      inactiveIconBuilder: _popIcon(PrjPopIcons.chart),
      iconBuilder: _navIcon(_budgetIcon, PrjPopIcons.navAllocation),
      label: el.tr(PrjLocaleKeys.nav_budget_allocation_tab),
      badgeWidget: mainShell.tabBadge(MainTab.budget),
    ),
    // Centre "＋" — opens the Chi/Thu entry form.
    CcCurvedNavigationItem(
      inactiveIcon: Icons.add,
      activeIcon: Icons.add,
      iconBuilder: _navIcon(_transactionIcon, PrjPopIcons.navTransaction),
      label: el.tr(PrjLocaleKeys.nav_transaction),
      badgeWidget: mainShell.tabBadge(MainTab.entry),
    ),
    CcCurvedNavigationItem(
      inactiveIcon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      inactiveIconBuilder: _popIcon(PrjPopIcons.user),
      iconBuilder: _navIcon(_profileIcon, PrjPopIcons.navProfile),
      label: el.tr(PrjLocaleKeys.nav_profile),
      badgeWidget: mainShell.tabBadge(MainTab.profile),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final hasDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = context.ccColorScheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (hasDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: CcBaseColors.transparent,
            systemNavigationBarColor: scheme.background,
            systemNavigationBarIconBrightness: hasDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, result) =>
            onPopInvokedWithResult(context, didPop, result),
        // No SafeArea here: pages manage their own (e.g. immersive gradient
        // headers that run under the status bar).
        //
        // The destinations read the tab badges, so they are built inside
        // watchTabs and the shell rebuilds when a badge changes. The page
        // keeps its state across that rebuild (the scaffold keys it).
        child: mainShell.watchTabs(
          () => CcAdaptiveNavigationScaffold(
            destinations: _destinations,
            navigationBuilder: _buildNavigation,
            currentIndex: _currentIndex,
            onSelect: _setIndex,
            primaryIndex: _indexEntry,
            hasNavigation: !showSplash,
            style: CcNavigationBarStyle.glass,
            glassController: _barController,
            glassLayout: CcGlassNavigationLayout.stacked,
            activeColor: context.ccColorScheme.primary,
            activeIconColor: context.ccColorScheme.onPrimary,
            fabColor: context.ccColorScheme.primary,
            inactiveColor: context.hasPopStyle && !hasDark
                ? PrjColors.popNavInactive
                : null,
            inactiveLabelWeight: context.popWeight(FontWeight.w600),
            barHeight: context.respDim(76),
            body: CcFadePageWrapper(child: _buildContent()),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigation(Widget navigation) {
    if (_currentIndex != _indexEntry ||
        context.windowSizeClass.hasAtLeast(CcWindowSizeClass.expanded)) {
      return navigation;
    }
    return ListenableBuilder(
      listenable: _barController,
      builder: (context, _) => CcAssistantLauncher(
        hasNavigationOverlay: true,
        hasVisible: !_barController.hasHidden,
        label: el.tr(PrjLocaleKeys.assistant_title),
        artwork: context.assistantArtwork,
        onOpen: () => context.router.push(const FinancialAssistantRoute()),
        child: navigation,
      ),
    );
  }

  Widget _buildContent() {
    if (showSplash) return const Center(child: CcLoadingIconWidget());
    final page = mainShell.buildTab(MainTab.fromIndex(_currentIndex));
    if (_currentIndex != _indexEntry ||
        !context.windowSizeClass.hasAtLeast(CcWindowSizeClass.expanded)) {
      return page;
    }
    return ValueListenableBuilder<bool>(
      valueListenable: mainShell.hasBarHeldHidden,
      child: page,
      builder: (context, hasBarHeldHidden, child) => CcAssistantLauncher(
        hasVisible: !hasBarHeldHidden,
        label: el.tr(PrjLocaleKeys.assistant_title),
        artwork: context.assistantArtwork,
        onOpen: () => context.router.push(const FinancialAssistantRoute()),
        child: child!,
      ),
    );
  }
}
