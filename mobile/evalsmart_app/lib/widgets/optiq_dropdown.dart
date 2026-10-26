import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Shared OptiQ picker. Values, callbacks and FormField validation stay with
/// the caller; only the field and its anchored option menu are presented here.
class OptiqDropdownFormField<T> extends FormField<T> {
  OptiqDropdownFormField({
    super.key,
    required this.items,
    required this.onChanged,
    T? value,
    T? initialValue,
    this.decoration = const InputDecoration(),
    this.hint,
    this.disabledHint,
    this.icon,
    this.style,
    this.isExpanded = false,
    this.selectedItemBuilder,
    this.focusNode,
    this.autofocus = false,
    this.onTap,
    this.searchable,
    this.searchHint,
    this.menuMaxHeight = 380,
    this.isPlain = false,
    super.onSaved,
    super.validator,
    super.autovalidateMode = AutovalidateMode.disabled,
  }) : super(
         initialValue: initialValue ?? value,
         builder: (field) =>
             (field as _OptiqDropdownFormFieldState<T>)._buildField(),
       );

  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;
  final Widget? hint;
  final Widget? disabledHint;
  final Widget? icon;
  final TextStyle? style;
  final bool isExpanded;
  final DropdownButtonBuilder? selectedItemBuilder;
  final FocusNode? focusNode;
  final bool autofocus;
  final VoidCallback? onTap;
  final bool? searchable;
  final String? searchHint;
  final double menuMaxHeight;
  final bool isPlain;

  @override
  FormFieldState<T> createState() => _OptiqDropdownFormFieldState<T>();
}

/// Borderless counterpart for existing inline selections (for example, the
/// reviewed answer A/B/C/D). It uses the same menu without changing its value.
class OptiqDropdownButton<T> extends OptiqDropdownFormField<T> {
  OptiqDropdownButton({
    super.key,
    required super.items,
    required super.onChanged,
    super.value,
    super.hint,
    super.disabledHint,
    super.icon,
    super.style,
    super.isExpanded,
    super.selectedItemBuilder,
    super.focusNode,
    super.autofocus,
    super.onTap,
    super.searchable,
    super.searchHint,
    super.menuMaxHeight,
  }) : super(isPlain: true);
}

class _OptiqDropdownFormFieldState<T> extends FormFieldState<T> {
  final GlobalKey _anchorKey = GlobalKey();
  late final FocusNode _ownFocus = FocusNode();
  _OptiqDropdownRoute<T>? _route;
  bool _focused = false;

  OptiqDropdownFormField<T> get _field => widget as OptiqDropdownFormField<T>;
  FocusNode get _focus => _field.focusNode ?? _ownFocus;
  bool get _enabled =>
      _field.onChanged != null && (_field.items?.isNotEmpty ?? false);

  @override
  void didChange(T? value) {
    super.didChange(value);
    _field.onChanged?.call(value);
  }

  @override
  void reset() {
    _dismissLater();
    super.reset();
    _field.onChanged?.call(value);
  }

