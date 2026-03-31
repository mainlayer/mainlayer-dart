# mainlayer

[![pub.dev](https://img.shields.io/pub/v/mainlayer.svg)](https://pub.dev/packages/mainlayer)
[![Dart](https://img.shields.io/badge/dart-%3E%3D3.0.0-blue.svg)](https://dart.dev)
[![CI](https://github.com/mainlayer/mainlayer-dart/actions/workflows/ci.yml/badge.svg)](https://github.com/mainlayer/mainlayer-dart/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/mainlayer/mainlayer-dart/branch/main/graph/badge.svg)](https://codecov.io/gh/mainlayer/mainlayer-dart)

Official Dart and Flutter SDK for **Mainlayer** — payment infrastructure for apps and AI agents. Create paid resources, monetize APIs, manage subscriptions, and verify access in real-time.

Mainlayer enables you to monetise any API, tool, or data resource. Your agents can discover paid resources, pay for them, and verify access — all with a few lines of code.

📚 **Full Documentation**: [docs.mainlayer.fr](https://docs.mainlayer.fr)

---

## Installation

```yaml
dependencies:
  mainlayer: ^0.1.0
```

Or from the command line:

```bash
dart pub add mainlayer
```

For Flutter projects:

```bash
flutter pub add mainlayer
```

---

## Quick start

```dart
import 'package:mainlayer/mainlayer.dart';

Future<void> main() async {
  final mainlayer = Mainlayer(apiKey: 'ml_live_your_key');

  // Fetch your vendor profile
  final vendor = await mainlayer.getVendor();
  print('Logged in as: ${vendor.name}');

  // Create a payable resource
  final resource = await mainlayer.createResource(
    const CreateResourceRequest(
      name: 'Image Analysis API',
      description: 'AI-powered image analysis.',
      priceUsdc: 0.05,
      pricingModel: PricingModel.perCall,
    ),
  );
  print('Resource created: ${resource.id}');

  // Discover resources as a buyer
  final results = await mainlayer.discover(query: 'image', limit: 10);
  for (final r in results) {
    print('${r.name} — \$${r.priceUsdc}');
  }

  // Pay for a resource
  final payment = await mainlayer.pay(
    PayRequest(
      resourceId: results.first.id,
      payerWallet: 'wallet_agent_001',
      amountUsdc: results.first.priceUsdc,
    ),
  );
  print('Payment status: ${payment.status.name}');

  // Check entitlement before calling a paid API
  final entitlement = await mainlayer.checkEntitlement(
    results.first.id,
    'wallet_agent_001',
  );
  print('Access granted: ${entitlement.entitled}');

  mainlayer.close();
}
```

---

## Authentication

Generate an API key from the [Mainlayer dashboard](https://mainlayer.fr) and pass it to the constructor.

Never hardcode keys in source code. Use environment variables or a secrets manager:

```dart
final apiKey = Platform.environment['MAINLAYER_API_KEY'] ?? '';
final mainlayer = Mainlayer(apiKey: apiKey);
```

---

## Complete API Reference

### Authentication

Register and log in to obtain an API key for your account.

```dart
// Register a new vendor account
await mainlayer.register(
  email: 'vendor@example.com',
  password: 'secure_password',
);

// Log in and get an access token
final auth = await mainlayer.login(
  email: 'vendor@example.com',
  password: 'secure_password',
);
// Use auth.accessToken as your API key for subsequent calls.
```

### Vendor Profile

```dart
// Get your vendor profile
final vendor = await mainlayer.getVendor();
print('Logged in as: ${vendor.email}');

// Update your vendor profile
final updated = await mainlayer.updateVendor(
  walletAddress: 'new_wallet_address',
);
```

### Resources

Manage your monetizable resources (APIs, files, endpoints, pages).

```dart
// Create a resource
final resource = await mainlayer.createResource(
  const CreateResourceRequest(
    slug: 'my-api',
    type: ResourceType.api,
    priceUsdc: 0.10,
    feeModel: FeeModel.payPerCall,
    description: 'Real-time data API',
    discoverable: true,
  ),
);

// List your resources
final resources = await mainlayer.listResources();

// Get a resource by ID (auth required)
final resource = await mainlayer.getResource('res_123');

// Get public resource info (no auth required)
final publicResource = await mainlayer.getPublicResource('res_123');

// Update a resource
final updated = await mainlayer.updateResource(
  'res_123',
  UpdateResourceRequest(priceUsdc: 0.15),
);

// Activate a resource
final active = await mainlayer.activateResource('res_123');

// Get quota settings
final quota = await mainlayer.getResourceQuota('res_123');

// Update quota
await mainlayer.updateResourceQuota('res_123', 1000);

// Get webhook signing secret
final secret = await mainlayer.getWebhookSecret('res_123');

// Delete a resource
await mainlayer.deleteResource('res_123');
```

### Payments

Process payments and track transaction history.

```dart
// Initiate a payment
final payment = await mainlayer.pay(
  PayRequest(
    resourceId: 'res_123',
    payerWallet: 'wallet_address',
  ),
);
print('Payment status: ${payment.status.name}');

// List all payments
final payments = await mainlayer.listPayments();
```

### Entitlements

Check access rights and permissions in real-time.

```dart
// Check entitlement for a payer
final entitlement = await mainlayer.checkEntitlement(
  'res_123',
  'wallet_address',
);

if (entitlement.entitled) {
  print('Access granted');
  if (entitlement.expiresAt != null) {
    print('Expires at: ${entitlement.expiresAt}');
  }
} else {
  print('Access denied: ${entitlement.reason}');
}
```

### Plans & Subscriptions

Create and manage subscription plans.

```dart
// Create a subscription plan
final plan = await mainlayer.createPlan(
  'res_123',
  CreatePlanRequest(
    name: 'Pro Monthly',
    priceUsdc: 9.99,
    durationSeconds: 30 * 24 * 3600,
  ),
);

// List plans for a resource
final plans = await mainlayer.listPlans('res_123');

// Delete a plan
await mainlayer.deletePlan('res_123', 'plan_456');

// List subscriptions
final subscriptions = await mainlayer.listSubscriptions();

// Approve a subscription
await mainlayer.approveSubscription('sub_123');

// Cancel a subscription
await mainlayer.cancelSubscription('sub_123');
```

### Discovery

Search for public, monetizable resources.

```dart
// Search the public resource catalogue
final results = await mainlayer.discover(
  query: 'weather api',
  type: ResourceType.api,
  feeModel: FeeModel.payPerCall,
  limit: 20,
);

for (final resource in results) {
  print('${resource.slug} — \$${resource.priceUsdc} USDC');
}
```

### Webhooks

Register webhooks to receive real-time notifications.

```dart
// Register a webhook
final webhook = await mainlayer.createWebhook(
  CreateWebhookRequest(
    url: 'https://example.com/webhooks',
    events: ['payment.completed', 'subscription.cancelled'],
    resourceId: 'res_123', // optional: scope to a single resource
  ),
);

// List webhooks
final webhooks = await mainlayer.listWebhooks();

// Delete a webhook
await mainlayer.deleteWebhook('wh_123');
```

### Analytics & Revenue

Track earnings and performance metrics.

```dart
// Get aggregated revenue analytics
final revenue = await mainlayer.getRevenue();
print('Total revenue: \$${revenue.totalUsdc} USDC');
print('Total transactions: ${revenue.totalTransactions}');
```

### `Mainlayer` client methods

| Method | Description |
|--------|-------------|
| `register(email, password)` | Register a new vendor account. |
| `login(email, password)` | Log in and get an access token. |
| `getVendor()` | Get the authenticated vendor's profile. |
| `updateVendor({walletAddress})` | Update vendor profile. |
| `createResource(request)` | Create a new payable resource. |
| `listResources()` | List all resources belonging to this vendor. |
| `getResource(id)` | Get a resource by ID (auth required). |
| `getPublicResource(id)` | Get resource info publicly (no auth). |
| `updateResource(id, request)` | Partially update a resource. |
| `deleteResource(id)` | Permanently delete a resource. |
| `activateResource(id)` | Activate a resource. |
| `getResourceQuota(id)` | Get quota settings for a resource. |
| `updateResourceQuota(id, maxCalls)` | Update resource quota. |
| `getWebhookSecret(id)` | Get webhook signing secret. |
| `pay(request)` | Initiate a payment for a resource. |
| `listPayments()` | List all payments. |
| `checkEntitlement(resourceId, payerWallet)` | Verify access to a resource. |
| `discover({query, type, feeModel, limit})` | Discover public resources. |
| `createPlan(resourceId, request)` | Create a subscription plan. |
| `listPlans(resourceId)` | List plans for a resource. |
| `deletePlan(resourceId, planId)` | Delete a plan. |
| `listSubscriptions()` | List active subscriptions. |
| `approveSubscription(id)` | Approve a subscription. |
| `cancelSubscription(id)` | Cancel a subscription. |
| `createWebhook(request)` | Register a webhook. |
| `listWebhooks()` | List webhooks. |
| `deleteWebhook(id)` | Delete a webhook. |
| `getRevenue()` | Get aggregated revenue analytics. |
| `close()` | Release underlying HTTP resources. |

### Models

#### `CreateResourceRequest`

```dart
CreateResourceRequest({
  required String name,
  required String description,
  required double priceUsdc,
  PricingModel pricingModel = PricingModel.perCall,
  Map<String, dynamic>? metadata,
})
```

#### `PayRequest`

```dart
PayRequest({
  required String resourceId,
  required String payerWallet,
  required double amountUsdc,
})
```

#### `PricingModel`

| Value | Description |
|-------|-------------|
| `PricingModel.perCall` | Charged each time the resource is accessed. |
| `PricingModel.subscription` | Recurring access. |
| `PricingModel.oneTime` | Single purchase. |

#### `PaymentStatus`

| Value | Description |
|-------|-------------|
| `PaymentStatus.pending` | Transaction submitted, awaiting confirmation. |
| `PaymentStatus.confirmed` | Payment confirmed; access granted. |
| `PaymentStatus.failed` | Transaction failed. |
| `PaymentStatus.refunded` | Payment was refunded. |

---

## Error handling

All methods throw subtypes of `MainlayerException`:

| Exception | Trigger |
|-----------|---------|
| `MainlayerAuthException` | Invalid or missing API key (401, 403). |
| `MainlayerNotFoundException` | Resource not found (404). |
| `MainlayerPaymentException` | Payment failure (402). |
| `MainlayerRateLimitException` | Too many requests (429). |
| `MainlayerNetworkException` | Network-level failures. |
| `MainlayerException` | Any other API error. |

```dart
try {
  final payment = await mainlayer.pay(request);
} on MainlayerPaymentException catch (e) {
  print('Payment declined: ${e.message} [${e.errorCode}]');
} on MainlayerAuthException catch (e) {
  print('Auth error: ${e.message}');
} on MainlayerException catch (e) {
  print('API error ${e.statusCode}: ${e.message}');
}
```

---

## Flutter example

Add `mainlayer` to your Flutter project, then embed the payment sheet:

```dart
import 'package:flutter/material.dart';
import 'package:mainlayer/mainlayer.dart';

// Initialise once — e.g. with a Provider or Riverpod
final mainlayer = Mainlayer(apiKey: 'ml_live_your_key');

class BuyButton extends StatelessWidget {
  final ResourceResponse resource;
  const BuyButton({required this.resource, super.key});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: () async {
        final payment = await mainlayer.pay(
          PayRequest(
            resourceId: resource.id,
            payerWallet: 'wallet_current_user',
            amountUsdc: resource.priceUsdc,
          ),
        );
        if (payment.isConfirmed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Access granted!')),
          );
        }
      },
      child: Text('Buy — \$${resource.priceUsdc}'),
    );
  }
}
```

A full ready-to-run Flutter widget with entitlement checking, loading states, and error handling is available in [`example/flutter_widget.dart`](example/flutter_widget.dart).

---

## AI agent integration

Mainlayer is designed for autonomous AI agents. A typical agent workflow:

```dart
// 1. Discover what's available
final tools = await mainlayer.discover(query: 'data extraction');

// 2. Check if already entitled (avoid duplicate payments)
final check = await mainlayer.checkEntitlement(tools.first.id, agentWallet);
if (check.entitled) {
  return callTool(tools.first);
}

// 3. Pay and proceed
final payment = await mainlayer.pay(PayRequest(
  resourceId: tools.first.id,
  payerWallet: agentWallet,
  amountUsdc: tools.first.priceUsdc,
));

if (payment.isConfirmed) {
  return callTool(tools.first);
}
```

---

## Running the examples

```bash
# Vendor workflow (register resources, view revenue)
dart run example/vendor_example.dart

# Buyer workflow (discover, pay, verify access)
dart run example/buyer_example.dart
```

Set the `MAINLAYER_API_KEY` environment variable before running:

```bash
export MAINLAYER_API_KEY=ml_live_your_key
dart run example/vendor_example.dart
```

---

## Development

```bash
# Install dependencies
dart pub get

# Generate mocks for tests
dart run build_runner build --delete-conflicting-outputs

# Run tests
dart test

# Format
dart format .

# Analyse
dart analyze
```

---

## Contributing

Pull requests are welcome. For large changes, please open an issue first.

1. Fork the repository
2. Create a feature branch (`git checkout -b feat/my-feature`)
3. Commit your changes
4. Open a pull request

---

## License

MIT — see [LICENSE](LICENSE) for details.

---

## Links

- Website: [mainlayer.fr](https://mainlayer.fr)
- pub.dev: [pub.dev/packages/mainlayer](https://pub.dev/packages/mainlayer)
- Issues: [github.com/mainlayer/mainlayer-dart/issues](https://github.com/mainlayer/mainlayer-dart/issues)
