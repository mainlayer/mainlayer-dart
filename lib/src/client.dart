import 'package:http/http.dart' as http;

import 'exceptions.dart';
import 'http_client.dart';
import 'models.dart';

export 'exceptions.dart';
export 'models.dart';

/// The primary entry point for the Mainlayer SDK.
///
/// Create a single instance and reuse it across your application. Call
/// [close] when done to release underlying HTTP resources.
///
/// ```dart
/// final mainlayer = Mainlayer(apiKey: 'ml_live_your_key');
///
/// final vendor = await mainlayer.getVendor();
/// print('Logged in as: ${vendor.name}');
///
/// mainlayer.close();
/// ```
class Mainlayer {
  final MainlayerHttpClient _http;

  /// Creates a [Mainlayer] client.
  ///
  /// [apiKey] is required and must be a valid Mainlayer API key.
  /// An optional [client] can be provided for testing or custom configuration.
  Mainlayer({
    required String apiKey,
    http.Client? client,
  }) : _http = MainlayerHttpClient(apiKey: apiKey, client: client) {
    if (apiKey.isEmpty) {
      throw const MainlayerAuthException(
        message: 'apiKey must not be empty.',
        errorCode: 'invalid_api_key',
      );
    }
  }

  // -------------------------------------------------------------------------
  // Vendor
  // -------------------------------------------------------------------------

  /// Returns the authenticated vendor's account information.
  ///
  /// Throws [MainlayerAuthException] if the API key is invalid.
  Future<VendorResponse> getVendor() async {
    final json = await _http.get('/vendor');
    return VendorResponse.fromJson(json);
  }

  // -------------------------------------------------------------------------
  // Resources
  // -------------------------------------------------------------------------

  /// Creates a new payable resource.
  ///
  /// ```dart
  /// final resource = await mainlayer.createResource(
  ///   CreateResourceRequest(
  ///     name: 'Image Analysis API',
  ///     description: 'Analyse images with AI.',
  ///     priceUsdc: 0.05,
  ///     pricingModel: PricingModel.perCall,
  ///   ),
  /// );
  /// print('Created: ${resource.id}');
  /// ```
  Future<ResourceResponse> createResource(
    CreateResourceRequest request,
  ) async {
    final json = await _http.post('/resources', request.toJson());
    return ResourceResponse.fromJson(json);
  }

  /// Returns all resources belonging to the authenticated vendor.
  Future<List<ResourceResponse>> listResources() async {
    final json = await _http.get('/resources');
    final items = json['data'] as List<dynamic>? ?? [];
    return items
        .map((e) => ResourceResponse.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Updates an existing resource by [id].
  ///
  /// Only fields provided in [request] are updated; omitted fields are
  /// left unchanged.
  Future<ResourceResponse> updateResource(
    String id,
    UpdateResourceRequest request,
  ) async {
    if (id.isEmpty) {
      throw const MainlayerException(
        message: 'Resource id must not be empty.',
        errorCode: 'invalid_id',
      );
    }
    final json = await _http.put('/resources/$id', request.toJson());
    return ResourceResponse.fromJson(json);
  }

  /// Permanently deletes a resource by [id].
  ///
  /// Throws [MainlayerNotFoundException] if the resource does not exist.
  Future<void> deleteResource(String id) async {
    if (id.isEmpty) {
      throw const MainlayerException(
        message: 'Resource id must not be empty.',
        errorCode: 'invalid_id',
      );
    }
    await _http.delete('/resources/$id');
  }

  // -------------------------------------------------------------------------
  // Payments
  // -------------------------------------------------------------------------

  /// Initiates a payment for a resource.
  ///
  /// ```dart
  /// final payment = await mainlayer.pay(
  ///   PayRequest(
  ///     resourceId: 'res_abc123',
  ///     payerWallet: 'wallet_xyz789',
  ///     amountUsdc: 0.05,
  ///   ),
  /// );
  ///
  /// if (payment.isConfirmed) {
  ///   print('Payment confirmed: ${payment.id}');
  /// }
  /// ```
  Future<PaymentResponse> pay(PayRequest request) async {
    final json = await _http.post('/pay', request.toJson());
    return PaymentResponse.fromJson(json);
  }

  // -------------------------------------------------------------------------
  // Entitlements
  // -------------------------------------------------------------------------

  /// Checks whether [payerWallet] is entitled to access [resourceId].
  ///
  /// Returns an [EntitlementResponse] with [EntitlementResponse.entitled] set
  /// to `true` if access should be granted.
  ///
  /// ```dart
  /// final check = await mainlayer.checkEntitlement('res_abc123', 'wallet_xyz');
  /// if (check.entitled) {
  ///   // Grant access
  /// }
  /// ```
  Future<EntitlementResponse> checkEntitlement(
    String resourceId,
    String payerWallet,
  ) async {
    if (resourceId.isEmpty || payerWallet.isEmpty) {
      throw const MainlayerException(
        message: 'resourceId and payerWallet must not be empty.',
        errorCode: 'invalid_params',
      );
    }
    final json = await _http.get('/entitlements/check', {
      'resource_id': resourceId,
      'payer_wallet': payerWallet,
    });
    return EntitlementResponse.fromJson(json);
  }

  // -------------------------------------------------------------------------
  // Discovery
  // -------------------------------------------------------------------------

  /// Discovers publicly available resources in the Mainlayer catalog.
  ///
  /// Optionally filter by [query] text. [limit] defaults to 20.
  ///
  /// ```dart
  /// final results = await mainlayer.discover(query: 'image', limit: 10);
  /// for (final r in results) {
  ///   print('${r.name} — \$${r.priceUsdc}');
  /// }
  /// ```
  Future<List<ResourceResponse>> discover({
    String? query,
    int limit = 20,
  }) async {
    final json = await _http.get('/discover', {
      if (query != null) 'q': query,
      'limit': limit.toString(),
    });
    final items = json['data'] as List<dynamic>? ?? [];
    return items
        .map((e) => ResourceResponse.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // -------------------------------------------------------------------------
  // Analytics
  // -------------------------------------------------------------------------

  /// Returns aggregated revenue analytics for the authenticated vendor.
  Future<RevenueResponse> getRevenue() async {
    final json = await _http.get('/analytics/revenue');
    return RevenueResponse.fromJson(json);
  }

  // -------------------------------------------------------------------------
  // Lifecycle
  // -------------------------------------------------------------------------

  /// Closes the underlying HTTP client and releases resources.
  ///
  /// After calling [close], the [Mainlayer] instance must not be used.
  void close() => _http.close();
}
