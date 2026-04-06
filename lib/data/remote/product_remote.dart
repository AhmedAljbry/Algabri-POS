import 'package:supabase_flutter/supabase_flutter.dart';

class ProductRemote {
  final SupabaseClient _client;

  ProductRemote(this._client);

  Future<void> upsertProduct(Map<String, dynamic> payload) async {
    await _client.from('products').upsert(payload);
  }

  Future<void> softDeleteProduct(String id) async {
    await _client
        .from('products')
        .update({'is_deleted': true})
        .eq('id', id);
  }

  Future<void> decrementStock(String productId, int amount) async {
    await _client.rpc('decrement_stock', params: {
      'p_product_id': productId,
      'p_amount': amount,
    });
  }

  Future<List<Map<String, dynamic>>> fetchAll({int? since}) async {
    var query = _client.from('products').select();
    if (since != null) {
      query = query.gt('updated_at', since);
    }
    return await query;
  }
}
