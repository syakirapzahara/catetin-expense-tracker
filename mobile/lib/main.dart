import "package:flutter/material.dart";
import "models/transaction.dart";
import "screens/home_screen.dart";
import "data/transaction_repository.dart";

void main() => runApp(const CatetinApp());

class CatetinApp extends StatelessWidget {
  const CatetinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Catetin",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF42A5F5),
        useMaterial3: true,
      ),
      home: HomeScreen(repo: InMemoryTransactionRepository(_sampleData)),
    );
  }
}

// Sample data so the UI renders without a database yet. Replaced by the local
// SQLite ledger once that layer lands.
final List<Transaction> _sampleData = [
  Transaction(
    id: "1",
    accountId: "gopay",
    amount: 45000,
    direction: Direction.outflow,
    type: TxType.expense,
    merchantRaw: "GoFood",
    categoryKey: "food",
    occurredAt: DateTime.now().subtract(const Duration(hours: 2)),
    confidence: 0.8,
  ),
  Transaction(
    id: "2",
    accountId: "bca",
    amount: 250000,
    direction: Direction.outflow,
    type: TxType.expense,
    merchantRaw: "SHOPEE",
    categoryKey: "shopping",
    occurredAt: DateTime.now().subtract(const Duration(days: 1)),
    confidence: 0.8,
  ),
  Transaction(
    id: "3",
    accountId: "gopay",
    amount: 18000,
    direction: Direction.outflow,
    type: TxType.expense,
    merchantRaw: "Grab",
    categoryKey: "transport",
    occurredAt: DateTime.now().subtract(const Duration(days: 1)),
    confidence: 0.8,
  ),
  Transaction(
    id: "4",
    accountId: "bca",
    amount: 87000,
    direction: Direction.outflow,
    type: TxType.expense,
    merchantRaw: "Trf ke BUDI",
    categoryKey: null, // unknown -> needs review (grey slice)
    occurredAt: DateTime.now().subtract(const Duration(days: 2)),
    confidence: 0.2,
    needsReview: true,
  ),
];
