# mainlayer

[![pub.dev](https://img.shields.io/pub/v/mainlayer.svg)](https://pub.dev/packages/mainlayer)
[![CI](https://github.com/mainlayer/mainlayer-dart/actions/workflows/ci.yml/badge.svg)](https://github.com/mainlayer/mainlayer-dart/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/mainlayer/mainlayer-dart/branch/main/graph/badge.svg)](https://codecov.io/gh/mainlayer/mainlayer-dart)

Official Dart and Flutter SDK for **Mainlayer** — payment infrastructure for apps and AI agents.

Mainlayer lets you monetise any API, tool, or data resource. Your agents can discover paid resources, pay for them, and verify access — all with a few lines of code.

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

## API reference

### `Mainlayer` client

```dart
Mainlayer({required String apiKey, http.Client? client})
```

| Method | Description |
|--------|-------------|
| `getVendor()` | Returns the authenticated vendor's account details. |
| `createResource(request)` | Creates a new payable resource. |
| `listResources()` | Lists all resources belonging to this vendor. |
| `updateResource(id, request)` | Partially updates a resource. |
| `deleteResource(id)` | Permanently deletes a resource. |
| `pay(request)` | Initiates a payment for a resource. |
| `checkEntitlement(resourceId, payerWallet)` | Verifies whether a payer has access to a resource. |
| `discover({query, limit})` | Discovers publicly available resources. |
| `getRevenue()` | Returns aggregated revenue analytics. |
| `close()` | Releases underlying HTTP resources. |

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
