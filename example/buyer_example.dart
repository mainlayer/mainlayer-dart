/// Buyer example: discover resources and pay for access.
///
/// Run with:
///   dart run example/buyer_example.dart
library;

import 'package:mainlayer/mainlayer.dart';

Future<void> main() async {
  final apiKey = const String.fromEnvironment(
    'MAINLAYER_API_KEY',
    defaultValue: 'ml_test_your_key_here',
  );

  // In a real agent the wallet ID would come from your identity layer.
  const payerWallet = 'wallet_agent_demo_001';

  final mainlayer = Mainlayer(apiKey: apiKey);

  try {
    // -----------------------------------------------------------------------
    // 1. Discover available resources
    // -----------------------------------------------------------------------
    print('Discovering available resources...');
    final all = await mainlayer.discover(limit: 10);
    print('  Found ${all.length} resources:');
    for (final r in all) {
      print('  - [${r.id}] ${r.name}: ${r.description}');
      print('    Price: \$${r.priceUsdc} (${r.pricingModel.name})');
    }

    if (all.isEmpty) {
      print('  No resources available to purchase.');
      return;
    }

    // -----------------------------------------------------------------------
    // 2. Search for a specific type of resource
    // -----------------------------------------------------------------------
    print('\nSearching for "image" resources...');
    final imageResources = await mainlayer.discover(query: 'image', limit: 5);
    print('  Matched ${imageResources.length} resource(s).');

    // Use the first discovered resource for demonstration.
    final target = all.first;

    // -----------------------------------------------------------------------
    // 3. Check whether the agent is already entitled
    // -----------------------------------------------------------------------
    print('\nChecking entitlement for "${target.name}"...');
    final entitlement = await mainlayer.checkEntitlement(
      target.id,
      payerWallet,
    );

    if (entitlement.entitled) {
      print('  Already entitled — access granted!');
      if (entitlement.expiresAt != null) {
        print('  Access expires at: ${entitlement.expiresAt}');
      }
      return;
    }

    print('  Not yet entitled. Proceeding with payment...');

    // -----------------------------------------------------------------------
    // 4. Pay for the resource
    // -----------------------------------------------------------------------
    print('\nInitiating payment...');
    final payment = await mainlayer.pay(
      PayRequest(
        resourceId: target.id,
        payerWallet: payerWallet,
        amountUsdc: target.priceUsdc,
      ),
    );

    print('  Payment id: ${payment.id}');
    print('  Status: ${payment.status.name}');
    print('  Amount: \$${payment.amountUsdc}');

    if (!payment.isConfirmed) {
      print('  Payment not yet confirmed — retry later.');
      return;
    }

    // -----------------------------------------------------------------------
    // 5. Verify entitlement after payment
    // -----------------------------------------------------------------------
    print('\nVerifying entitlement after payment...');
    final postPayment = await mainlayer.checkEntitlement(
      target.id,
      payerWallet,
    );

    if (postPayment.entitled) {
      print('  Access confirmed! The agent may now use "${target.name}".');
    } else {
      print('  Entitlement not yet active. Reason: ${postPayment.reason}');
    }
  } on MainlayerPaymentException catch (e) {
    print('Payment failed: $e');
  } on MainlayerAuthException catch (e) {
    print('Authentication failed: $e');
  } on MainlayerException catch (e) {
    print('Mainlayer error: $e');
  } finally {
    mainlayer.close();
  }
}
