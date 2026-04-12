import 'package:supabase_flutter/supabase_flutter.dart';

class CashierRemote {
  final SupabaseClient _client;

  CashierRemote(this._client);

  Future<void> upsertCashier(Map<String, dynamic> payload) async {
    final normalized = Map<String, dynamic>.from(payload)
      ..removeWhere((_, value) => value == null);
    await _client.from('cashier_profiles').upsert(normalized);
  }

  Future<List<Map<String, dynamic>>> fetchAll({int? since}) async {
    var query = _client.from('cashier_profiles').select();
    if (since != null) {
      query = query.gt('updated_at', since);
    }
    return await query;
  }
}
