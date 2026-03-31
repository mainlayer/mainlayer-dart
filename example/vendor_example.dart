/// Vendor example: register a resource and check revenue.
///
/// Run with:
///   dart run example/vendor_example.dart
library;

import 'package:mainlayer/mainlayer.dart';

Future<void> main() async {
  // Load your API key from an environment variable in production.
  final apiKey = const String.fromEnvironment(
    'MAINLAYER_API_KEY',
    defaultValue: 'ml_test_your_key_here',
  );

  final mainlayer = Mainlayer(apiKey: apiKey);

  try {
    // -----------------------------------------------------------------------
    // 1. Fetch vendor account details
    // -----------------------------------------------------------------------
    print('Fetching vendor account...');
    final vendor = await mainlayer.getVendor();
    print('  Logged in as: ${vendor.name} (${vendor.email})');

    // -----------------------------------------------------------------------
    // 2. Create a payable resource
    // -----------------------------------------------------------------------
    print('\nCreating a resource...');
    final resource = await mainlayer.createResource(
      const CreateResourceRequest(
        name: 'Image Analysis API',
        description:
            'Submit an image URL and receive structured AI analysis results.',
        priceUsdc: 0.05,
        pricingModel: PricingModel.perCall,
        metadata: {
          'category': 'vision',
          'version': '1.0',
        },
      ),
    );
    print('  Created resource: ${resource.id}');
    print('  Name: ${resource.name}');
    print('  Price: \$${resource.priceUsdc} per call');

    // -----------------------------------------------------------------------
    // 3. List all vendor resources
    // -----------------------------------------------------------------------
    print('\nListing all resources...');
    final resources = await mainlayer.listResources();
    print('  Total resources: ${resources.length}');
    for (final r in resources) {
      print('  - [${r.id}] ${r.name} @ \$${r.priceUsdc}');
    }

    // -----------------------------------------------------------------------
    // 4. Update the resource price
    // -----------------------------------------------------------------------
    print('\nUpdating resource price...');
    final updated = await mainlayer.updateResource(
      resource.id,
      const UpdateResourceRequest(priceUsdc: 0.10),
    );
    print('  New price: \$${updated.priceUsdc}');

    // -----------------------------------------------------------------------
    // 5. View revenue analytics
    // -----------------------------------------------------------------------
    print('\nFetching revenue analytics...');
    final revenue = await mainlayer.getRevenue();
    print('  Total revenue: \$${revenue.totalUsdc}');
    print('  Total transactions: ${revenue.totalTransactions}');
    print(
      '  Average transaction: \$${revenue.averageTransactionUsdc.toStringAsFixed(2)}',
    );

    if (revenue.breakdown.isNotEmpty) {
      print('  Breakdown:');
      for (final period in revenue.breakdown) {
        print(
          '    ${period.period}: \$${period.totalUsdc} '
          '(${period.transactionCount} txns)',
        );
      }
    }

    // -----------------------------------------------------------------------
    // 6. Clean up — delete the test resource
    // -----------------------------------------------------------------------
    print('\nDeleting test resource...');
    await mainlayer.deleteResource(resource.id);
    print('  Resource ${resource.id} deleted.');
  } on MainlayerAuthException catch (e) {
    print('Authentication failed: $e');
    print('Check your MAINLAYER_API_KEY environment variable.');
  } on MainlayerException catch (e) {
    print('Mainlayer error: $e');
  } finally {
    mainlayer.close();
  }
}
