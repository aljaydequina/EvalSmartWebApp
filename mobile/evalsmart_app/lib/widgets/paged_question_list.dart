import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paginates the editor display only; callers retain the complete question list.
class PagedQuestionList extends StatefulWidget {
  const PagedQuestionList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  @override
  State<PagedQuestionList> createState() => _PagedQuestionListState();
}

class _PagedQuestionListState extends State<PagedQuestionList> {
  static const _pageSize = 10;
  final _top = GlobalKey();
  int _page = 0;
  int get _pages => math.max(1, (widget.itemCount / _pageSize).ceil());

  @override
  void didUpdateWidget(covariant PagedQuestionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _page = math.min(_page, _pages - 1);
  }

  void _changePage(int page) {
    setState(() => _page = page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _top.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  Widget _controls() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: _page == 0 ? null : () => _changePage(_page - 1),
          icon: const Icon(Icons.chevron_left),
          label: const Text('Previous'),
        ),
        Text('Page ${_page + 1} of $_pages'),
        OutlinedButton.icon(
          onPressed: _page + 1 >= _pages ? null : () => _changePage(_page + 1),
          icon: const Icon(Icons.chevron_right),
          label: const Text('Next'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final start = _page * _pageSize;
    final end = math.min(start + _pageSize, widget.itemCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          key: _top,
          liveRegion: true,
          child: Text(
            widget.itemCount == 0
                ? 'No questions'
                : 'Questions ${start + 1}–$end of ${widget.itemCount}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        if (_pages > 1) _controls() else const SizedBox(height: 12),
        for (var i = start; i < end; i++) widget.itemBuilder(context, i),
        if (_pages > 1) _controls(),
      ],
    );
  }
}
