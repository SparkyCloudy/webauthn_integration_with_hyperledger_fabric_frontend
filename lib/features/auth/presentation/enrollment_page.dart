import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import 'stores/auth_state.dart' show AuthState;
import 'stores/auth_store.dart' show AuthStore;

class EnrollmentPage extends StatefulWidget {
  const EnrollmentPage({super.key});

  @override
  State<EnrollmentPage> createState() => _EnrollmentPageState();
}

class _EnrollmentPageState extends State<EnrollmentPage> {
  final AuthStore _authStore = ServiceProvider.injector.get<AuthStore>();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _enrollmentIdController = TextEditingController();
  final TextEditingController _enrollmentSecretController =
      TextEditingController();

  late final void Function() _disposer;

  @override
  void initState() {
    super.initState();
    _disposer = _authStore.observer(
      onState: (state) {
        final user = state.user;
        if (user == null) {
          context.go('/auth');
          return;
        }
        if (user.isEnrollmentCompleted) {
          context.go('/dashboard');
        }
      },
    );
  }

  @override
  void dispose() {
    _disposer();
    _enrollmentIdController.dispose();
    _enrollmentSecretController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.indigo.shade400, Colors.blueGrey.shade700],
          ),
        ),
        child: Center(
          child: ScopedBuilder<AuthStore, AuthState>(
            store: _authStore,
            onLoading: (context) =>
                const CircularProgressIndicator(color: Colors.white),
            onError: (context, error) => _IdentityCard(
              title: 'Identity bootstrap',
              child: Text(
                'Error: $error',
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
            onState: (context, state) {
              final user = state.user;
              if (user == null) {
                return const SizedBox.shrink();
              }

              if (state.isEnrollmentLocked) {
                return _IdentityCard(
                  title: 'Enrollment locked',
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'You have reached the retry limit. Ask admin to re-issue enrollment credentials.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _authStore.signOut,
                        icon: const Icon(Icons.logout),
                        label: const Text('Sign out'),
                      ),
                    ],
                  ),
                );
              }

              if (!state.hasSubmittedEnrollmentInfo) {
                return _IdentityCard(
                  title: 'First-device enrollment',
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Welcome ${user.displayName ?? user.email}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Enter the enrollment ID and enrollment secret sent by admin.',
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _enrollmentIdController,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Enrollment ID',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enrollment ID is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _enrollmentSecretController,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Enrollment secret',
                          ),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enrollment secret is required';
                            }
                            if (value.trim().length < 8) {
                              return 'Secret must be at least 8 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Attempts left: ${_authStore.remainingEnrollmentAttempts}/${_authStore.maxEnrollmentAttempts}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _submitEnrollmentInfo,
                          child: const Text('Submit enrollment info'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return _IdentityCard(
                title: 'Device verification',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Enrollment ID: ${state.pendingEnrollmentId}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Continue to first-device verification. This step completes enrollment and unlocks protected routes.',
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _authStore.completeFirstDeviceSetup,
                      icon: const Icon(Icons.verified_user),
                      label: const Text('Verify with WebAuthn'),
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

  Future<void> _submitEnrollmentInfo() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    await _authStore.submitEnrollmentCredentials(
      enrollmentId: _enrollmentIdController.text,
      enrollmentSecret: _enrollmentSecretController.text,
    );
  }
}

class _IdentityCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _IdentityCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Card(
        elevation: 10,
        margin: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
