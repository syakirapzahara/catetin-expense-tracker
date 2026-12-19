import "package:flutter/material.dart";

import "../models/category.dart";
import "../models/transaction.dart";
import "../theme/catetin_theme.dart";
import "../utils/money.dart";

/// Calm, breathable transaction list row faithful to the Figma prototype.
class TransactionRow extends StatelessWidget {
  final Transaction tx;
  final VoidCallback onTap;

  const TransactionRow({
    super.key,
    required this.tx,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDark;

    final effectiveKey = tx.type == TxType.transfer
        ? "transfer"
        : tx.type == TxType.income
            ? "income"
            : (tx.needsReview ? "uncategorized" : tx.categoryKey);
    final meta = categoryMeta(effectiveKey);

    final subtitleLabel = tx.type == TxType.transfer
        ? "Transfer"
        : tx.type == TxType.income
            ? "Pemasukan"
            : meta.label;

    final String prefix;
    final Color amountColor;
    final FontStyle amountStyle;

    switch (tx.type) {
      case TxType.income:
        prefix = "+ ";
        amountColor = c.income;
        amountStyle = FontStyle.normal;
        break;
      case TxType.transfer:
        prefix = "";
        amountColor = c.muted;
        amountStyle = FontStyle.italic;
        break;
      case TxType.expense:
        prefix = "− ";
        amountColor = c.ink;
        amountStyle = FontStyle.normal;
        break;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        child: Row(
          children: [
            // Soft pastel rounded icon box
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: meta.bgFor(isDark),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                meta.icon,
                size: 20,
                color: isDark ? meta.color : const Color(0xFF56674A),
              ),
            ),
            const SizedBox(width: 13),

            // Merchant + subtle review dot + category/account
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          tx.merchantRaw.isEmpty
                              ? "(tanpa nama)"
                              : tx.merchantRaw,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ),
                      if (tx.needsReview) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFBF8B32),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    "$subtitleLabel  ·  ${tx.accountId}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: c.muted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10),

            // Amount + timestamp
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "$prefix${rupiah(tx.amount)}",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontStyle: amountStyle,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formatTime(tx.occurredAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: c.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
