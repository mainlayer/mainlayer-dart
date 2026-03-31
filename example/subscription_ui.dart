import 'package:flutter/material.dart';
import 'package:mainlayer/mainlayer.dart';

/// Complete subscription UI example with subscription plan selection,
/// payment processing, and status tracking.
class SubscriptionUiExample extends StatefulWidget {
  final String apiKey;
  final String resourceId;

  const SubscriptionUiExample({
    required this.apiKey,
    required this.resourceId,
    super.key,
  });

  @override
  State<SubscriptionUiExample> createState() => _SubscriptionUiExampleState();
}

class _SubscriptionUiExampleState extends State<SubscriptionUiExample> {
  late final Mainlayer mainlayer;
  List<Plan> plans = [];
  bool isLoading = true;
  String? error;
  Plan? selectedPlan;

  @override
  void initState() {
    super.initState();
    mainlayer = Mainlayer(apiKey: widget.apiKey);
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    try {
      final loadedPlans = await mainlayer.listPlans(widget.resourceId);
      setState(() {
        plans = loadedPlans;
        selectedPlan = plans.isNotEmpty ? plans.first : null;
        isLoading = false;
      });
    } on MainlayerException catch (e) {
      setState(() {
        error = e.message;
        isLoading = false;
      });
    }
  }

  Future<void> _subscribe(String payerWallet) async {
    if (selectedPlan == null) return;

    setState(() => isLoading = true);

    try {
      final payment = await mainlayer.pay(
        PayRequest(
          resourceId: widget.resourceId,
          payerWallet: payerWallet,
          planId: selectedPlan!.id,
        ),
      );

      if (!mounted) return;

      if (payment.isConfirmed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Subscription confirmed!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment pending: ${payment.status.name}'),
            backgroundColor: Colors.orange,
          ),
        );
      }

      setState(() => isLoading = false);
    } on MainlayerPaymentException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment failed: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => isLoading = false);
    } on MainlayerException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    mainlayer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Subscription Plans')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Failed to load plans',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(error!),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadPlans,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (plans.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Subscription Plans')),
        body: const Center(
          child: Text('No subscription plans available'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose a Plan'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...plans.map((plan) => _PlanCard(
                    plan: plan,
                    isSelected: selectedPlan?.id == plan.id,
                    onTap: () => setState(() => selectedPlan = plan),
                  )),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: selectedPlan == null
                    ? null
                    : () => _subscribe('wallet_user_address'),
                icon: const Icon(Icons.payment),
                label: Text(
                  'Subscribe — \$${selectedPlan?.priceUsdc.toStringAsFixed(2)} USDC',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Plan plan;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  String _formatDuration(int seconds) {
    final days = seconds ~/ (24 * 3600);
    if (days >= 365) {
      return '${(days / 365).toStringAsFixed(1)} years';
    } else if (days >= 30) {
      return '${(days / 30).toStringAsFixed(1)} months';
    } else if (days >= 7) {
      return '${(days / 7).toStringAsFixed(1)} weeks';
    } else {
      return '$days days';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Colors.blue : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Access for ${_formatDuration(plan.durationSeconds)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$${plan.priceUsdc.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        'USDC',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
              if (isSelected) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check, size: 16, color: Colors.blue),
                      SizedBox(width: 4),
                      Text('Selected', style: TextStyle(color: Colors.blue)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Example app demonstrating the SubscriptionUiExample widget.
void main() {
  const apiKey = 'ml_live_your_api_key'; // Set your API key here
  const resourceId = 'res_123'; // Set your resource ID here

  runApp(
    MaterialApp(
      title: 'Mainlayer Subscription Example',
      theme: ThemeData(useMaterial3: true),
      home: SubscriptionUiExample(
        apiKey: apiKey,
        resourceId: resourceId,
      ),
    ),
  );
}
