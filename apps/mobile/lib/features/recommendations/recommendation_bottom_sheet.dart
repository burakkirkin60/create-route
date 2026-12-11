import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Expandable recommendation panel developed for SCRUM-109.
class RecommendationBottomSheet extends StatefulWidget {
  const RecommendationBottomSheet({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.revealKey,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// When this changes to a new non-null value, the panel opens (if it is
  /// collapsed) and scrolls back to the first item. Used to show a place the
  /// user picked on the map, which the caller lists first.
  final Object? revealKey;

  @override
  State<RecommendationBottomSheet> createState() =>
      _RecommendationBottomSheetState();
}

class _RecommendationBottomSheetState extends State<RecommendationBottomSheet> {
  static const Color _primaryColor = Color(0xFF234638);
  static const Color _secondaryColor = Color(0xFF64766B);

  final DraggableScrollableController _controller =
      DraggableScrollableController();

  // Latest layout values, used by [_reveal].
  ScrollController? _scrollController;
  double _middleSize = 0.5;

  @override
  void didUpdateWidget(covariant RecommendationBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revealKey != null && widget.revealKey != oldWidget.revealKey) {
      // After this frame, so the sheet has laid out the new items.
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  void _reveal() {
    if (!mounted) return;
    final scrollController = _scrollController;
    if (scrollController != null && scrollController.hasClients) {
      scrollController.jumpTo(0);
    }
    if (_controller.isAttached && _controller.size < _middleSize - 0.01) {
      _controller.animateTo(
        _middleSize,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePanel(
    double minSize,
    double middleSize,
    ScrollController scrollController,
  ) {
    if (!_controller.isAttached) return;

    final isExpanded = _controller.size > minSize + 0.01;

    if (isExpanded && scrollController.hasClients) {
      scrollController.jumpTo(0);
    }

    _controller.animateTo(
      isExpanded ? minSize : middleSize,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;

        if (!height.isFinite || height <= 0) {
          return const SizedBox.shrink();
        }

        final textSize = MediaQuery.textScalerOf(context).scale(14);

        final headerHeight = math.min(
          height,
          math.max(72.0, 40.0 + textSize * 2.5),
        );

        final minSize = headerHeight / height;
        final maxSize = math.max(0.80, minSize);
        final middleSize = (minSize + maxSize) / 2;

        final canExpand = maxSize > minSize;
        _middleSize = middleSize;

        return DraggableScrollableSheet(
          controller: _controller,
          initialChildSize: minSize,
          minChildSize: minSize,
          maxChildSize: maxSize,
          snap: canExpand,
          snapSizes: canExpand ? [middleSize] : null,
          shouldCloseOnMinExtent: false,
          builder: (context, scrollController) {
            _scrollController = scrollController;
            return Material(
              color: Colors.white,
              elevation: 6,
              clipBehavior: Clip.antiAlias,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
              child: CustomScrollView(
                controller: scrollController,
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PanelHeaderDelegate(
                      height: headerHeight,
                      child: Material(
                        color: Colors.white,
                        child: InkWell(
                          key: const Key(
                            'recommendation_panel_toggle',
                          ),
                          onTap: canExpand
                              ? () => _togglePanel(
                                    minSize,
                                    middleSize,
                                    scrollController,
                                  )
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              16,
                              8,
                              16,
                              8,
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 36,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB8C5BC),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        color: _primaryColor,
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text(
                                          'Turistik mekân önerileri',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: _primaryColor,
                                          ),
                                        ),
                                      ),
                                      AnimatedBuilder(
                                        animation: _controller,
                                        builder: (context, child) {
                                          final expanded = _controller
                                                  .isAttached &&
                                              _controller.size > minSize + 0.01;

                                          return Icon(
                                            expanded
                                                ? Icons.keyboard_arrow_down
                                                : Icons.keyboard_arrow_up,
                                            color: _primaryColor,
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (widget.itemCount == 0)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 40,
                              color: _secondaryColor,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Uygun mekân bulunamadı.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _secondaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        12,
                        4,
                        12,
                        16,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: 8,
                              ),
                              child: widget.itemBuilder(
                                context,
                                index,
                              ),
                            );
                          },
                          childCount: widget.itemCount,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PanelHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _PanelHeaderDelegate({
    required this.height,
    required this.child,
  });

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(
    covariant _PanelHeaderDelegate oldDelegate,
  ) {
    return height != oldDelegate.height || child != oldDelegate.child;
  }
}
