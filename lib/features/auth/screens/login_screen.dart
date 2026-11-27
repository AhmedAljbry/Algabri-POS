import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../../../data/local/database_provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _password = TextEditingController();
  final _recovery = TextEditingController();
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _address = TextEditingController();
  final _vat = TextEditingController();
  String _currency = 'SAR';
  String _type = 'retail';
  bool _registered = false;
  bool _recovering = false;
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    for (final field in [
      _password,
      _recovery,
      _business,
      _owner,
      _address,
      _vat,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(bool configured) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      if (!configured) {
        if (_registered && _vat.text.trim().isEmpty) {
          throw FormatException(
            context.tr('Enter your VAT number.', 'أدخل رقمك الضريبي.'),
          );
        }
        final code = await repo.createOwner(
          businessName: _business.text,
          businessType: _type,
          businessAddress: _address.text,
          ownerName: _owner.text,
          currency: _currency,
          vatNumber: _registered ? _vat.text.trim() : '',
          password: _password.text,
        );
        if (!mounted) return;
        await _showRecoveryCode(code);
        if (!mounted) return;
        _password.clear();
        ref.invalidate(ownerConfiguredProvider);
      } else if (_recovering) {
        final code = await repo.recoverOwner(_recovery.text, _password.text);
        if (!mounted) return;
        if (code == null) {
          setState(
            () => _error = context.tr(
              'Incorrect recovery code or temporarily locked.',
              'رمز الاسترداد غير صحيح أو الحساب مقفل مؤقتًا.',
            ),
          );
          return;
        }
        await _showRecoveryCode(code);
        if (!mounted) return;
        setState(() => _recovering = false);
        _password.clear();
        _recovery.clear();
      } else {
        final accepted = await ref
            .read(authProvider.notifier)
            .signInOwner(_password.text);
        if (!mounted) return;
        if (accepted) {
          _password.clear();
          context.go('/dashboard');
        } else {
          setState(
            () => _error = context.tr(
              'Incorrect password or temporarily locked.',
              'كلمة المرور غير صحيحة أو الحساب مقفل مؤقتًا.',
            ),
          );
        }
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = context.tr(
            'Could not complete the request. Try again.',
            'تعذّر تنفيذ الطلب. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _showRecoveryCode(String code) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(
          context.tr('Save your recovery code', 'احفظ رمز الاسترداد'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                'Write it down and keep it outside this device. It resets the owner password once.',
                'دوّن الرمز واحتفظ به خارج هذا الجهاز. يتيح إعادة تعيين كلمة مرور المالك مرة واحدة.',
              ),
            ),
            const SizedBox(height: 16),
            SelectableText(code, textDirection: TextDirection.ltr),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('I saved it', 'حفظت الرمز')),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final configured = ref.watch(ownerConfiguredProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/branding/logo.png',
                    width: 68,
                    height: 68,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.tr('Algabri POS', 'الجبري لنقاط البيع'),
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    context.tr(
                      'Smart Sales. Simple Business.',
                      'مبيعات أذكى، وإدارة أسهل.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const AppearanceControls(),
                  const SizedBox(height: 18),
                  configured.when(
                    data: _form,
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => OutlinedButton(
                      onPressed: () => ref.invalidate(ownerConfiguredProvider),
                      child: Text(
                        context.tr(
                          'Retry opening the workspace',
                          'أعد محاولة فتح مساحة العمل',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(bool configured) {
    final tr = context.tr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          !configured
              ? tr('Set up your business', 'إعداد النشاط التجاري')
              : _recovering
              ? tr('Recover owner access', 'استرداد حساب المالك')
              : tr('Owner sign-in', 'دخول المالك'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        if (!configured) ...[
          _field(_business, tr('Business name', 'اسم النشاط')),
          _field(_owner, tr('Owner name', 'اسم المالك')),
          _field(_address, tr('Business address', 'عنوان النشاط')),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: InputDecoration(
              labelText: tr('Business type', 'نوع النشاط'),
            ),
            items: [
              DropdownMenuItem(
                value: 'retail',
                child: Text(tr('Retail', 'تجزئة')),
              ),
              DropdownMenuItem(
                value: 'grocery',
                child: Text(tr('Grocery', 'بقالة')),
              ),
              DropdownMenuItem(
                value: 'food',
                child: Text(tr('Café or restaurant', 'مقهى أو مطعم')),
              ),
              DropdownMenuItem(
                value: 'other',
                child: Text(tr('Other', 'أخرى')),
              ),
            ],
            onChanged: _working
                ? null
                : (value) => setState(() => _type = value!),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _currency,
            decoration: InputDecoration(labelText: tr('Currency', 'العملة')),
            items: [
              for (final value in ['SAR', 'AED', 'USD', 'EUR'])
                DropdownMenuItem(value: value, child: Text(value)),
            ],
            onChanged: _working
                ? null
                : (value) => setState(() => _currency = value!),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              tr(
                'Registered for Saudi VAT',
                'مسجل في ضريبة القيمة المضافة السعودية',
              ),
            ),
            value: _registered,
            onChanged: _working
                ? null
                : (value) => setState(() => _registered = value),
          ),
          if (_registered)
            _field(_vat, tr('VAT number', 'الرقم الضريبي'), numeric: true),
        ],
        if (_recovering)
          _field(_recovery, tr('Recovery code', 'رمز الاسترداد')),
        _field(
          _password,
          configured && !_recovering
              ? tr('Password', 'كلمة المرور')
              : tr(
                  'Password · at least 12 characters',
                  'كلمة المرور · ١٢ حرفًا على الأقل',
                ),
          secure: true,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        FilledButton(
          onPressed: _working ? null : () => _submit(configured),
          child: Text(
            _working
                ? tr('Please wait', 'يرجى الانتظار')
                : !configured
                ? tr('Create owner account', 'إنشاء حساب المالك')
                : _recovering
                ? tr('Reset password', 'إعادة تعيين كلمة المرور')
                : tr('Sign in', 'تسجيل الدخول'),
          ),
        ),
        if (configured)
          TextButton(
            onPressed: _working
                ? null
                : () => setState(() {
                    _recovering = !_recovering;
                    _password.clear();
                    _error = null;
                  }),
            child: Text(
              _recovering
                  ? tr('Back to sign-in', 'العودة إلى تسجيل الدخول')
                  : tr('Use recovery code', 'استخدام رمز الاسترداد'),
            ),
          ),
        if (configured && !_recovering)
          OutlinedButton(
            onPressed: _working ? null : () => context.go('/pin'),
            child: Text(tr('Cashier sign-in', 'دخول موظف الصندوق')),
          ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool secure = false,
    bool numeric = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      enabled: !_working,
      obscureText: secure,
      autocorrect: !secure,
      enableSuggestions: !secure,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label),
    ),
  );
}
