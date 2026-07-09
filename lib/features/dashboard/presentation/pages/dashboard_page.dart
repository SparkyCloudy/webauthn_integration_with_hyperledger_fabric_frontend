import 'dart:convert' show jsonDecode;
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

import 'package:siakad_web/features/fabric_transaction/fabric_transaction_module.dart'
    show FabricTransactionModule;
import 'package:siakad_web/features/fabric_transaction/presentation/stores/fabric_transaction_store.dart'
    show FabricTransactionStore, FabricTransactionState, FabricTxHistoryItem;
import 'package:siakad_web/features/auth/domain/usecases/passkey_usecases.dart'
    show GetWebAuthnAuthenticationOptionsUseCase;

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

  late final FabricTransactionModule _fabricTxModule;
  late final FabricTransactionStore _fabricTxStore;
  final _txNameController = TextEditingController(text: 'GetAllAssets');
  final _txArgsController = TextEditingController(text: '[]');

  @override
  void initState() {
    super.initState();
    _passkeyStore = authStore.module.get<PasskeyRegisterStore>();
    _fabricTxModule = FabricTransactionModule();
    _fabricTxStore = _fabricTxModule.get<FabricTransactionStore>();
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
    _txNameController.dispose();
    _txArgsController.dispose();
    _fabricTxModule.dispose();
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
                    if (state.user?.isEnrollmentCompleted ?? false) ...[
                      const SizedBox(height: 40),
                      const Text(
                        'Fabric Transaction Hub',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Submit and sign Fabric transactions securely offline from your browser.',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          minimumSize: const Size(220, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => context.go('/assets'),
                        icon: const Icon(Icons.inventory_2_outlined),
                        label: const Text('Open Asset Ledger Catalog'),
                      ),
                      const SizedBox(height: 28),
                      _FabricTransactionDemoCard(
                        authStore: authStore,
                        authState: state,
                        txStore: _fabricTxStore,
                        txNameController: _txNameController,
                        txArgsController: _txArgsController,
                      ),
                    ],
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

class _FabricTransactionDemoCard extends StatefulWidget {
  final AuthStore authStore;
  final AuthState authState;
  final FabricTransactionStore txStore;
  final TextEditingController txNameController;
  final TextEditingController txArgsController;

  const _FabricTransactionDemoCard({
    required this.authStore,
    required this.authState,
    required this.txStore,
    required this.txNameController,
    required this.txArgsController,
  });

  @override
  State<_FabricTransactionDemoCard> createState() => _FabricTransactionDemoCardState();
}

class _FabricTransactionDemoCardState extends State<_FabricTransactionDemoCard> {
  final _demoFormKey = GlobalKey<FormState>();

  /// Transaction methods exposed by the deployed `basic` (asset-transfer-basic)
  /// chaincode, each mapped to a starter arguments template (JSON array).
  /// Names are case-sensitive and must match the @Transaction methods in
  /// AssetTransfer.java; an unknown name triggers the chaincode's
  /// `unknownTransaction` handler ("Undefined contract method called").
  static const Map<String, String> _basicChaincodeMethods = {
    'GetAllAssets': '[]',
    'InitLedger': '[]',
    'CreateAsset': '["asset10", "blue", "5", "Tomoko", "300"]',
    'ReadAsset': '["asset10"]',
    'UpdateAsset': '["asset10", "blue", "5", "Tomoko", "300"]',
    'TransferAsset': '["asset10", "Maria"]',
    'AssetExists': '["asset10"]',
    'DeleteAsset': '["asset10"]',
  };

  @override
  void initState() {
    super.initState();
    // The dropdown's initialValue must be one of the registered items, so
    // coerce any stale/invalid name in the shared controller to a valid one.
    final current = widget.txNameController.text.trim();
    if (!_basicChaincodeMethods.containsKey(current)) {
      final fallback = _basicChaincodeMethods.keys.first;
      widget.txNameController.text = fallback;
      widget.txArgsController.text = _basicChaincodeMethods[fallback]!;
    }
  }

  int _getCurrentStep(String progress) {
    if (progress.contains('Preparing')) return 1;
    if (progress.contains('Decrypting')) return 2;
    if (progress.contains('Signing proposal')) return 3;
    if (progress.contains('Endorsing')) return 4;
    if (progress.contains('Signing transaction')) return 5;
    if (progress.contains('Submitting')) return 6;
    if (progress.contains('Signing commit')) return 7;
    if (progress.contains('Confirming')) return 8;
    if (progress.contains('completed')) return 9; // Completed successfully
    return 0;
  }

  Future<void> _submitTransaction() async {
    if (!_demoFormKey.currentState!.validate()) return;

    final txName = widget.txNameController.text.trim();
    final rawArgs = widget.txArgsController.text.trim();

    List<String> argsList = [];
    try {
      final decoded = jsonDecode(rawArgs) as List;
      argsList = decoded.map((e) => e.toString()).toList();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid arguments format: $e')),
      );
      return;
    }

    final wallet = widget.authState.wallet;
    if (wallet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No wallet identity found. Please enroll first.')),
      );
      return;
    }

    try {
      final getAuthOptionsUseCase =
          widget.authStore.module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      await widget.txStore.submit(
        transactionName: txName,
        args: argsList,
        wallet: wallet,
        authOptions: authOptions,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading authentication options: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isWide = media.size.width > 850;

    final formContent = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _demoFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'New Fabric Transaction',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              'Configure and sign a new ledger invocation request securely.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              initialValue: widget.txNameController.text,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Transaction Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.dns_outlined),
                helperText: 'Methods of the deployed "basic" chaincode',
              ),
              items: _basicChaincodeMethods.keys
                  .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                widget.txNameController.text = value;
                // Auto-fill a matching args template (still editable below).
                widget.txArgsController.text = _basicChaincodeMethods[value]!;
              },
              validator: (v) => (v == null || !_basicChaincodeMethods.containsKey(v))
                  ? 'Select a valid transaction'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: widget.txArgsController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Arguments (JSON Array)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.list_alt_outlined),
                hintText: 'e.g., ["arg1", "arg2"]',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Arguments list is required';
                }
                try {
                  final dec = jsonDecode(v);
                  if (dec is! List) return 'Arguments must be a JSON array';
                } catch (_) {
                  return 'Must be valid JSON array';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber.shade800, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Requires single biometric/device authentication to decrypt your wallet private key.',
                      style: TextStyle(fontSize: 11, color: Color(0xFF78350f), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ScopedBuilder<FabricTransactionStore, FabricTransactionState>(
              store: widget.txStore,
              onState: (context, state) {
                final progress = widget.txStore.state.progressText.toLowerCase();
                final isLoading = progress.isNotEmpty &&
                    !progress.contains('completed') &&
                    !progress.contains('failed');
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      colors: [Colors.indigo, Colors.blue],
                    ),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: isLoading ? null : _submitTransaction,
                    icon: isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.electric_bolt_outlined),
                    label: Text(isLoading ? 'Processing Pipeline...' : 'Submit Transaction (Offline Sign)'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );

    final statusContent = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ScopedBuilder<FabricTransactionStore, FabricTransactionState>(
        store: widget.txStore,
        onState: (context, state) {
          final progress = state.progressText.toLowerCase();
          final isPipelineActive = progress.isNotEmpty &&
              !progress.contains('completed') &&
              !progress.contains('failed');
          final isSuccess = state.lastResponse != null;
          final isError = progress.contains('failed');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Execution Pipeline Status',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 16),
              if (isPipelineActive) ...[
                Text(
                  'Current status: ${state.progressText}',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.indigo, fontSize: 13),
                ),
                const SizedBox(height: 16),
                _LiveSigningStepper(currentStep: _getCurrentStep(state.progressText)),
              ] else if (isSuccess) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFe6f4ea),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF10b981).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.check_circle_outline, color: Color(0xFF10b981), size: 24),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Transaction Committed Successfully!',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0f766e), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Payload Decrypted Output:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Text(
                      state.lastResponse?.payload ?? '',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Colors.black87),
                    ),
                  ),
                ),
              ] else if (isError) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Signing Pipeline Failed',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7f1d1d), fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              state.progressText,
                              style: TextStyle(fontSize: 12, color: Colors.red.shade900),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.electric_bolt, color: Colors.grey.shade300, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'No transaction has been executed yet.',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (state.history.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                const Text(
                  'Transaction History (Session)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: ListView.separated(
                    itemCount: state.history.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final FabricTxHistoryItem item = state.history[index];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.transactionName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.txId,
                                    style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFe6f4ea),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'SUCCESS',
                                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF0f766e)),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${item.timestamp.hour.toString().padLeft(2, '0')}:${item.timestamp.minute.toString().padLeft(2, '0')}:${item.timestamp.second.toString().padLeft(2, '0')}',
                                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: formContent),
          const SizedBox(width: 24),
          Expanded(child: statusContent),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          formContent,
          const SizedBox(height: 24),
          statusContent,
        ],
      );
    }
  }
}

