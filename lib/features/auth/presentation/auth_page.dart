import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import 'stores/auth_state.dart' show AuthState;
import 'stores/auth_store.dart' show AuthStore;

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final authStore = ServiceProvider.injector.get<AuthStore>();
  late final void Function() _disposer;

  @override
  void initState() {
    super.initState();
    _disposer = authStore.observer(
      onState: (state) {
        if (state.user != null) {
          if (state.user!.isEnrollmentCompleted) {
            context.go('/dashboard');
            return;
          }
          context.go('/enrollment');
        }
      },
    );
  }

  @override
  void dispose() {
    _disposer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // A soft, modern gradient background to make the transparent square pop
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
              // The transparent glassmorphism square
              return Container(
                width: 380,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40.0,
                  vertical: 50.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.2,
                  ), // Semi-transparent white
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
                    // Logged Out State
                    const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 40),
                    // The Google Sign-In Web Button Container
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
