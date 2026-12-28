import 'package:splitpay/data/supabase_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_KEY');

const password = 'correct-horse-battery';

final _run = DateTime.now().microsecondsSinceEpoch;

String emailOf(String name) => '$name-$_run@example.com';

/// A separate device: its own client, session and realtime connection.
SupabaseRepository openRepository() => SupabaseRepository(
  SupabaseClient(_url, _key, authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage())),
);

Future<SupabaseRepository> register(String name) async {
  final repository = openRepository();
  final signedIn = await repository.signUp(name, emailOf(name), password);
  if (!signedIn) throw StateError('Local Supabase should not require e-mail confirmation');
  return repository;
}

class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);

  @override
  Future<void> setItem({required String key, required String value}) async => _items[key] = value;
}
