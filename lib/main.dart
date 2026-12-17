import 'package:flutter/material.dart';

import 'app.dart';
import 'data/ledger_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LedgerStore();
  await store.load();
  runApp(SapatiKhataApp(store: store));
}
