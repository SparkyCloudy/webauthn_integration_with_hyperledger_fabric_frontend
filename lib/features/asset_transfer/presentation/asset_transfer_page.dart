import 'package:flutter/material.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:go_router/go_router.dart';

import 'package:siakad_web/core/services/service_provider.dart' show ServiceProvider;
import 'package:siakad_web/features/auth/presentation/stores/auth_store.dart' show AuthStore;
import 'package:siakad_web/features/auth/presentation/stores/auth_state.dart' show AuthState;
import 'package:siakad_web/features/auth/domain/usecases/passkey_usecases.dart'
    show GetWebAuthnAuthenticationOptionsUseCase;
import '../asset_transfer_module.dart';
import '../domain/entities/asset.dart';
import 'stores/asset_transfer_store.dart';

class AssetTransferPage extends StatefulWidget {
  const AssetTransferPage({super.key});

  @override
  State<AssetTransferPage> createState() => _AssetTransferPageState();
}

class _AssetTransferPageState extends State<AssetTransferPage> {
  final AuthStore _authStore = ServiceProvider.injector.get<AuthStore>();
  late final AssetTransferModule _module;
  late final AssetTransferStore _store;

  bool _isInitiallyLoaded = false;

  @override
  void initState() {
    super.initState();
    _module = AssetTransferModule();
    _store = _module.get<AssetTransferStore>();
  }

  @override
  void dispose() {
    _module.dispose();
    super.dispose();
  }

