import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../state/catetin_state.dart";
import "../theme/catetin_theme.dart";
import "add_transaction_screen.dart";
import "home_screen.dart";
import "insights_screen.dart";
import "review_screen.dart";
import "transactions_screen.dart";

/// Main mobile shell with the 4-tab Sage & Cream bottom navigation bar
/// (Beranda · Transaksi · Review · Insight) and a calm floating "+" button.
class CatetinShell extends StatelessWidget {
  const CatetinShell({super.key});

  static const _screens = <Widget>[
    HomeScreen(),
    TransactionsScreen(),
    ReviewScreen(),
    InsightsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatetinState>();
    final c = context.colors;
    final showFab = state.currentTab == 0 || state.currentTab == 1;
    final pendingCount = state.pendingReview.length;

    return Scaffold(
      body: IndexedStack(
        index: state.currentTab,
        children: _screens,
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddTransactionScreen(),
                ),
              ),
              tooltip: "Catat transaksi manual",
              backgroundColor: c.sage,
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.add_rounded, size: 26),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.navBg,
          border: Border(top: BorderSide(color: c.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                _NavTab(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: "Beranda",
                  selected: state.currentTab == 0,
                  onTap: () => state.setTab(0),
                ),
                _NavTab(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  label: "Transaksi",
                  selected: state.currentTab == 1,
                  onTap: () => state.setTab(1),
                ),
                _NavTab(
                  icon: Icons.fact_check_outlined,
                  activeIcon: Icons.fact_check_rounded,
                  label: "Review",
                  badgeCount: pendingCount,
                  selected: state.currentTab == 2,
                  onTap: () => state.setTab(2),
                ),
                _NavTab(
                  icon: Icons.insights_outlined,
                  activeIcon: Icons.insights_rounded,
                  label: "Insight",
                  selected: state.currentTab == 3,
                  onTap: () => state.setTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 56,
                    height: 32,
                    decoration: BoxDecoration(
                      color: selected ? c.navPill : Colors.transparent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Icon(
                      selected ? activeIcon : icon,
                      size: 21,
                      color: selected ? c.navIndicatorText : c.muted,
                    ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: 6,
                      top: -3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: c.badgeBg,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          badgeCount > 9 ? "9+" : "$badgeCount",
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: c.badgeText,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? c.navIndicatorText : c.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
