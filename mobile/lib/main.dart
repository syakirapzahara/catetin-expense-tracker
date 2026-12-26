import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "data/sample_data.dart";
import "data/transaction_repository.dart";
import "screens/app_shell.dart";
import "state/catetin_state.dart";
import "theme/catetin_theme.dart";
import "widgets/mobile_demo_frame.dart";

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CatetinApp());
}

class CatetinApp extends StatelessWidget {
  final TransactionRepository? repository;

  const CatetinApp({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CatetinState>(
      create: (_) {
        final repo = repository ??
            InMemoryTransactionRepository(initialSampleTransactions());
        return CatetinState(repository: repo)..init();
      },
      child: Consumer<CatetinState>(
        builder: (context, state, _) {
          return MaterialApp(
            title: "Catetin",
            debugShowCheckedModeBanner: false,
            theme: CatetinTheme.light(),
            darkTheme: CatetinTheme.dark(),
            themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) =>
                MobileDemoFrame(child: child ?? const SizedBox.shrink()),
            home: const CatetinShell(),
          );
        },
      ),
    );
  }
}
