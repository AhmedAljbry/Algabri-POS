import 'package:supabase_flutter/supabase_flutter.dart';

class OrderRemote {
  final SupabaseClient _client;

  OrderRemote(this._client);

  Future<void> insertOrderWithItems(
    Map<String, dynamic> orderPayload,
    List<Map<String, dynamic>> itemsPayload,
  ) async {
    await _client.rpc('insert_order_with_items', params: {
      'order_data': _normalizeOrderPayload(orderPayload),
      'items_data': itemsPayload.map(_normalizeItemPayload).toList(),
    });
  }

  Map<String, dynamic> _normalizeOrderPayload(
    Map<String, dynamic> payload,
  ) {
    return Map<String, dynamic>.from(payload);
  }

  Map<String, dynamic> _normalizeItemPayload(
    Map<String, dynamic> payload,
  ) {
    return Map<String, dynamic>.from(payload);
  }
}
