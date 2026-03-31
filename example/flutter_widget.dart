/// Flutter widget example: payment flow UI for Mainlayer resources.
///
/// This file demonstrates a complete Flutter payment flow. It is not
/// runnable as a standalone script — add it to a Flutter project that
/// depends on `package:mainlayer` and `package:flutter`.
library;

// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:mainlayer/mainlayer.dart';

// ---------------------------------------------------------------------------
// App bootstrap
// ---------------------------------------------------------------------------

void main() {
  // Obtain your API key securely — e.g. via --dart-define or a remote config.
  const apiKey = String.fromEnvironment('MAINLAYER_API_KEY');

  runApp(
    MainlayerApp(
      client: Mainlayer(apiKey: apiKey),
    ),
  );
}

class MainlayerApp extends StatelessWidget {
  final Mainlayer client;

  const MainlayerApp({required this.client, super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mainlayer Demo',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: ResourceCatalogPage(client: client),
    );
  }
}

// ---------------------------------------------------------------------------
// Resource catalog page
// ---------------------------------------------------------------------------

class ResourceCatalogPage extends StatefulWidget {
  final Mainlayer client;

  const ResourceCatalogPage({required this.client, super.key});

  @override
  State<ResourceCatalogPage> createState() => _ResourceCatalogPageState();
}

class _ResourceCatalogPageState extends State<ResourceCatalogPage> {
  late Future<List<ResourceResponse>> _resourcesFuture;

  @override
  void initState() {
    super.initState();
    _resourcesFuture = widget.client.discover(limit: 20);
  }

  void _refresh() {
    setState(() {
      _resourcesFuture = widget.client.discover(limit: 20);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mainlayer Catalog'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<ResourceResponse>>(
        future: _resourcesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _ErrorView(
              error: snapshot.error!,
              onRetry: _refresh,
            );
          }

          final resources = snapshot.data ?? [];

          if (resources.isEmpty) {
            return const Center(
              child: Text('No resources available.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: resources.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final resource = resources[index];
              return ResourceCard(
                resource: resource,
                client: widget.client,
              );
            },
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Resource card
// ---------------------------------------------------------------------------

class ResourceCard extends StatelessWidget {
  final ResourceResponse resource;
  final Mainlayer client;

  const ResourceCard({
    required this.resource,
    required this.client,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    resource.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                PriceBadge(priceUsdc: resource.priceUsdc),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              resource.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Billing: ${_pricingLabel(resource.pricingModel)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _openPaymentSheet(context),
                child: const Text('Get Access'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _pricingLabel(PricingModel model) {
    switch (model) {
      case PricingModel.perCall:
        return 'Per call';
      case PricingModel.subscription:
        return 'Subscription';
      case PricingModel.oneTime:
        return 'One-time';
    }
  }

  Future<void> _openPaymentSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => PaymentSheet(
        resource: resource,
        client: client,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Price badge
// ---------------------------------------------------------------------------

class PriceBadge extends StatelessWidget {
  final double priceUsdc;

  const PriceBadge({required this.priceUsdc, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '\$${priceUsdc.toStringAsFixed(2)}',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Payment bottom sheet
// ---------------------------------------------------------------------------

enum _PaymentState { idle, checking, paying, success, error }

class PaymentSheet extends StatefulWidget {
  final ResourceResponse resource;
  final Mainlayer client;

  const PaymentSheet({
    required this.resource,
    required this.client,
    super.key,
  });

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  _PaymentState _state = _PaymentState.idle;
  String? _errorMessage;
  PaymentResponse? _payment;

  // In a real app, obtain the payer wallet from your authentication layer.
  static const _payerWallet = 'wallet_demo_user';

  @override
  void initState() {
    super.initState();
    _checkEntitlement();
  }

  Future<void> _checkEntitlement() async {
    setState(() => _state = _PaymentState.checking);
    try {
      final entitlement = await widget.client.checkEntitlement(
        widget.resource.id,
        _payerWallet,
      );
      if (!mounted) return;
      if (entitlement.entitled) {
        setState(() => _state = _PaymentState.success);
      } else {
        setState(() => _state = _PaymentState.idle);
      }
    } on MainlayerException catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _PaymentState.error;
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _pay() async {
    setState(() => _state = _PaymentState.paying);
    try {
      final payment = await widget.client.pay(
        PayRequest(
          resourceId: widget.resource.id,
          payerWallet: _payerWallet,
          amountUsdc: widget.resource.priceUsdc,
        ),
      );
      if (!mounted) return;
      setState(() {
        _payment = payment;
        _state = payment.isConfirmed
            ? _PaymentState.success
            : _PaymentState.error;
        if (!payment.isConfirmed) {
          _errorMessage = 'Payment status: ${payment.status.name}. '
              'Please try again.';
        }
      });
    } on MainlayerPaymentException catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _PaymentState.error;
        _errorMessage = e.message;
      });
    } on MainlayerException catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _PaymentState.error;
        _errorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.resource.name,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(widget.resource.description),
          const SizedBox(height: 24),
          _buildBody(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_state) {
      case _PaymentState.checking:
        return const Center(
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Checking access...'),
            ],
          ),
        );

      case _PaymentState.paying:
        return const Center(
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Processing payment...'),
            ],
          ),
        );

      case _PaymentState.success:
        return Column(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 48),
            const SizedBox(height: 12),
            Text(
              'Access granted!',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_payment != null) ...[
              const SizedBox(height: 4),
              Text(
                'Payment ID: ${_payment!.id}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        );

      case _PaymentState.error:
        return Column(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'An unexpected error occurred.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _pay,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ],
        );

      case _PaymentState.idle:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SummaryRow(
              label: 'Amount',
              value: '\$${widget.resource.priceUsdc.toStringAsFixed(2)}',
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Billing',
              value: widget.resource.pricingModel.name,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _pay,
              child: Text(
                'Pay \$${widget.resource.priceUsdc.toStringAsFixed(2)}',
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
    }
  }
}

// ---------------------------------------------------------------------------
// Summary row
// ---------------------------------------------------------------------------

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Error view
// ---------------------------------------------------------------------------

class _ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final message = error is MainlayerException
        ? (error as MainlayerException).message
        : error.toString();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
