/// Official Dart/Flutter SDK for Mainlayer — payment infrastructure for apps
/// and AI agents.
///
/// Example usage:
/// ```dart
/// import 'package:mainlayer/mainlayer.dart';
///
/// final client = Mainlayer(apiKey: 'your_api_key');
///
/// // List available resources
/// final resources = await client.listResources();
///
/// // Pay for a resource
/// final payment = await client.pay(PayRequest(
///   resourceId: 'res_abc123',
///   payerWallet: 'wallet_xyz',
///   amountUsdc: 9.99,
/// ));
///
/// client.close();
/// ```
library mainlayer;

export 'src/client.dart';
export 'src/exceptions.dart';
export 'src/models.dart';
