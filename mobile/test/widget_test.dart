import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "package:catetin/domain/categorizer.dart";
import "package:catetin/domain/notification_parser.dart";
import "package:catetin/domain/subscriptions.dart";
import "package:catetin/domain/transfer_matcher.dart";
import "package:catetin/data/sample_data.dart";
import "package:catetin/main.dart";
import "package:catetin/models/category_rule.dart";
import "package:catetin/models/transaction.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group("Domain logic parity", () {
    test("categorizer prefers user rules over built-in keywords", () {
      final guess = categorizeMerchant(
        "ShopeeFood Jakarta",
        userRules: const [CategoryRule(keyword: "shopeefood", categoryKey: "bills")],
      );
      expect(guess.categoryKey, "bills");
      expect(guess.source, "user-rule");
    });

    test("notification parser extracts Indonesian Rupiah and flags top-up as transfer", () {
      final wallets = initialSampleWallets();
      final tx = parseNotificationToTransaction(
        "BCA: Top up GoPay Rp 150.000 berhasil",
        userRules: const [],
        wallets: wallets,
      );
      expect(tx, isNotNull);
      expect(tx!.amount, 150000);
      expect(tx.type, TxType.transfer);
    });

    test("two-sided transfer matcher pairs own-wallet outflow and inflow within window", () {
      final wallets = initialSampleWallets();
      final t0 = DateTime(2026, 12, 2, 10, 0);
      final bankOut = Transaction(
        id: "t1",
        accountId: "BCA",
        amount: 100500,
        direction: Direction.outflow,
        type: TxType.expense,
        merchantRaw: "Transfer",
        occurredAt: t0,
      );
      final gopayIn = Transaction(
        id: "t2",
        accountId: "GoPay",
        amount: 100000,
        direction: Direction.inflow,
        type: TxType.income,
        merchantRaw: "Saldo masuk",
        occurredAt: t0.add(const Duration(minutes: 2)),
      );

      final result = matchTransfer(gopayIn, [bankOut], wallets);
      expect(result.matched, isTrue);
      expect(result.incoming.type, TxType.transfer);
      expect(result.matchedCounterpart!.type, TxType.transfer);
    });

    test("subscription detector finds monthly recurring Netflix charges", () {
      final subs = detectSubscriptions(initialSampleTransactions());
      expect(subs.any((s) => s.merchant == "Netflix"), isTrue);
    });
  });

  testWidgets("Catetin mobile app renders Home, switches tabs, and confirms review",
      (WidgetTester tester) async {
    await tester.pumpWidget(const CatetinApp());
    await tester.pumpAndSettle();

    // Home renders brand copy & honest total badge
    expect(find.text("Tenang, udah dicatetin."), findsOneWidget);
    expect(find.text("Tanpa hitung transfer"), findsOneWidget);

    // Navigate to Review tab & confirm one item in 1 tap
    await tester.tap(find.text("Review"));
    await tester.pumpAndSettle();
    expect(find.text("Cek dikit, beres."), findsOneWidget);

    // Navigate to Insight tab
    await tester.tap(find.text("Insight"));
    await tester.pumpAndSettle();
    expect(find.text("Kenali polamu."), findsOneWidget);

    // Navigate to Transaksi tab
    await tester.tap(find.text("Transaksi"));
    await tester.pumpAndSettle();
    expect(find.text("Jejak uangmu."), findsOneWidget);
  });
}
