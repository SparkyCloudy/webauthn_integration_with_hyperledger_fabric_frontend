import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart' show ScopedBuilder;
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import 'package:siakad_web/features/auth/presentation/stores/auth_state.dart'
    show AuthState;
import 'package:siakad_web/features/auth/presentation/stores/auth_store.dart'
    show AuthStore;

import 'stores/admin_user_management_state.dart' show AdminUserManagementState;
import 'stores/admin_user_management_store.dart' show AdminUserManagementStore;

class AdminUserManagementPage extends StatefulWidget {
  const AdminUserManagementPage({super.key});

  @override
  State<AdminUserManagementPage> createState() =>
      _AdminUserManagementPageState();
}

class _AdminUserManagementPageState extends State<AdminUserManagementPage> {
  final AdminUserManagementStore _store = ServiceProvider.injector
      .get<AdminUserManagementStore>();
  final AuthStore _authStore = ServiceProvider.injector.get<AuthStore>();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();

  late final void Function() _authDisposer;

  @override
  void initState() {
    super.initState();
    _authDisposer = _authStore.observer(onState: _handleAuthStateChange);
  }

  void _handleAuthStateChange(AuthState authState) {
    final user = authState.user;
    if (user == null) {
      context.go('/auth');
      return;
    }
    if (!user.isEnrollmentCompleted) {
      context.go('/enrollment');
      return;
    }
    if (!user.isAdmin) {
      context.go('/dashboard');
    }
  }

  @override
  void dispose() {
    _authDisposer();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin User Management'),
        actions: [
          IconButton(
            onPressed: () => context.go('/dashboard'),
            icon: const Icon(Icons.dashboard_customize),
          ),
          IconButton(
            onPressed: _authStore.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ScopedBuilder<AdminUserManagementStore, AdminUserManagementState>(
            store: _store,
            onState: (context, state) {
              return Card(
                margin: const EdgeInsets.all(24),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Create pre-registered identity',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Allowed domains: @gmail.com and @pnb.ac.id',
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'User email',
                          ),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isEmpty) {
                              return 'Email is required';
                            }
                            if (!_store.isAllowedEmailDomain(email)) {
                              return 'Only @gmail.com or @pnb.ac.id is allowed';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: state.selectedRole,
                          items: _store.allowedRoles
                              .map(
                                (role) => DropdownMenuItem<String>(
                                  value: role.toUpperCase(),
                                  child: Text(role),
                                ),
                              )
                              .toList(),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Role',
                          ),
                          onChanged: state.isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    _store.setSelectedRole(value);
                                  }
                                },
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: state.isSubmitting ? null : _submitForm,
                          icon: state.isSubmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.person_add_alt_1),
                          label: Text(
                            state.isSubmitting
                                ? 'Registering...'
                                : 'Register user',
                          ),
                        ),
                        if (state.message != null) ...[
                          const SizedBox(height: 16),
                          _StatusBanner(
                            message: state.message!,
                            isError: state.hasError,
                          ),
                        ],
                        if (state.hasSuccessResult) ...[
                          const SizedBox(height: 16),
                          _RegistrationResultCard(state: state),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    await _store.submitUserRegistration(email: _emailController.text);
  }
}

class _StatusBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _StatusBanner({required this.message, required this.isError});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color backgroundColor = isError
        ? colorScheme.errorContainer
        : colorScheme.primaryContainer;
    final Color foregroundColor = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: TextStyle(color: foregroundColor)),
    );
  }
}

class _RegistrationResultCard extends StatelessWidget {
  final AdminUserManagementState state;

  const _RegistrationResultCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final result = state.result;
    if (result == null) {
      return const SizedBox.shrink();
    }

    final profile = result.data;
    final displayName = profile.displayName?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.green.shade50,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Registration result',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text('User ID: ${profile.id}'),
          Text('Email: ${profile.email}'),
          Text('Role: ${profile.role}'),
          if (displayName.isNotEmpty) Text('Name: $displayName'),
        ],
      ),
    );
  }
}
