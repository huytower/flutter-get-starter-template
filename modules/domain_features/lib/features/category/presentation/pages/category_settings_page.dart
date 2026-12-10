import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../../../core/get_x/prj_get_view.dart';
import '../get_x/category_settings_controller.dart';
import '../widgets/category_settings_list.dart';

class CategorySettingsPage extends StatefulWidget {
  const CategorySettingsPage({super.key, this.initialSection});

  /// [CategoryType] of the section to scroll to once the list is ready (e.g.
  /// [CategoryType.income] when opened from the Income form). Null keeps the
  /// list at the top.
  final String? initialSection;

  /// Pushes the page, optionally scrolled to [initialSection].
  static Future<bool?> open(BuildContext context, {String? initialSection}) {
    return Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => CategorySettingsPage(initialSection: initialSection),
      ),
    );
  }

  @override
  State<CategorySettingsPage> createState() => _CategorySettingsPageState();
}

class _CategorySettingsPageState extends State<CategorySettingsPage> {
  /// One key per section header, by [CategoryType], so a section can be
  /// scrolled into view.
  final Map<String, GlobalKey> _sectionKeys = {
    CategoryType.expense: GlobalKey(debugLabel: 'category_section_expense'),
    CategoryType.income: GlobalKey(debugLabel: 'category_section_income'),
    CategoryType.investment: GlobalKey(
      debugLabel: 'category_section_investment',
    ),
    CategoryType.liability: GlobalKey(debugLabel: 'category_section_liability'),
  };

  Worker? _layoutStatusWorker;
  bool _initialSectionRevealed = false;

  @override
  void initState() {
    super.initState();
    final CategorySettingsController controller;
    if (!Get.isRegistered<CategorySettingsController>()) {
      controller = Get.put(getIt<CategorySettingsController>());
    } else {
      controller = Get.find<CategorySettingsController>();
      // load() sets Rx state synchronously; running it inside initState
      // (during the build phase) marks live Obx widgets dirty mid-build and
      // throws. Defer it to after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.load();
      });
    }

    // The list only exists once loading finishes, so try now and again on
    // every status change until the target header has been laid out.
    if (widget.initialSection != null) {
      _layoutStatusWorker = ever(
        controller.layoutStatus,
        (_) => _revealInitialSection(),
      );
      _revealInitialSection();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (getIt<GuidelineProvider>().hasAvailable) {
        getIt<GuidelineProvider>().completeTask('categories');
      }
    });
  }

  /// Scrolls to the requested section header once it has been laid out.
  ///
  /// The header is not in the tree right after loading finishes: the list
  /// sits inside a `CcFadePageWrapper`, which only builds its child ~50ms after
  /// mounting. So keep retrying for a short while instead of giving up on the
  /// first miss.
  void _revealInitialSection([int attemptsLeft = 20]) {
    if (!mounted || _initialSectionRevealed) return;

    final controller = Get.find<CategorySettingsController>();
    // On the very first open the status is not `loading` yet and the list is
    // still empty; scrolling then would be undone by the reload that follows.
    final hasLoading =
        controller.layoutStatus.value == CcLayoutStatus.loading ||
        controller.groups.isEmpty;
    final headerContext = hasLoading
        ? null
        : _sectionKeys[widget.initialSection]?.currentContext;

    if (headerContext == null) {
      // While loading, the status worker calls back in once it finishes.
      if (hasLoading || attemptsLeft <= 0) return;
      Future.delayed(
        const Duration(milliseconds: 50),
        () => _revealInitialSection(attemptsLeft - 1),
      );
      return;
    }

    _initialSectionRevealed = true;
    Scrollable.ensureVisible(
      headerContext,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _layoutStatusWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _CategorySettingsView(sectionKeys: _sectionKeys);
}

class _CategorySettingsView extends PrjGetView<CategorySettingsController> {
  const _CategorySettingsView({required this.sectionKeys});

  final Map<String, GlobalKey> sectionKeys;

  @override
  bool get enableAppBar => true;

  @override
  bool get useSafeArea => false;

  @override
  Widget onPageBodyWrapper(BuildContext context, Widget content) =>
      CcSideSafeArea(bleedCoverEnd: true, padVertical: true, child: content);

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return _buildAppBar(context);
  }

  @override
  Widget buildContent(BuildContext context) {
    return _buildBody(context);
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return CcGradientAppBar.create(
      context,
      leading: CcIconButton.bouncing(
        icon: CcPackIcon(
          Icons.arrow_back_ios_new_rounded,
          color: context.ccColorScheme.onPrimary,
          size: context.respIconSize(baseSize: 24),
        ),
        onTap: () => Navigator.of(context).pop(),
      ),
      title: Center(
        child: CcText(
          el.tr(PrjLocaleKeys.category_settings_title),
          textStyle: context.ccTextTheme.titleMedium?.copyWith(
            fontWeight: CcTypographyParams.bold,
            color: context.ccColorScheme.onPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Obx(() {
      if (controller.layoutStatus.value == CcLayoutStatus.loading) {
        return const Center(child: CcLoadingIconWidget());
      }
      return CcFadePageWrapper(
        child: Column(
          children: [
            const CcSpaceMD(),
            _buildSubtitle(context),
            Expanded(
              child: ShaderMask(
                shaderCallback: (Rect rect) {
                  return LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      context.ccColorScheme.surface,
                      context.ccColorScheme.surface,
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.92, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: CategorySettingsList(
                  controller: controller,
                  sectionKeys: sectionKeys,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSubtitle(BuildContext context) {
    return CcSymmetricPadding(
      horizontal: CcPaddingParams.PAGE_SM,
      child: CcText(
        el.tr(PrjLocaleKeys.category_settings_subtitle),
        textStyle: context.ccTextTheme.bodySmall?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant.withAlpha(80),
        ),
      ),
    );
  }
}