class _LiveSigningStepper extends StatelessWidget {
  final int currentStep;

  const _LiveSigningStepper({required this.currentStep});

  Widget _buildStep(int stepIndex, String title, bool isLast) {
    final isDone = stepIndex < currentStep;
    final isActive = stepIndex == currentStep;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone
                    ? const Color(0xFF10b981)
                    : isActive
                        ? Colors.indigo
                        : Colors.grey.shade200,
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : isActive
                        ? const SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            stepIndex.toString(),
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                          ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 20,
                color: isDone ? const Color(0xFF10b981) : Colors.grey.shade200,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive || isDone ? FontWeight.bold : FontWeight.normal,
                  color: isActive
                      ? Colors.indigo
                      : isDone
                          ? const Color(0xFF0f766e)
                          : Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildStep(1, 'Prepare proposal payload via backend API', false),
        _buildStep(2, 'Derive PRF key and decrypt wallet keys in browser', false),
        _buildStep(3, 'Sign transaction proposal using decrypted private key', false),
        _buildStep(4, 'Request proposal endorsement from backend peer gateway', false),
        _buildStep(5, 'Sign transaction commit envelope in browser', false),
        _buildStep(6, 'Submit signed transaction to the orderer', false),
        _buildStep(7, 'Sign commit-status request in browser', false),
        _buildStep(8, 'Confirm on-ledger commit status', true),
      ],
    );
  }
}
