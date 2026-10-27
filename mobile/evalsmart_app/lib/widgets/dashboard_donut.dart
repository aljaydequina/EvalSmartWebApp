import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'dashboard_preview.dart';

List<DashboardBar> dashboardTopSubjects(
  List<DashboardBar> subjects, {
  required void Function(List<DashboardBar>) onOthers,
}) {
  final sorted = List<DashboardBar>.of(subjects)
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.label.compareTo(b.label);
    });
  if (sorted.length <= 5) return sorted;
  final others = sorted.skip(5).toList();
  return [
    ...sorted.take(5),
    DashboardBar(
      'Others (${others.length})',
      others.fold<int>(0, (sum, item) => sum + item.value),
      onTap: () => onOthers(others),
    ),
  ];
}

/// Equal-height panels on desktop; full-width panels on small screens.
class DashboardPanelPair extends StatelessWidget {
  const DashboardPanelPair({
    super.key,
    required this.first,
    required this.second,
  });
  final Widget first, second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (box.maxWidth < 700 || scale > 1.4) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 16), second],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: first),
            const SizedBox(width: 16),
            Expanded(child: second),
          ],
        ),
      );
    },
  );
}

class DashboardDonutChart extends StatelessWidget {
  const DashboardDonutChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
    required this.totalLabel,
    this.loading = false,
    this.error,
    this.onViewAll,
  });
  final String title, subtitle, totalLabel;
  final List<DashboardBar> items;
  final bool loading;
  final String? error;
  final VoidCallback? onViewAll;

  static const _colors = [
    Color(0xff0072ce),
    Color(0xff00a6a6),
    Color(0xff7659c9),
    Color(0xffe59c26),
    Color(0xffdf637a),
    Color(0xff3c915c),
  ];

  @override
  Widget build(BuildContext context) {
    final total = items.fold<int>(
      0,
      (sum, item) => sum + math.max(0, item.value),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: .2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle),
          const SizedBox(height: 10),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error != null)
            Text(error!)
          else ...[
            Center(
              child: Semantics(
                label: '$total $totalLabel',
                image: true,
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: CustomPaint(
                    painter: _DashboardDonutPainter(
                      items.map((e) => math.max(0, e.value)).toList(),
                      _colors,
                      Theme.of(context).dividerColor.withValues(alpha: .2),
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: FittedBox(
                          child: Text(
                            '$total',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              totalLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const Text('No data available yet.', textAlign: TextAlign.center)
            else
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < items.length; i++)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 250),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: items[i].onTap,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _colors[i % _colors.length],
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    '${items[i].label}: ${items[i].value}',
                                  ),
                                ),
                                if (items[i].onTap != null) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.chevron_right, size: 16),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
          if (!loading && error == null && onViewAll != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onViewAll,
                child: const Text('View all subjects'),
              ),
            ),
        ],
      ),
    );
  }
}

// Same segmented-ring approach as the Department Head overview.
class _DashboardDonutPainter extends CustomPainter {
  const _DashboardDonutPainter(this.values, this.colors, this.background);
  final List<int> values;
  final List<Color> colors;
  final Color background;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 10;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = background;
    canvas.drawCircle(center, radius, paint);
    final total = values.fold<int>(0, (sum, value) => sum + value);
    if (total == 0) return;
    var angle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;
      final sweep = values[i] / total * math.pi * 2;
      paint.color = colors[i % colors.length];
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        angle,
        sweep,
        false,
        paint,
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DashboardDonutPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.colors != colors ||
      oldDelegate.background != background;
}
