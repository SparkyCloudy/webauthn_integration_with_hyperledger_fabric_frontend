import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import 'package:siakad_web/features/auth/domain/entities/webauthn_failure.dart'
    show WebAuthnFailure;
import 'package:siakad_web/features/auth/presentation/stores/auth_state.dart'
    show AuthState;
import 'package:siakad_web/features/auth/presentation/stores/auth_store.dart'
    show AuthStore;
import 'package:siakad_web/features/auth/presentation/stores/passkey_register_store.dart'
    show PasskeyRegisterState, PasskeyRegisterStore;
import 'package:siakad_web/features/auth/presentation/stores/passkey_manage_store.dart'
    show PasskeyManageStore;

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final authStore = ServiceProvider.injector.get<AuthStore>();
  late final PasskeyRegisterStore _passkeyStore;
  late final void Function() _disposer;

  final _formKey = GlobalKey<FormState>();
  final _enrollmentIdController = TextEditingController();
  final _enrollmentSecretController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _passkeyStore = authStore.module.get<PasskeyRegisterStore>();
    _disposer = authStore.observer(
      onState: (state) {
        if (state.user == null) {
          context.go('/auth');
          return;
        }
      },
    );
    _checkPasskeysStatus();
  }

  Future<void> _checkPasskeysStatus() async {
    try {
      final manageStore = authStore.module.get<PasskeyManageStore>();
      await manageStore.load();
      final hasPasskeys = manageStore.state.items.isNotEmpty;
      authStore.updatePasskeyRegisteredStatus(hasPasskeys);
    } catch (e) {
      // Ignore or log error
    }
  }

  @override
  void dispose() {
    _disposer();
    _enrollmentIdController.dispose();
    _enrollmentSecretController.dispose();
    super.dispose();
  }

  void _showEnrollmentDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: const [
              Icon(Icons.badge_outlined, color: Colors.indigo),
              SizedBox(width: 8),
              Text(
                'Identity Enrollment',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Enter the enrollment ID and enrollment secret sent by admin to bootstrap your identity.',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _enrollmentIdController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Enrollment ID',
                      prefixIcon: Icon(Icons.perm_identity),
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
                      prefixIcon: Icon(Icons.lock_outline),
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
                  const SizedBox(height: 8),
                  Text(
                    'Attempts left: ${authStore.remainingEnrollmentAttempts}/${authStore.maxEnrollmentAttempts}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.indigo,
              ),
              onPressed: () async {
                if (_formKey.currentState!.validate()) {
                  final nav = Navigator.of(context);
                  nav.pop();
                  await _submitEnrollmentInfo();
                }
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submitEnrollmentInfo() async {
    await authStore.submitEnrollmentCredentials(
      enrollmentId: _enrollmentIdController.text,
      enrollmentSecret: _enrollmentSecretController.text,
    );
  }

  Future<void> _runFirstDeviceRegistration() async {
    final controller = TextEditingController(text: '');
    final label = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Name your device'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Device label (optional)',
            hintText: 'e.g., My Laptop, Work Phone',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (!mounted || label == null) return;

    final ok = await _passkeyStore.register(label: label);
    if (!mounted) return;
    if (ok) {
      await authStore.completeFirstDeviceSetup();
    } else {
      final err = _passkeyStore.error;
      final message = err is WebAuthnFailure
          ? err.messageId
          : err?.toString() ?? 'Registration failed';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: authStore.signOut,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
          child: Center(
            child: ScopedBuilder<AuthStore, AuthState>(
              store: authStore,
              onLoading: (context) => const CircularProgressIndicator(),
              onError: (context, error) => Text(
                'Error: $error',
                style: const TextStyle(color: Colors.red),
              ),
              onState: (context, state) {
                final user = state.user;
                if (user == null) {
                  return const SizedBox.shrink();
                }

                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Welcome to your Dashboard!',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    if (user.picture != null)
                      CircleAvatar(
                        radius: 40,
                        backgroundImage: NetworkImage(user.picture!),
                      )
                    else
                      const CircleAvatar(
                        radius: 40,
                        child: Icon(Icons.person, size: 40),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      user.displayName ?? 'User',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(user.email,
                        style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(
                      'Role: ${user.role}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 40),
                    const Text(
                      'Security Center',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 24,
                      runSpacing: 24,
                      alignment: WrapAlignment.center,
                      children: [
                        // Card 1: WebAuthn Passkey Registration
                        _SecurityCard(
                          title: 'Biometric Passkey',
                          description:
                              'Secure your account using passwordless Windows Hello, TouchID, or face recognition.',
                          statusWidget: ScopedBuilder<
                              PasskeyRegisterStore,
                              PasskeyRegisterState>(
                            store: _passkeyStore,
                            onLoading: (_) => const SizedBox(
                              height: 48,
                              child: Center(
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                            onError: (context, error) {
                              final msg = error is WebAuthnFailure
                                  ? error.messageId
                                  : error.toString();
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Registration failed: $msg',
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    onPressed: _runFirstDeviceRegistration,
                                    icon: const Icon(Icons.fingerprint),
                                    label: const Text('Try again'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade50,
                                      foregroundColor: Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              );
                            },
                            onState: (context, _) {
                              final isReg = state.user?.isPasskeyRegistered ??
                                  false;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (isReg) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFe6f4ea),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFF10b981)
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Row(
                                        children: const [
                                          Icon(
                                            Icons.check_circle,
                                            color: Color(0xFF10b981),
                                            size: 18,
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Passkey Linked',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF0f766e),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ] else ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: Colors.amber.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            color: Colors.amber.shade800,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              'No Passkey registered.',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFF78350f),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  if (isReg) ...[
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.indigo,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size.fromHeight(44),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () => context.go('/profile/security'),
                                      icon: const Icon(Icons.security),
                                      label: const Text('Manage Passkeys'),
                                    ),
                                  ] else ...[
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF10b981),
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size.fromHeight(44),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: _passkeyStore.isSupported
                                          ? _runFirstDeviceRegistration
                                          : null,
                                      icon: const Icon(Icons.fingerprint),
                                      label: const Text('Register Passkey'),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                        // Card 2: Network Identity Enrollment
                        _SecurityCard(
                          title: 'Network Identity',
                          description:
                              'Enroll and verify your network identifier using single-use credentials.',
                          statusWidget: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if ((state.user?.isEnrollmentCompleted ?? false) ||
                                  (state.hasSubmittedEnrollmentInfo &&
                                      state.pendingEnrollmentId != null)) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFe6f4ea),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF10b981)
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle,
                                        color: Color(0xFF10b981),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Linked: ${state.wallet?.enrollmentId ?? state.pendingEnrollmentId ?? 'Active'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0f766e),
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ] else ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.amber.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.warning_amber_rounded,
                                        color: Colors.amber.shade800,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text(
                                          'Not enrolled yet.',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF78350f),
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              (() {
                                final isReg = state.user?.isPasskeyRegistered ?? false;
                                final isEnrolled = state.user?.isEnrollmentCompleted ?? false;

                                if (isEnrolled) {
                                  return ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(44),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: null,
                                    icon: const Icon(Icons.check_circle_outline),
                                    label: const Text('Identity Enrolled'),
                                  );
                                }

                                return isReg
                                    ? ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          minimumSize: const Size.fromHeight(44),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                        ),
                                        onPressed: _showEnrollmentDialog,
                                        icon: const Icon(Icons.badge_outlined),
                                        label: Text(
                                          state.hasSubmittedEnrollmentInfo
                                              ? 'Update Identity Info'
                                              : 'Enroll Identity',
                                        ),
                                      )
                                    : Tooltip(
                                        message: 'Register a passkey first to secure your identity.',
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            minimumSize: const Size.fromHeight(44),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                          ),
                                          onPressed: null,
                                          icon: const Icon(Icons.badge_outlined),
                                          label: Text(
                                            state.hasSubmittedEnrollmentInfo
                                                ? 'Update Identity Info'
                                                : 'Enroll Identity',
                                          ),
                                        ),
                                      );
                              })(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (user.isAdmin) ...[
                      const SizedBox(height: 32),
                      FilledButton.icon(
                        onPressed: () => context.go('/admin/user-management'),
                        icon: const Icon(Icons.admin_panel_settings),
                        label: const Text('Admin user management'),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SecurityCard extends StatelessWidget {
  final String title;
  final String description;
  final Widget statusWidget;

  const _SecurityCard({
    required this.title,
    required this.description,
    required this.statusWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          statusWidget,
        ],
      ),
    );
  }
}
