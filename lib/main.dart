import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'app.dart';
import 'data/repository.dart';
import 'data/supabase_repository.dart';
import 'state.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) return runApp(const _MissingConfig());
  await initializeDateFormatting('tr_TR');
  runApp(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(await _openRepository())],
      child: const SplitPayApp(),
    ),
  );
}

Future<Repository> _openRepository() async {
  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  return SupabaseRepository(Supabase.instance.client);
}

/// Only a developer sees this: the build was made without the server's address.
class _MissingConfig extends StatelessWidget {
  const _MissingConfig();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: const Scaffold(
      body: Guidance(
        title: 'Sunucu ayarı eksik',
        body:
            'config.example.json dosyasını config.json olarak kopyala, doldur ve uygulamayı '
            '--dart-define-from-file=config.json ile derle.',
      ),
    ),
  );
}
