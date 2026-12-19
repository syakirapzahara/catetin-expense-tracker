/// A user wallet / bank account.
///
/// Mirrors `Account` in `packages/core/src/types.ts` and `Account` in Prisma.
/// When [isOwnWallet] is true, money moving between two own wallets is matched
/// as a transfer so top-ups are never double-counted as spending.
enum WalletKind { bank, ewallet, cash }

class WalletAccount {
  final String id;
  final String name;
  final WalletKind kind;
  final String? lastDigits;
  final bool isOwnWallet;

  const WalletAccount({
    required this.id,
    required this.name,
    required this.kind,
    this.lastDigits,
    this.isOwnWallet = true,
  });

  String get kindLabel {
    switch (kind) {
      case WalletKind.bank:
        return "Bank";
      case WalletKind.ewallet:
        return "E-wallet";
      case WalletKind.cash:
        return "Tunai";
    }
  }

  WalletAccount copyWith({
    String? name,
    WalletKind? kind,
    String? lastDigits,
    bool? isOwnWallet,
  }) {
    return WalletAccount(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      lastDigits: lastDigits ?? this.lastDigits,
      isOwnWallet: isOwnWallet ?? this.isOwnWallet,
    );
  }
}
