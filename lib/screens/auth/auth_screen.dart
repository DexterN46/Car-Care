import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/shared_widgets.dart';

enum AuthMode { login, register, reset }

// The three auth views share form components and controllers. The auth gate
// handles the transition to the signed-in application after Firebase login.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  AuthMode mode = AuthMode.login;
  String role = 'owner';
  bool hidden = true;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  void change(AuthMode value) {
    setState(() {
      mode = value;
      password.clear();
      confirmPassword.clear();
      form.currentState?.reset();
      hidden = true;
    });
    context.read<AuthProvider>().clearError();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();

    if (mode == AuthMode.reset) {
      final ok = await auth.reset(email.text);
      if (mounted && ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'If the account exists, check your email for a reset link.',
            ),
          ),
        );
        change(AuthMode.login);
      }
    } else if (mode == AuthMode.register) {
      await auth.register(name.text, email.text, password.text, role);
    } else {
      await auth.login(email.text, password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final register = mode == AuthMode.register;
    final reset = mode == AuthMode.reset;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: Brand()),
                  const SizedBox(height: 36),
                  Text(
                    register
                        ? 'Create your account'
                        : reset
                        ? 'Reset password'
                        : 'Welcome back',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reset ? 'Enter your email to receive a reset link.' : 'Your vehicles, maintenance and service history in one place.',
                  ),
                  const SizedBox(height: 24),
                  Panel(
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (register) ...[
                            AppTextField(
                              controller: name,
                              label: 'Full name',
                              validator: (value) {
                                final length = value?.trim().length ?? 0;
                                return length < 2 || length > 80
                                    ? 'Enter 2–80 characters'
                                    : null;
                              },
                            ),
                            const SizedBox(height: 14),
                          ],
                          AppTextField(
                            controller: email,
                            label: 'Email',
                            keyboardType: TextInputType.emailAddress,
                            validator: validateEmail,
                          ),
                          if (!reset) ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: password,
                              obscureText: hidden,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => hidden = !hidden),
                                  icon: Icon(
                                    hidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) => validatePassword(
                                value,
                                registering: register,
                              ),
                            ),
                          ],
                          if (register) ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: confirmPassword,
                              obscureText: hidden,
                              decoration: const InputDecoration(
                                labelText: 'Confirm password',
                              ),
                              validator: (value) =>
                                  validateConfirmation(value, password.text),
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: role,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Account type',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'owner',
                                  child: Text('Vehicle owner'),
                                ),
                                DropdownMenuItem(
                                  value: 'mechanic',
                                  child: Text('Mechanic (approval required)'),
                                ),
                              ],
                              onChanged: auth.busy
                                  ? null
                                  : (value) =>
                                        setState(() => role = value ?? 'owner'),
                            ),
                          ],
                          if (!reset && !register)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: auth.busy
                                    ? null
                                    : () => change(AuthMode.reset),
                                child: const Text('Forgot password?'),
                              ),
                            ),
                          if (auth.error != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                auth.error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            busy: auth.busy,
                            onPressed: submit,
                            label: register
                                ? 'Create account'
                                : reset
                                ? 'Send reset link'
                                : 'Sign in',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: auth.busy
                        ? null
                        : () => change(
                            mode == AuthMode.login
                                ? AuthMode.register
                                : AuthMode.login,
                          ),
                    child: Text(
                      mode == AuthMode.login
                          ? 'New to CarCare? Create account'
                          : 'Back to sign in',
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
