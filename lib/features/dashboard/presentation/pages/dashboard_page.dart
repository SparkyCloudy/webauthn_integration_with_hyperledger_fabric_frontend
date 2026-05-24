import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import 'package:siakad_web/features/auth/presentation/stores/auth_state.dart'
    show AuthState;
import 'package:siakad_web/features/auth/presentation/stores/auth_store.dart'
    show AuthStore;

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final authStore = ServiceProvider.injector.get<AuthStore>();
  late final void Function() _disposer;

  @override
  void initState() {
    super.initState();
    _disposer = authStore.observer(
      onState: (state) {
        if (state.user == null) {
          context.go('/auth');
          return;
        }
        if (!state.user!.isEnrollmentCompleted) {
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
      body: Center(
        child: ScopedBuilder<AuthStore, AuthState>(
          store: authStore,
          onLoading: (context) => const CircularProgressIndicator(),
          onError: (context, error) =>
              Text('Error: $error', style: const TextStyle(color: Colors.red)),
          onState: (context, state) {
            final user = state.user;
            if (user == null || !user.isEnrollmentCompleted) {
              return const SizedBox.shrink();
            }

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Welcome to your Dashboard!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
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
                Text(user.email, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  'Role: ${user.role}',
                  style: const TextStyle(color: Colors.black54),
                ),
                if (user.isAdmin) ...[
                  const SizedBox(height: 24),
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
    );
  }
}
