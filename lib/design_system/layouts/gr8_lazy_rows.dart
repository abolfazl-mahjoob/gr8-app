import 'package:flutter/material.dart';

/// One scroll owner with variable-height rows. Do not nest a shrink-wrapped
/// list inside an eager scroll view. Offscreen cards are built by the sliver.
class Gr8LazyRows extends StatelessWidget {
  const Gr8LazyRows({
    required this.itemCount,
    required this.itemBuilder,
    required this.twoColumnsAt,
    this.expandedOnly = false,
    this.spacing = 10,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double twoColumnsAt;
  final bool expandedOnly;
  final double spacing;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final columns =
          constraints.crossAxisExtent >= twoColumnsAt &&
              (!expandedOnly || MediaQuery.sizeOf(context).width >= 1024) &&
              MediaQuery.textScalerOf(context).scale(16) <= 24
          ? 2
          : 1;
      final rows = (itemCount + columns - 1) ~/ columns;
      return SliverList.builder(
        key: ValueKey(columns),
        itemCount: rows,
        itemBuilder: (context, row) => Padding(
          padding: EdgeInsets.only(bottom: row + 1 == rows ? 0 : spacing),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) SizedBox(width: spacing),
                Expanded(
                  child: row * columns + column < itemCount
                      ? itemBuilder(context, row * columns + column)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
