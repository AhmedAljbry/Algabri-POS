import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../../../data/local/database_provider.dart';
import '../providers/auth_provider.dart';

final _cashierNames = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.watch(authRepositoryProvider).getActiveCashiers(),
);

class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key});

  @override
  ConsumerState<PinScreen> createState() => _PinState();
}

class _PinState extends ConsumerState<PinScreen> {
  final _pin = TextEditingController();
  String? _name;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_name == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final accepted = await ref
          .read(authProvider.notifier)
          .verifyPin(_name!, _pin.text);
      if (!mounted) return;
      if (accepted) {
        context.go('/pos');
      } else {
        setState(() => _failed = true);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) {
        _pin.clear();
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final names = ref.watch(_cashierNames);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Cashier sign-in', 'دخول موظف الصندوق')),
        leading: BackButton(onPressed: () => context.go('/login')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              names.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => Text(
                  tr(
                    'Cashier accounts unavailable.',
                    'حسابات الصندوق غير متاحة.',
                  ),
                ),
                data: (values) {
                  if (values.isEmpty) {
                    return Text(
                      tr(
                        'Ask the owner to set up your account.',
                        'اطلب من المالك إعداد حسابك.',
                      ),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _name,
                    decoration: InputDecoration(
                      labelText: tr('Cashier', 'موظف الصندوق'),
                    ),
                    items: [
                      for (final name in values)
                        DropdownMenuItem(value: name, child: Text(name)),
                    ],
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _name = value),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pin,
                enabled: !_busy,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                onSubmitted: (_) => _signIn(),
                decoration: InputDecoration(
                  labelText: tr('Six-digit PIN', 'الرقم السري من ست خانات'),
                ),
              ),
              if (_failed)
                Text(
                  tr(
                    'Incorrect PIN or temporarily locked.',
                    'الرقم السري غير صحيح أو الحساب مقفل مؤقتًا.',
                  ),
                ),
              FilledButton(
                onPressed: _busy || _name == null ? null : _signIn,
                child: Text(tr('Sign in', 'تسجيل الدخول')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
