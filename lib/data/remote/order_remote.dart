import 'package:supabase_flutter/supabase_flutter.dart';

class OrderRemote {
  final SupabaseClient _client;

  OrderRemote(this._client);

  Future<void> insertOrderWithItems(
    Map<String, dynamic> orderPayload,
    List<Map<String, dynamic>> itemsPayload,
  ) async {
    await _client.rpc('insert_order_with_items', params: {
      'order_data': orderPayload,
      'items_data': itemsPayload,
    });
  }
}
