import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import '../domain/entities/passkey_summary.dart' show PasskeySummary;
import '../domain/entities/webauthn_failure.dart' show WebAuthnFailure;
import 'stores/auth_store.dart' show AuthStore;
import 'stores/passkey_manage_store.dart'
    show PasskeyManageState, PasskeyManageStore;
import 'widgets/biometric_loader.dart' show BiometricLoader;
import 'widgets/passkey_card.dart' show PasskeyCard;
import 'widgets/webauthn_unsupported_banner.dart'
    show WebAuthnUnsupportedBanner;

class SecurityPortalPage extends StatefulWidget {
  const SecurityPortalPage({super.key});

  @override
  State<SecurityPortalPage> createState() => _SecurityPortalPageState();
}

class _SecurityPortalPageState extends State<SecurityPortalPage> {
  final AuthStore _authStore = ServiceProvider.injector.get<AuthStore>();
  late final PasskeyManageStore _store;

  @override
  void initState() {
    super.initState();
    _store = _authStore.module.get<PasskeyManageStore>();
    _store.load();
  }

  String _defaultLabel() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return 'My device · $y-$m-$d';
  }

  Future<void> _addAnother() async {
    final controller = TextEditingController(text: _defaultLabel());
    final label = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register a new passkey'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Device label'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Register'),
          ),
        ],
      ),
    );
    if (!mounted || label == null || label.isEmpty) return;
    final ok = await _store.registerAnother(label);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Passkey added.' : 'Failed to add passkey.')),
    );
  }

  Future<void> _confirmAndDelete(PasskeySummary item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete passkey?'),
        content: Text(
          'This will permanently remove "${item.label}" from your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _store.delete(item);
  }

  Future<void> _confirmAndRename(PasskeySummary item) async {
    final controller = TextEditingController(text: item.label);
    final formKey = GlobalKey<FormState>();
    final newLabel = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename passkey'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Device label',
              border: OutlineInputBorder(),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Label is required';
              }
              if (val.trim().length > 40) {
                return 'Maximum 40 characters';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || newLabel == null || newLabel.isEmpty || newLabel == item.label) return;
    final ok = await _store.rename(item, newLabel);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Passkey renamed.' : 'Failed to rename passkey.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: ScopedBuilder<PasskeyManageStore, PasskeyManageState>(
        store: _store,
        onLoading: (_) =>
            const Center(child: BiometricLoader(message: 'Loading passkeys...')),
        onError: (context, error) {
          final msg = error is WebAuthnFailure
              ? error.messageId
              : error.toString();
          return _Body(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_store.isSupported) const WebAuthnUnsupportedBanner(),
                const SizedBox(height: 12),
                Text(
                  'Could not load passkeys: $msg',
                  style: const TextStyle(color: Colors.redAccent),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _store.load,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        },
        onState: (context, state) {
          final items = state.items;
          return _Body(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_store.isSupported) const WebAuthnUnsupportedBanner(),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Registered passkeys',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _store.isSupported ? _addAnother : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Add device'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (items.isEmpty && state.initialLoaded)
                  const Text(
                    'No passkeys registered yet. Add one to enable fast sign-in.',
                  ),
                ...items.map(
                  (item) => PasskeyCard(
                    summary: item,
                    deletionBlocked: items.length <= 1,
                    onDelete: () => _confirmAndDelete(item),
                    onRename: () => _confirmAndRename(item),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final Widget child;
  const _Body({required this.child});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: child,
      ),
    );
  }
}
