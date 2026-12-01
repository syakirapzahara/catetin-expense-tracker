import "package:flutter/material.dart";
import "package:fl_chart/fl_chart.dart";
import "../models/category.dart";
import "../utils/money.dart";

// Donut chart "where my money went". Each slice is a category's share of
// spending. The grey "uncategorized" slice is the still-needs-review part —
// it stays visible and tappable instead of hiding the unknown.

class DonutSlice {
  final String categoryKey;
  final int total;
  final double fraction; // 0..1
  const DonutSlice(this.categoryKey, this.total, this.fraction);
}

class SpendingDonut extends StatelessWidget {
  final List<DonutSlice> slices;
  final int totalSpending;
  final void Function(String categoryKey)? onTapSlice;

  const SpendingDonut({
    super.key,
    required this.slices,
    required this.totalSpending,
    this.onTapSlice,
  });

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(child: Text("Belum ada pengeluaran")),
      );
    }
    return SizedBox(
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 70,
              sections: slices.map((s) {
                final meta = categoryMeta(s.categoryKey);
                return PieChartSectionData(
                  value: s.fraction * 100,
                  color: meta.color,
                  title: "${(s.fraction * 100).round()}%",
                  radius: 50,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
          ),
          // Center label: total spending this month.
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Bulan ini", style: TextStyle(fontSize: 12)),
              Text(
                rupiah(totalSpending),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
