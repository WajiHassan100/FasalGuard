import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Immutable data point rendered by [PriceLineChart].
@immutable
class PriceChartPoint {
  const PriceChartPoint({required this.date, required this.value});

  final DateTime date;
  final double value;
}

/// Custom-painted smooth mandi price history chart with touch scrub and
/// gradient fill. Always lays out dates chronologically left-to-right even in RTL.
class PriceLineChart extends StatefulWidget {
  const PriceLineChart({
    super.key,
    required this.points,
    required this.formatValue,
    required this.formatAxisDate,
    required this.formatScrubDate,
    this.minLabelPrefix = 'Min',
    this.maxLabelPrefix = 'Max',
    this.isDownTrend = false,
    this.height = 176,
    this.emptyText,
    this.compact = false,
  });

  final List<PriceChartPoint> points;
  final String Function(double value) formatValue;
  final String Function(DateTime date) formatAxisDate;
  final String Function(DateTime date) formatScrubDate;
  final String minLabelPrefix;
  final String maxLabelPrefix;
  final bool isDownTrend;
  final double height;
  final String? emptyText;
  final bool compact;

  @override
  State<PriceLineChart> createState() => _PriceLineChartState();
}

class _PriceLineChartState extends State<PriceLineChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant PriceLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      if (_selectedIndex != null &&
          (_selectedIndex! < 0 || _selectedIndex! >= widget.points.length)) {
        _selectedIndex = null;
      }
    }
  }

  void _updateSelection(Offset localPosition, double width) {
    if (widget.points.isEmpty || width <= 0) return;
    if (widget.points.length == 1) {
      setState(() => _selectedIndex = 0);
      return;
    }

    const horizontalPad = 12.0;
    final usableWidth = math.max(1.0, width - horizontalPad * 2);
    final ratio =
        ((localPosition.dx - horizontalPad) / usableWidth).clamp(0.0, 1.0);
    final index = (ratio * (widget.points.length - 1)).round();
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            widget.emptyText ?? '-',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
      );
    }

    var minVal = widget.points.first.value;
    var maxVal = widget.points.first.value;
    for (final pt in widget.points) {
      if (pt.value < minVal) minVal = pt.value;
      if (pt.value > maxVal) maxVal = pt.value;
    }

    final selectedPoint =
        _selectedIndex != null && _selectedIndex! < widget.points.length
            ? widget.points[_selectedIndex!]
            : null;
    final lineColor = widget.isDownTrend
        ? AppColors.warningRed
        : AppColors.primary;

    final midIndex = widget.points.length ~/ 2;
    final showMidDate = widget.points.length >= 3;

    if (widget.compact) {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          key: const ValueKey('price_chart_canvas_box'),
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(
            painter: _PriceChartPainter(
              points: widget.points,
              minValue: minVal,
              maxValue: maxVal,
              lineColor: lineColor,
              highlightColor: AppColors.accent,
              gridColor: AppColors.border,
              selectedIndex: null,
              compact: true,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceSm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _RangeSummaryText(
              minText: '${widget.minLabelPrefix}: ${widget.formatValue(minVal)}',
              maxText: '${widget.maxLabelPrefix}: ${widget.formatValue(maxVal)}',
            ),
            if (selectedPoint != null)
              Container(
                key: const ValueKey('price_chart_tooltip'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceSm,
                  vertical: AppTokens.spaceXs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(AppTokens.pillRadius),
                  border: Border.all(color: AppColors.accent),
                ),
                child: Text(
                  '${widget.formatScrubDate(selectedPoint.date)} • ${widget.formatValue(selectedPoint.value)}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSm),
        // Chronological time runs strictly left-to-right even when UI is Urdu RTL.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) => _updateSelection(
                      details.localPosition,
                      constraints.maxWidth,
                    ),
                    onHorizontalDragStart: (details) => _updateSelection(
                      details.localPosition,
                      constraints.maxWidth,
                    ),
                    onHorizontalDragUpdate: (details) => _updateSelection(
                      details.localPosition,
                      constraints.maxWidth,
                    ),
                    child: SizedBox(
                      key: const ValueKey('price_chart_canvas_box'),
                      height: widget.height,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _PriceChartPainter(
                          points: widget.points,
                          minValue: minVal,
                          maxValue: maxVal,
                          lineColor: lineColor,
                          highlightColor: AppColors.accent,
                          gridColor: AppColors.border,
                          selectedIndex: _selectedIndex,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      widget.formatAxisDate(widget.points.first.date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (showMidDate) ...[
                    const SizedBox(width: AppTokens.spaceSm),
                    Flexible(
                      child: Text(
                        widget.formatAxisDate(widget.points[midIndex].date),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                  if (widget.points.length > 1) ...[
                    const SizedBox(width: AppTokens.spaceSm),
                    Flexible(
                      child: Text(
                        widget.formatAxisDate(widget.points.last.date),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RangeSummaryText extends StatelessWidget {
  const _RangeSummaryText({required this.minText, required this.maxText});

  final String minText;
  final String maxText;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
    );
    return Wrap(
      spacing: AppTokens.spaceMd,
      runSpacing: AppTokens.spaceXs,
      children: [
        Text(minText, style: style),
        Text(maxText, style: style),
      ],
    );
  }
}

class _PriceChartPainter extends CustomPainter {
  _PriceChartPainter({
    required this.points,
    required this.minValue,
    required this.maxValue,
    required this.lineColor,
    required this.highlightColor,
    required this.gridColor,
    required this.selectedIndex,
    this.compact = false,
  });

  final List<PriceChartPoint> points;
  final double minValue;
  final double maxValue;
  final Color lineColor;
  final Color highlightColor;
  final Color gridColor;
  final int? selectedIndex;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) return;

    final horizontalPad = compact ? 6.0 : 12.0;
    final verticalPad = compact ? 6.0 : 14.0;
    final plotWidth = math.max(1.0, size.width - horizontalPad * 2);
    final plotHeight = math.max(1.0, size.height - verticalPad * 2);
    final bottomY = verticalPad + plotHeight;

    if (!compact) {
      final gridPaint = Paint()
        ..color = gridColor.withValues(alpha: 0.75)
        ..strokeWidth = 1.0;

      for (var i = 0; i < 3; i++) {
        final y = verticalPad + (plotHeight * (i / 2));
        canvas.drawLine(
          Offset(horizontalPad, y),
          Offset(size.width - horizontalPad, y),
          gridPaint,
        );
      }
    }

    final span = maxValue - minValue;
    final isFlat = span.abs() < 1e-9;

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? horizontalPad + plotWidth / 2
          : horizontalPad + (i / (points.length - 1)) * plotWidth;
      final normalizedY = isFlat ? 0.5 : (points[i].value - minValue) / span;
      final y = verticalPad + plotHeight - (normalizedY * plotHeight);
      offsets.add(Offset(x, y));
    }

    if (offsets.length > 1) {
      final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 0; i < offsets.length - 1; i++) {
        final p0 = offsets[i];
        final p1 = offsets[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(offsets.last.dx, bottomY)
        ..lineTo(offsets.first.dx, bottomY)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.24),
            lineColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, verticalPad, size.width, plotHeight));
      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, strokePaint);
    }

    // Latest point subtle indicator.
    final last = offsets.last;
    canvas.drawCircle(
      last,
      5.0,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      last,
      3.5,
      Paint()..color = lineColor,
    );

    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < offsets.length) {
      final pt = offsets[selectedIndex!];
      final guidePaint = Paint()
        ..color = highlightColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(pt.dx, verticalPad),
        Offset(pt.dx, bottomY),
        guidePaint,
      );
      canvas.drawCircle(
        pt,
        9.0,
        Paint()..color = highlightColor.withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        pt,
        5.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        pt,
        4.0,
        Paint()..color = highlightColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PriceChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.minValue != minValue ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
