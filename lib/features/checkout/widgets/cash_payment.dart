import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';

class CashPayment extends StatefulWidget {
  final double totalAmount;
  final void Function(double amountReceived) onConfirm;

  const CashPayment({
    super.key,
    required this.totalAmount,
    required this.onConfirm,
  });

  @override
  State<CashPayment> createState() => _CashPaymentState();
}

class _CashPaymentState extends State<CashPayment> {
  String _amountStr = '';

  double get _amount => double.tryParse(_amountStr) ?? 0.0;
  bool get _isSufficient => _amount >= widget.totalAmount;
  double get _change => _amount - widget.totalAmount;

  void _onDigit(String digit) {
    if (_amountStr.contains('.') &&
        _amountStr.split('.').last.length >= 2) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _amountStr += digit);
  }

  void _onDecimal() {
    if (_amountStr.contains('.')) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_amountStr.isEmpty) {
        _amountStr = '0.';
      } else {
        _amountStr += '.';
      }
    });
  }

  void _onBackspace() {
    if (_amountStr.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _amountStr = _amountStr.substring(0, _amountStr.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NexusTheme.surfaceWhite.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Amount received label
          Text(
            'Amount Received',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: NexusTheme.textSecondary.withValues(alpha: 0.6),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),

          // Amount display
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Text(
              _amountStr.isEmpty ? '0.00' : _amountStr,
              key: ValueKey(_amountStr),
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: _amountStr.isEmpty
                    ? NexusTheme.textSecondary.withValues(alpha: 0.3)
                    : NexusTheme.textPrimary,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Change or insufficient
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _amountStr.isNotEmpty
                ? _isSufficient
                    ? Container(
                        key: const ValueKey('change'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color:
                              NexusTheme.accentGreen.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Change: ${_change.toStringAsFixed(2)} SAR',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: NexusTheme.accentGreen,
                          ),
                        ),
                      )
                    : Container(
                        key: const ValueKey('insufficient'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: NexusTheme.errorRed.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Insufficient amount',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: NexusTheme.errorRed,
                          ),
                        ),
                      )
                : const SizedBox(key: ValueKey('empty'), height: 32),
          ),
          const SizedBox(height: 16),

          // Numpad
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildRow(['1', '2', '3']),
                const SizedBox(height: 8),
                _buildRow(['4', '5', '6']),
                const SizedBox(height: 8),
                _buildRow(['7', '8', '9']),
                const SizedBox(height: 8),
                _buildRow(['.', '0', 'back']),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Confirm button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isSufficient ? 1.0 : 0.4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      NexusTheme.accentGreen,
                      NexusTheme.accentGreen.withValues(alpha: 0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _isSufficient
                      ? [
                          BoxShadow(
                            color: NexusTheme.accentGreen
                                .withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                ),
                child: ElevatedButton(
                  onPressed: _isSufficient
                      ? () => widget.onConfirm(_amount)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    disabledForegroundColor: Colors.white70,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Confirm Payment',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: keys.map((key) {
        if (key == 'back') {
          return _buildKey(
            child: Icon(
              Icons.backspace_outlined,
              size: 20,
              color: NexusTheme.textSecondary.withValues(alpha: 0.6),
            ),
            onTap: _onBackspace,
          );
        }
        if (key == '.') {
          return _buildKey(
            child: const Text(
              '.',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: NexusTheme.textPrimary,
              ),
            ),
            onTap: _onDecimal,
          );
        }
        return _buildKey(
          child: Text(
            key,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: NexusTheme.textPrimary,
            ),
          ),
          onTap: () => _onDigit(key),
        );
      }).toList(),
    );
  }

  Widget _buildKey({required Widget child, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: NexusTheme.backgroundOffWhite.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 60,
            height: 52,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