  Future<void> _fetchAssets() async {
    final wallet = _authStore.state.wallet;
    if (wallet == null) return;

    try {
      final getAuthOptionsUseCase =
          _authStore.module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      await _store.load(wallet: wallet, authOptions: authOptions);
      setState(() {
        _isInitiallyLoaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verification failed: $e')),
      );
    }
  }

  Future<void> _initializeLedger() async {
    final wallet = _authStore.state.wallet;
    if (wallet == null) return;

    try {
      final getAuthOptionsUseCase =
          _authStore.module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      await _store.initLedger(wallet: wallet, authOptions: authOptions);
      setState(() {
        _isInitiallyLoaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ledger initialization failed: $e')),
      );
    }
  }

  Future<void> _createAsset() async {
    final idController = TextEditingController();
    final colorController = TextEditingController(text: 'blue');
    final sizeController = TextEditingController(text: '10');
    final ownerController = TextEditingController(text: _authStore.state.user?.displayName ?? 'Admin');
    final valController = TextEditingController(text: '100');
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Create New Ledger Asset'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: idController,
                  decoration: const InputDecoration(labelText: 'Asset ID', border: OutlineInputBorder()),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'ID is required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: 'blue',
                  decoration: const InputDecoration(labelText: 'Color', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'blue', child: Text('Blue')),
                    DropdownMenuItem(value: 'red', child: Text('Red')),
                    DropdownMenuItem(value: 'green', child: Text('Green')),
                    DropdownMenuItem(value: 'yellow', child: Text('Yellow')),
                    DropdownMenuItem(value: 'black', child: Text('Black')),
                    DropdownMenuItem(value: 'white', child: Text('White')),
                  ],
                  onChanged: (val) {
                    if (val != null) colorController.text = val;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: sizeController,
                  decoration: const InputDecoration(labelText: 'Size', border: OutlineInputBorder()),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Size is required';
                    if (int.tryParse(v) == null) return 'Must be an integer';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: ownerController,
                  decoration: const InputDecoration(labelText: 'Owner Name', border: OutlineInputBorder()),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Owner is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: valController,
                  decoration: const InputDecoration(labelText: 'Appraised Value (\$)', border: OutlineInputBorder()),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Value is required';
                    if (int.tryParse(v) == null) return 'Must be an integer';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result != true || !mounted) return;

    final wallet = _authStore.state.wallet;
    if (wallet == null) return;

    try {
      final getAuthOptionsUseCase =
          _authStore.module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      await _store.create(
        id: idController.text.trim(),
        color: colorController.text.trim(),
        size: int.parse(sizeController.text.trim()),
        owner: ownerController.text.trim(),
        appraisedValue: int.parse(valController.text.trim()),
        wallet: wallet,
        authOptions: authOptions,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create asset: $e')),
      );
    }
  }

  Future<void> _transferAsset(Asset asset) async {
    final ownerController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Transfer ${asset.id}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Current Owner: ${asset.owner}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 16),
              TextFormField(
                controller: ownerController,
                decoration: const InputDecoration(
                  labelText: 'New Owner Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'New owner name is required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Transfer'),
          ),
        ],
      ),
    );

    if (result != true || !mounted) return;

    final wallet = _authStore.state.wallet;
    if (wallet == null) return;

    try {
      final getAuthOptionsUseCase =
          _authStore.module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      await _store.transfer(
        id: asset.id,
        newOwner: ownerController.text.trim(),
        wallet: wallet,
        authOptions: authOptions,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to transfer asset: $e')),
      );
    }
  }

  Future<void> _deleteAsset(Asset asset) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Text('Are you sure you want to permanently delete asset "${asset.id}" from the ledger?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final wallet = _authStore.state.wallet;
    if (wallet == null) return;

    try {
      final getAuthOptionsUseCase =
          _authStore.module.get<GetWebAuthnAuthenticationOptionsUseCase>();
      final authOptions = await getAuthOptionsUseCase.call();

      await _store.delete(
        id: asset.id,
        wallet: wallet,
        authOptions: authOptions,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete asset: $e')),
      );
    }
  }

  Color _parseColor(String colorName) {
    switch (colorName.toLowerCase().trim()) {
      case 'blue':
        return Colors.blue;
      case 'red':
        return Colors.red;
      case 'green':
        return Colors.green;
      case 'yellow':
        return Colors.amber;
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.grey.shade300;
      case 'purple':
        return Colors.purple;
      case 'orange':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  int _getCurrentStep(String progress) {
    if (progress.contains('Fetching')) return 1;
    if (progress.contains('Preparing')) return 1;
    if (progress.contains('Decrypting')) return 2;
    if (progress.contains('Signing proposal')) return 3;
    if (progress.contains('Endorsing')) return 4;
    if (progress.contains('Signing transaction')) return 5;
    if (progress.contains('Deleting asset')) return 6;
    if (progress.contains('Creating asset')) return 6;
    if (progress.contains('Transferring asset')) return 6;
    if (progress.contains('Submitting')) return 6;
    if (progress.contains('completed')) return 7;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return ScopedBuilder<AuthStore, AuthState>(
      store: _authStore,
      onState: (context, authState) {
        final wallet = authState.wallet;
        if (wallet == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Asset Catalog')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 48, color: Colors.amber),
                  const SizedBox(height: 16),
                  const Text('Enrolled wallet required to access this catalog.'),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => context.go('/dashboard'),
                    child: const Text('Back to Dashboard'),
                  ),
                ],
              ),
            ),
          );
        }

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                title: const Text('Ledger Asset Catalog'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.go('/dashboard'),
                ),
                actions: [
                  if (_isInitiallyLoaded) ...[
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh Ledger',
                      onPressed: _fetchAssets,
                    ),
                    IconButton(
                      icon: const Icon(Icons.restart_alt),
                      tooltip: 'Init default assets',
                      onPressed: _initializeLedger,
                    ),
                  ],
                ],
              ),
              body: ScopedBuilder<AssetTransferStore, AssetTransferState>(
                store: _store,
                onState: (context, state) {
                  if (!_isInitiallyLoaded) {
                    return Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 420),
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const CircleAvatar(
                              radius: 32,
                              backgroundColor: Color(0xFFe0e7ff),
                              child: Icon(Icons.lock_person_outlined, color: Colors.indigo, size: 28),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Authentication Required',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'To query or execute transactions on the permissioned ledger, you must biometrically decrypt your identity key.',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 28),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.indigo,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: _fetchAssets,
                              icon: const Icon(Icons.fingerprint),
                              label: const Text('Verify and Load Assets'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final assets = state.assets;
                  if (assets.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          const Text(
                            'Ledger is empty',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text('Initialize the ledger with mock assets or create your first asset.'),
                          const SizedBox(height: 24),
                          Wrap(
                            spacing: 16,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _initializeLedger,
                                icon: const Icon(Icons.restart_alt),
                                label: const Text('Initialize Ledger'),
                              ),
                              FilledButton.icon(
                                onPressed: _createAsset,
                                icon: const Icon(Icons.add),
                                label: const Text('Create Asset'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Blockchain Assets (${assets.length})',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: Colors.indigo),
                              onPressed: _createAsset,
                              icon: const Icon(Icons.add),
                              label: const Text('Create Asset'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Expanded(
                          child: GridView.builder(
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 340,
                              mainAxisExtent: 220,
                              crossAxisSpacing: 20,
                              mainAxisSpacing: 20,
                            ),
                            itemCount: assets.length,
                            itemBuilder: (context, index) {
                              final asset = assets[index];
                              final colorVal = _parseColor(asset.color);

                              return Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.grid_3x3, color: Colors.indigo, size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            asset.id,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Color:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              Row(
                                                children: [
                                                  Container(
                                                    width: 12,
                                                    height: 12,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: colorVal,
                                                      border: Border.all(color: Colors.grey.shade300),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    asset.color.toUpperCase(),
                                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Size:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              Text(
                                                '${asset.size} units',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Owner:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              Text(
                                                asset.owner,
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Appraised Value:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              Text(
                                                '\$${asset.appraisedValue}',
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal),
                                              ),
                                            ],
                                          ),

                                        ],
                                      ),
                                    ),
                                    const Divider(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextButton.icon(
                                            onPressed: () => _transferAsset(asset),
                                            icon: const Icon(Icons.swap_horiz, size: 16),
                                            label: const Text('Transfer', style: TextStyle(fontSize: 12)),
                                            style: TextButton.styleFrom(foregroundColor: Colors.indigo),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => _deleteAsset(asset),
                                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                          tooltip: 'Delete Asset',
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
                    ),
                  );
                },
              ),
            ),
            ScopedBuilder<AssetTransferStore, AssetTransferState>(
              store: _store,
              onState: (context, state) {
                final isLoading = _store.state.progressText.isNotEmpty &&
                    !_store.state.progressText.contains('Failed') &&
                    !_store.state.progressText.contains('complete');

                if (!isLoading) return const SizedBox.shrink();

                final currentStep = _getCurrentStep(state.progressText);

                return Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.5),
                    child: Center(
                      child: Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 12,
                        child: Container(
                          width: 450,
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      'Executing ledger action...',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                state.progressText,
                                style: const TextStyle(fontSize: 13, color: Colors.indigo, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 24),
                              const Divider(),
                              const SizedBox(height: 16),
                              _SigningStepper(currentStep: currentStep),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _SigningStepper extends StatelessWidget {
  final int currentStep;

  const _SigningStepper({required this.currentStep});

  Widget _buildStep(int stepIndex, String title, bool isLast) {
    final isDone = stepIndex < currentStep;
    final isActive = stepIndex == currentStep;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 22,
              height: 22,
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
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : isActive
                        ? const SizedBox(
                            width: 8,
                            height: 8,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            stepIndex.toString(),
                            style: TextStyle(fontSize: 9, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                          ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 18,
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
                  fontSize: 11,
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
        _buildStep(6, 'Submit fully endorsed and signed transaction', true),
      ],
    );
  }
}
