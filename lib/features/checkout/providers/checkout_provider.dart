import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/order_model.dart';
import '../../../data/local/database_provider.dart';
import '../../../data/repositories/order_repository.dart';
import '../../pos/providers/cart_provider.dart';

enum CheckoutStatus { idle, processing, success, error }

class CheckoutState {
  final CheckoutStatus status;
  final Order? createdOrder;
  final String? errorMessage;

  const CheckoutState({
    this.status = CheckoutStatus.idle,
    this.createdOrder,
    this.errorMessage,
  });

  CheckoutState copyWith({
    CheckoutStatus? status,
    Order? createdOrder,
    String? errorMessage,
  }) {
    return CheckoutState(
      status: status ?? this.status,
      createdOrder: createdOrder ?? this.createdOrder,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class CheckoutNotifier extends StateNotifier<CheckoutState> {
  final OrderRepository _orderRepository;
  final CartNotifier _cartNotifier;

  CheckoutNotifier(this._orderRepository, this._cartNotifier)
      : super(const CheckoutState());

  Future<void> processOrder({
    required String paymentMethod,
    required String cashierName,
    double? amountReceived,
  }) async {
    state = state.copyWith(status: CheckoutStatus.processing);

    try {
      final cartItems = _cartNotifier.state;
      if (cartItems.isEmpty) {
        state = state.copyWith(
          status: CheckoutStatus.error,
          errorMessage: 'Cart is empty',
        );
        return;
      }

      final order = await _orderRepository.createOrder(
        cartItems: cartItems,
        paymentMethod: paymentMethod,
        cashierName: cashierName,
        amountReceived: amountReceived,
      );

      _cartNotifier.clear();

      state = CheckoutState(
        status: CheckoutStatus.success,
        createdOrder: order,
      );
    } catch (e) {
      state = state.copyWith(
        status: CheckoutStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  void reset() {
    state = const CheckoutState();
  }
}

final checkoutProvider =
    StateNotifierProvider<CheckoutNotifier, CheckoutState>((ref) {
  return CheckoutNotifier(
    ref.read(orderRepositoryProvider),
    ref.read(cartProvider.notifier),
  );
});
