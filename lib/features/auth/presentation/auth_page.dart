import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import '../domain/entities/webauthn_failure.dart' show WebAuthnFailure;
import 'stores/auth_state.dart' show AuthState;
import 'stores/auth_store.dart' show AuthStore;
import 'stores/passkey_signin_store.dart'
    show PasskeySignInState, PasskeySignInStore;
import 'widgets/webauthn_unsupported_banner.dart'
    show WebAuthnUnsupportedBanner;

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final authStore = ServiceProvider.injector.get<AuthStore>();
  final passkeyStore = ServiceProvider.injector.get<PasskeySignInStore>();
  late final void Function() _disposer;

  @override
  void initState() {
    super.initState();
    _disposer = authStore.observer(
      onState: (state) {
        if (state.user != null) {
          context.go('/dashboard');
        }
      },
    );
  }

  @override
  void dispose() {
    _disposer();
    super.dispose();
  }

  Future<void> _onPasskeyPressed() async {
    final ok = await passkeyStore.signIn();
    if (!mounted || ok) return;
    final err = passkeyStore.error;
    final message = err is WebAuthnFailure
        ? err.messageId
        : err?.toString() ?? 'Sign-in failed';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade300, Colors.deepPurple.shade300],
          ),
        ),
        child: Center(
          child: ScopedBuilder<AuthStore, AuthState>(
            store: authStore,
            onLoading: (context) =>
                const CircularProgressIndicator(color: Colors.white),
            onError: (context, error) => Text(
              'Error: $error',
              style: const TextStyle(
                color: Colors.redAccent,
                backgroundColor: Colors.white,
              ),
            ),
            onState: (context, state) {
              return Container(
                width: 380,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40.0,
                  vertical: 50.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    ScopedBuilder<PasskeySignInStore, PasskeySignInState>(
                      store: passkeyStore,
                      onLoading: (_) => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                      onState: (_, _) => Column(
                        children: [
                          if (passkeyStore.isSupported)
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF10b981),
                                ),
                                onPressed: _onPasskeyPressed,
                                icon: const Icon(Icons.fingerprint),
                                label: const Text('Sign in with passkey'),
                              ),
                            )
                          else
                            const WebAuthnUnsupportedBanner(),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Expanded(child: Divider(color: Colors.white54)),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  'or',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                              Expanded(child: Divider(color: Colors.white54)),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    Container(
                      height: 44,
                      alignment: Alignment.center,
                      child: authStore.renderWebButton(),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Allowed domains: @gmail.com and @pnb.ac.id',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