  @override
  void didUpdateWidget(covariant OptiqDropdownFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      setValue(widget.initialValue);
    }
    final oldItems = oldWidget.items ?? <DropdownMenuItem<T>>[];
    final items = _field.items ?? <DropdownMenuItem<T>>[];
    final changed =
        oldItems.length != items.length ||
        List.generate(items.length, (i) => i).any(
          (i) =>
              oldItems[i].value != items[i].value ||
              oldItems[i].enabled != items[i].enabled,
        );
    if (!_enabled || changed || oldWidget.initialValue != widget.initialValue) {
      _dismissLater();
    }
  }

  void _dismissLater() {
    final route = _route;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void dispose() {
    _dismissLater();
    _ownFocus.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (!_enabled || _route != null) return;
    _field.onTap?.call();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final box = _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = navigator.overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final items = List<DropdownMenuItem<T>>.of(_field.items!);
    final labels = items.map((item) => _optionText(item.child)).toList();
    final label = _field.decoration.labelText;
    final route = _OptiqDropdownRoute<T>(
      anchor: box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
      items: items,
      labels: labels,
      selected: value,
      searchable:
          _field.searchable ??
          (items.length >= 8 ||
              (label?.toLowerCase().contains('department') ?? false)),
      searchHint:
          _field.searchHint ??
          (label == null
              ? 'Search options…'
              : 'Search ${label.toLowerCase()}…'),
      menuMaxHeight: _field.menuMaxHeight,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    );
    setState(() => _route = route);
    final choice = await navigator.push<_OptiqChoice>(route);
    if (!mounted) return;
    setState(() => _route = null);
    if (choice != null && _enabled) {
      final item = items[choice.index];
      item.onTap?.call();
      if (mounted) didChange(item.value);
    }
    if (mounted && _focus.canRequestFocus) _focus.requestFocus();
  }

  Widget _buildField() {
    final field = _field;
    final items = field.items ?? <DropdownMenuItem<T>>[];
    final index = items.indexWhere((item) => item.value == value);
    final label = index < 0 ? '' : _optionText(items[index].child);
    final hint = !_enabled ? field.disabledHint ?? field.hint : field.hint;
    final selected = field.selectedItemBuilder?.call(context);
    final Widget content;
    if (index < 0) {
      content =
          hint ??
          Text(
            field.decoration.hintText ?? '',
            overflow: TextOverflow.ellipsis,
          );
    } else if (selected != null && index < selected.length) {
      content = selected[index];
    } else if (label.isNotEmpty) {
      content = Tooltip(
        message: label,
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    } else {
      content = items[index].child;
    }
    final textStyle =
        (field.style ??
                Theme.of(context).textTheme.bodyMedium ??
                const TextStyle(fontSize: 14))
            .copyWith(
              color: _enabled ? AppColors.textDark : AppColors.textGray,
            );
    final arrow = IconTheme(
      data: IconThemeData(
        size: 19,
        color: _route != null ? AppColors.primaryStart : AppColors.textGray,
      ),
      child:
          field.icon ??
          Icon(
            _route == null
                ? Icons.keyboard_arrow_down_rounded
                : Icons.keyboard_arrow_up_rounded,
          ),
    );
    final row = DefaultTextStyle(
      style: textStyle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!field.isPlain || field.isExpanded)
            Expanded(child: content)
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: content,
            ),
          const SizedBox(width: 8),
          arrow,
        ],
      ),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    );
    final decoration = field.decoration
        .applyDefaults(Theme.of(context).inputDecorationTheme)
        .copyWith(
          enabled: _enabled,
          filled: true,
          fillColor: _enabled ? Colors.white : AppColors.surfaceMuted,
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(
              color: AppColors.primaryStart,
              width: 1.5,
            ),
          ),
          errorText: errorText ?? field.decoration.errorText,
          hintText: '',
        );
    return Semantics(
      button: true,
      enabled: _enabled,
      expanded: _route != null,
      child: Material(
        key: _anchorKey,
        color: Colors.transparent,
        child: InkWell(
          focusNode: _focus,
          autofocus: field.autofocus,
          onFocusChange: (focused) {
            if (mounted) setState(() => _focused = focused);
          },
          onTap: _enabled ? _open : null,
          borderRadius: BorderRadius.circular(10),
          child: field.isPlain
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: row,
                )
              : InputDecorator(
                  decoration: decoration,
                  isFocused: _focused || _route != null,
                  isEmpty:
                      index < 0 &&
                      hint == null &&
                      field.decoration.hintText == null,
                  child: row,
                ),
        ),
      ),
    );
  }
}

String _optionText(Widget child) {
  if (child is Text) return child.data ?? child.textSpan?.toPlainText() ?? '';
  if (child is RichText) return child.text.toPlainText();
  if (child is Flex) {
    return child.children.map(_optionText).where((s) => s.isNotEmpty).join(' ');
  }
  if (child is SingleChildRenderObjectWidget && child.child != null) {
    return _optionText(child.child!);
  }
  return '';
}

class _OptiqChoice {
  const _OptiqChoice(this.index);
  final int index;
}

class _OptiqDropdownRoute<T> extends PopupRoute<_OptiqChoice> {
  _OptiqDropdownRoute({
    required this.anchor,
    required this.items,
    required this.labels,
    required this.selected,
    required this.searchable,
    required this.searchHint,
    required this.menuMaxHeight,
    required this.barrierLabel,
    required this.themes,
  });

  final Rect anchor;
  final List<DropdownMenuItem<T>> items;
  final List<String> labels;
  final T? selected;
  final bool searchable;
  final String searchHint;
  final double menuMaxHeight;
  final CapturedThemes themes;

  @override
  final String barrierLabel;
  @override
  bool get barrierDismissible => true;
  @override
  Color? get barrierColor => null;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    return themes.wrap(
      CustomSingleChildLayout(
        delegate: _OptiqMenuLayout(
          anchor: anchor,
          padding: media.padding,
          keyboard: media.viewInsets.bottom,
          maxHeight: menuMaxHeight,
          wide: labels.any((label) => _codeLabel(label) != null),
        ),
        child: _OptiqDropdownMenu<T>(route: this),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(opacity: animation, child: child);
  }
}

class _OptiqMenuLayout extends SingleChildLayoutDelegate {
  _OptiqMenuLayout({
    required this.anchor,
    required this.padding,
    required this.keyboard,
    required this.maxHeight,
    required this.wide,
  });

  final Rect anchor;
  final EdgeInsets padding;
  final double keyboard;
  final double maxHeight;
  final bool wide;

