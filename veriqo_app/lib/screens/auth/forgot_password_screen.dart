import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/auth_models.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/theme/app_colors.dart';

/// Honest development-mode password reset screen.
/// Clearly informs the user that email delivery is not configured
/// rather than falsely claiming a reset email was sent.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailCtrl;
  final TextEditingController _newPasswordCtrl = TextEditingController();

  bool _accountVerified = false;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _statusMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _statusMessage = null;
    });

    final appState = VeriqoScope.of(context);
    try {
      final result = await appState.authService.forgotPasswordDev(
        email: _emailCtrl.text.trim(),
        newPassword: _accountVerified ? _newPasswordCtrl.text : null,
      );
      if (!mounted) return;
      if (result['password_updated'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password updated via development reset flow.'),
            backgroundColor: AppColors.tealDark,
          ),
        );
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _accountVerified = result['account_found'] == true;
        _statusMessage = result['message'] as String?;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Reset failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(title: const Text('Reset Password (Dev Flow)')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.softLavender,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.lavenderBorder),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: AppColors.deepNavy,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Development Mode Notice: Email delivery (SMTP) is not configured in this local academic setup, so no reset email is sent. You can verify your registered email and set a new password directly when connected to the development Flask server.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.deepNavy,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_errorMessage != null) ...[
                              Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.negative,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (_statusMessage != null) ...[
                              Text(
                                _statusMessage!,
                                style: const TextStyle(
                                  color: AppColors.tealDark,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            TextFormField(
                              controller: _emailCtrl,
                              enabled: !_accountVerified,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Registered Email Address',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (val) {
                                final v = val?.trim() ?? '';
                                if (v.isEmpty || !v.contains('@')) {
                                  return 'Enter a valid registered email.';
                                }
                                return null;
                              },
                            ),
                            if (_accountVerified) ...[
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _newPasswordCtrl,
                                obscureText: _obscurePassword,
                                decoration: InputDecoration(
                                  labelText: 'New Password',
                                  helperText: 'Min 8 chars, include letter and number',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () {
                                      setState(
                                        () => _obscurePassword = !_obscurePassword,
                                      );
                                    },
                                  ),
                                ),
                                validator: (val) {
                                  final v = val ?? '';
                                  if (v.length < 8 ||
                                      !RegExp(r'[A-Za-z]').hasMatch(v) ||
                                      !RegExp(r'\d').hasMatch(v)) {
                                    return 'Min 8 chars with at least 1 letter & 1 number.';
                                  }
                                  return null;
                                },
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.pureWhite,
                                      ),
                                    )
                                  : Text(
                                      _accountVerified
                                          ? 'Update Password'
                                          : 'Verify Account',
                                    ),
                            ),
                          ],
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
}
