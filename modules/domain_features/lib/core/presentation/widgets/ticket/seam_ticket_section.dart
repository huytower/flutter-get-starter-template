import 'dart:math' as math;

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'peeking_title_ticket.dart';

/// A [hero] banner with a [body] under it, titled by one [PeekingTitleTicket]
/// that lies over the seam between the two instead of a title row of its own.
///
/// The ticket carries the [title] and the [actions] (the buttons that used to
/// sit on the title row), and is tucked at the right edge: it only covers the
/// banner's bottom padding and the top of the body, so the two stay
/// [CcPaddingParams.SPACE_SM] apart. Painted in front of both, with the
/// section's height expanded when needed so [badge] (and any hint bubble below
/// it) stays inside hit-testable bounds.
///
/// ```dart
/// SeamTicketSection(
///   hero: banner,
///   body: list,
///   title: 'Wallets',
///   actions: Row(children: [addButton, seeAllButton]),
/// )
/// ```
class SeamTicketSection extends StatelessWidget {
  const SeamTicketSection({
    super.key,
    required this.hero,
    required this.body,
    required this.title,
    required this.actions,
    this.badge,
    this.hasHeroBleed = false,
  });

  /// Spans the full width; the ticket overlaps its bottom edge.
  final Widget hero;

  /// Under the [hero]; the ticket overlaps its top edge.
  final Widget body;

  final String title;

  /// Shown after the title, inside the ticket: they only react once the ticket
  /// is pulled out (see [PeekingTitleTicket.trailing]).
  final Widget actions;

  /// A hint (e.g. a guideline badge) on the part of the ticket that shows
  /// while it is tucked away; null for none.
  final Widget? badge;

  /// Lets the [hero] run to the screen edge on a flip phone cover instead of
  /// clearing its status column.
  final bool hasHeroBleed;

  @override
  Widget build(BuildContext context) {
    final gap = context.respPadding(CcPaddingParams.SPACE_SM);
    final badge = this.badge;

    return _SeamTicketLayout(
      gap: gap,
      badgeTopInset: context.respPadding(CcPaddingParams.SPACE_XS),
      badgeRightInset: context.respDim(48),
      children: [
        _SeamSlotWidget(
          slot: _SeamSlot.hero,
          // Clears a flip cover's status column; the ticket does not.
          child: hasHeroBleed ? hero : CcContentPadding(child: hero),
        ),
        _SeamSlotWidget(slot: _SeamSlot.body, child: body),
        _SeamSlotWidget(
          slot: _SeamSlot.ticket,
          child: PeekingTitleTicket(title: title, trailing: actions),
        ),
        if (badge != null) _SeamSlotWidget(slot: _SeamSlot.badge, child: badge),
      ],
    );
  }
}

enum _SeamSlot { hero, body, ticket, badge }

class _SeamParentData extends ContainerBoxParentData<RenderBox> {
  _SeamSlot? slot;
}

class _SeamSlotWidget extends ParentDataWidget<_SeamParentData> {
  const _SeamSlotWidget({required this.slot, required super.child});

  final _SeamSlot slot;

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData! as _SeamParentData;
    if (parentData.slot != slot) {
      parentData.slot = slot;
      final targetParent = renderObject.parent;
      if (targetParent is RenderObject) targetParent.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _SeamTicketLayout;
}

class _SeamTicketLayout extends MultiChildRenderObjectWidget {
  const _SeamTicketLayout({
    required this.gap,
    required this.badgeTopInset,
    required this.badgeRightInset,
    required super.children,
  });

  final double gap;
  final double badgeTopInset;
  final double badgeRightInset;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderSeamTicketLayout(
      gap: gap,
      badgeTopInset: badgeTopInset,
      badgeRightInset: badgeRightInset,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSeamTicketLayout renderObject,
  ) {
    renderObject
      ..gap = gap
      ..badgeTopInset = badgeTopInset
      ..badgeRightInset = badgeRightInset;
  }
}

class _RenderSeamTicketLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SeamParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SeamParentData> {
  _RenderSeamTicketLayout({
    required double gap,
    required double badgeTopInset,
    required double badgeRightInset,
  }) : _gap = gap,
       _badgeTopInset = badgeTopInset,
       _badgeRightInset = badgeRightInset;

  double _gap;
  set gap(double value) {
    if (_gap == value) return;
    _gap = value;
    markNeedsLayout();
  }

  double _badgeTopInset;
  set badgeTopInset(double value) {
    if (_badgeTopInset == value) return;
    _badgeTopInset = value;
    markNeedsLayout();
  }

  double _badgeRightInset;
  set badgeRightInset(double value) {
    if (_badgeRightInset == value) return;
    _badgeRightInset = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SeamParentData) {
      child.parentData = _SeamParentData();
    }
  }

  RenderBox? _childFor(_SeamSlot slot) {
    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as _SeamParentData;
      if (data.slot == slot) return child;
      child = data.nextSibling;
    }
    return null;
  }

  @override
  void performLayout() {
    final tightWidth = BoxConstraints.tightFor(width: constraints.maxWidth);
    final loose = constraints.loosen();

    final hero = _childFor(_SeamSlot.hero)!;
    final body = _childFor(_SeamSlot.body)!;
    final ticket = _childFor(_SeamSlot.ticket)!;
    final badge = _childFor(_SeamSlot.badge);

    hero.layout(tightWidth, parentUsesSize: true);
    body.layout(tightWidth, parentUsesSize: true);
    // Unbounded width: the ticket is wider than the section on a narrow phone
    // and is slid mostly out of view, so it must not be squeezed into the
    // section's width (that overflows its title and actions row).
    ticket.layout(
      BoxConstraints(maxHeight: loose.maxHeight),
      parentUsesSize: true,
    );

    final heroHeight = hero.size.height;
    final ticketY = math.max(
      0.0,
      heroHeight + _gap / 2 - ticket.size.height / 2,
    );
    final ticketX = constraints.maxWidth - ticket.size.width;

    (hero.parentData! as _SeamParentData).offset = Offset.zero;
    (body.parentData! as _SeamParentData).offset = Offset(0, heroHeight + _gap);
    (ticket.parentData! as _SeamParentData).offset = Offset(ticketX, ticketY);

    var maxBottom = math.max(
      heroHeight + _gap + body.size.height,
      ticketY + ticket.size.height,
    );

    if (badge != null) {
      final badgeMaxWidth = (constraints.maxWidth - _badgeRightInset).clamp(
        0.0,
        constraints.maxWidth,
      );
      badge.layout(
        BoxConstraints(maxWidth: badgeMaxWidth),
        parentUsesSize: true,
      );
      final badgeX =
          constraints.maxWidth - _badgeRightInset - badge.size.width;
      final badgeY = ticketY + _badgeTopInset;
      (badge.parentData! as _SeamParentData).offset = Offset(badgeX, badgeY);

      maxBottom = math.max(maxBottom, badgeY + badge.size.height);
    }

    size = constraints.constrain(Size(constraints.maxWidth, maxBottom));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }
}