  ({double top, double bottom, bool below, double height}) _space(Size size) {
    final top = padding.top + 8;
    final bottom = math.max(
      top,
      size.height - math.max(padding.bottom, keyboard) - 8,
    );
    final below = math.max(0.0, bottom - anchor.bottom - 6);
    final above = math.max(0.0, anchor.top - top - 6);
    final placeBelow = below >= math.min(280, maxHeight) || below >= above;
    final available = placeBelow ? below : above;
    return (
      top: top,
      bottom: bottom,
      below: placeBelow,
      height: math.min(maxHeight, available < 140 ? bottom - top : available),
    );
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    final space = _space(size);
    final width = math
        .min(
          math.max(0, size.width - padding.horizontal - 24),
          math.min(420, math.max(anchor.width, wide ? 358 : 240)),
        )
        .toDouble();
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: math.max(0, space.height),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final space = _space(size);
    final x = anchor.left.clamp(
      padding.left + 12,
      math.max(
        padding.left + 12,
        size.width - padding.right - childSize.width - 12,
      ),
    );
    final preferredY = space.below
        ? anchor.bottom + 6
        : anchor.top - childSize.height - 6;
    final y = preferredY.clamp(
      space.top,
      math.max(space.top, space.bottom - childSize.height),
    );
    return Offset(x.toDouble(), y.toDouble());
  }

  @override
  bool shouldRelayout(_OptiqMenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      padding != oldDelegate.padding ||
      keyboard != oldDelegate.keyboard ||
      maxHeight != oldDelegate.maxHeight ||
      wide != oldDelegate.wide;
}

({String code, String name})? _codeLabel(String label) {
  final match = RegExp(
    r'^([A-Z][A-Z0-9]{1,13})\s+[-–—·]\s+(.+)$',
  ).firstMatch(label);
  return match == null ? null : (code: match[1]!, name: match[2]!);
}

class _OptiqDropdownMenu<T> extends StatefulWidget {
  const _OptiqDropdownMenu({required this.route});
  final _OptiqDropdownRoute<T> route;

  @override
  State<_OptiqDropdownMenu<T>> createState() => _OptiqDropdownMenuState<T>();
}

class _OptiqDropdownMenuState<T> extends State<_OptiqDropdownMenu<T>> {
  final ScrollController _scroll = ScrollController();
  String _query = '';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (widget.route.items[index].enabled) {
      Navigator.of(context).pop(_OptiqChoice(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final query = _query.trim().toLowerCase();
    final visible = List.generate(
      route.items.length,
      (i) => i,
    ).where((i) => route.labels[i].toLowerCase().contains(query)).toList();
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
        SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) {
              Navigator.of(context).pop();
              return null;
            },
          ),
        },
        child: FocusTraversalGroup(
          child: Material(
            color: Colors.white,
            elevation: 8,
            shadowColor: AppColors.shadow.withValues(alpha: .22),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (route.searchable)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      autofocus: !{
                        TargetPlatform.android,
                        TargetPlatform.iOS,
                      }.contains(Theme.of(context).platform),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: route.searchHint,
                        isDense: true,
                        prefixIcon: const Icon(Icons.search_rounded, size: 19),
                        filled: true,
                        fillColor: const Color(0xFFF5F9FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      onChanged: (query) {
                        setState(() => _query = query);
                        if (_scroll.hasClients) _scroll.jumpTo(0);
                      },
                      onSubmitted: (_) {
                        final search = _query.trim().toLowerCase();
                        final enabled =
                            List.generate(route.items.length, (i) => i)
                                .where(
                                  (i) =>
                                      route.items[i].enabled &&
                                      route.labels[i].toLowerCase().contains(
                                        search,
                                      ),
                                )
                                .toList();
                        if (enabled.length == 1) _select(enabled.single);
                      },
                    ),
                  ),
                Flexible(
                  child: visible.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No options found',
                            style: TextStyle(color: AppColors.textGray),
                          ),
                        )
                      : Scrollbar(
                          controller: _scroll,
                          thumbVisibility: visible.length > 5,
                          child: ListView.builder(
                            controller: _scroll,
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(6),
                            itemCount: visible.length,
                            itemBuilder: (context, position) {
                              final index = visible[position];
                              final item = route.items[index];
                              final label = route.labels[index];
                              final code = _codeLabel(label);
                              final selected = item.value == route.selected;
                              return Semantics(
                                selected: selected,
                                enabled: item.enabled,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Material(
                                    color: selected
                                        ? AppColors.primarySoft
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    child: InkWell(
                                      onTap: item.enabled
                                          ? () => _select(index)
                                          : null,
                                      borderRadius: BorderRadius.circular(8),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 46,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              if (code != null) ...[
                                                Container(
                                                  width: 74,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                        vertical: 8,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? const Color(
                                                            0xFFC8E3FC,
                                                          )
                                                        : const Color(
                                                            0xFFEEF4F9,
                                                          ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          7,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    code.code,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: AppColors
                                                          .primaryStart,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 11),
                                              ],
                                              Expanded(
                                                child: label.isEmpty
                                                    ? item.child
                                                    : Text(
                                                        code?.name ?? label,
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          height: 1.4,
                                                          color: item.enabled
                                                              ? AppColors
                                                                    .textDark
                                                              : AppColors
                                                                    .textGray,
                                                        ),
                                                      ),
                                              ),
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                width: 18,
                                                child: selected
                                                    ? const Icon(
                                                        Icons.check_rounded,
                                                        size: 18,
                                                        color: AppColors
                                                            .primaryStart,
                                                      )
                                                    : null,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
                if (route.searchable)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8FBFE),
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Text(
                      '${visible.length} option${visible.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
