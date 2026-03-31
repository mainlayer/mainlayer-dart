import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mainlayer/mainlayer.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:test/test.dart';

import 'client_test.mocks.dart';

@GenerateMocks([http.Client])
void main() {
  late MockClient mockClient;
  late Mainlayer client;

  const apiKey = 'ml_test_abc123';
  const baseUrl = 'https://api.mainlayer.xyz';

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  http.Response jsonResponse(Object body, {int statusCode = 200}) {
    return http.Response(jsonEncode(body), statusCode, headers: {
      'content-type': 'application/json',
    });
  }

  http.Response errorResponse(
    String message, {
    int statusCode = 400,
    String? code,
  }) {
    final body = <String, dynamic>{'message': message};
    if (code != null) body['code'] = code;
    return http.Response(jsonEncode(body), statusCode, headers: {
      'content-type': 'application/json',
    });
  }

  final vendorJson = {
    'id': 'vendor_1',
    'name': 'Acme Corp',
    'email': 'admin@acme.com',
    'website': 'https://acme.com',
    'created_at': '2024-01-01T00:00:00.000Z',
  };

  final resourceJson = {
    'id': 'res_1',
    'name': 'Image API',
    'description': 'AI image analysis',
    'price_usdc': 0.05,
    'pricing_model': 'per_call',
    'vendor_id': 'vendor_1',
    'metadata': null,
    'created_at': '2024-01-01T00:00:00.000Z',
    'updated_at': '2024-01-01T00:00:00.000Z',
  };

  final paymentJson = {
    'id': 'pay_1',
    'resource_id': 'res_1',
    'payer_wallet': 'wallet_xyz',
    'amount_usdc': 0.05,
    'status': 'confirmed',
    'created_at': '2024-01-01T00:00:00.000Z',
  };

  final entitlementJson = {
    'resource_id': 'res_1',
    'payer_wallet': 'wallet_xyz',
    'entitled': true,
    'expires_at': null,
    'reason': null,
  };

  final revenueJson = {
    'total_usdc': 150.75,
    'total_transactions': 42,
    'average_transaction_usdc': 3.59,
    'breakdown': [
      {
        'period': '2024-01',
        'total_usdc': 75.0,
        'transaction_count': 21,
      },
      {
        'period': '2024-02',
        'total_usdc': 75.75,
        'transaction_count': 21,
      },
    ],
  };

  setUp(() {
    mockClient = MockClient();
    client = Mainlayer(apiKey: apiKey, client: mockClient);
  });

  tearDown(() {
    client.close();
  });

  // ---------------------------------------------------------------------------
  // Constructor
  // ---------------------------------------------------------------------------

  group('Constructor', () {
    test('throws MainlayerAuthException when apiKey is empty', () {
      expect(
        () => Mainlayer(apiKey: '', client: mockClient),
        throwsA(isA<MainlayerAuthException>()),
      );
    });

    test('creates client successfully with valid apiKey', () {
      expect(() => Mainlayer(apiKey: apiKey, client: mockClient), returnsNormally);
    });
  });

  // ---------------------------------------------------------------------------
  // getVendor
  // ---------------------------------------------------------------------------

  group('getVendor', () {
    test('returns VendorResponse on success', () async {
      when(mockClient.get(
        Uri.parse('$baseUrl/vendor'),
        headers: anyNamed('headers'),
      )).thenAnswer((_) async => jsonResponse(vendorJson));

      final result = await client.getVendor();

      expect(result.id, 'vendor_1');
      expect(result.name, 'Acme Corp');
      expect(result.email, 'admin@acme.com');
      expect(result.website, 'https://acme.com');
    });

    test('throws MainlayerAuthException on 401', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => errorResponse('Unauthorized', statusCode: 401));

      await expectLater(client.getVendor(), throwsA(isA<MainlayerAuthException>()));
    });

    test('throws MainlayerAuthException on 403', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => errorResponse('Forbidden', statusCode: 403));

      await expectLater(client.getVendor(), throwsA(isA<MainlayerAuthException>()));
    });

    test('sends Authorization header', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse(vendorJson));

      await client.getVendor();

      final captured = verify(
        mockClient.get(any, headers: captureAnyNamed('headers')),
      ).captured.single as Map<String, String>;

      expect(captured['Authorization'], 'Bearer $apiKey');
    });
  });

  // ---------------------------------------------------------------------------
  // createResource
  // ---------------------------------------------------------------------------

  group('createResource', () {
    test('returns ResourceResponse on success', () async {
      when(mockClient.post(
        Uri.parse('$baseUrl/resources'),
        headers: anyNamed('headers'),
        body: anyNamed('body'),
      )).thenAnswer((_) async => jsonResponse(resourceJson));

      final result = await client.createResource(
        const CreateResourceRequest(
          name: 'Image API',
          description: 'AI image analysis',
          priceUsdc: 0.05,
        ),
      );

      expect(result.id, 'res_1');
      expect(result.name, 'Image API');
      expect(result.priceUsdc, 0.05);
      expect(result.pricingModel, PricingModel.perCall);
    });

    test('serialises request body correctly', () async {
      when(mockClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
          .thenAnswer((_) async => jsonResponse(resourceJson));

      await client.createResource(
        const CreateResourceRequest(
          name: 'Test',
          description: 'Desc',
          priceUsdc: 1.0,
          pricingModel: PricingModel.subscription,
        ),
      );

      final capturedBody = verify(
        mockClient.post(any, headers: anyNamed('headers'), body: captureAnyNamed('body')),
      ).captured.single as String;

      final decoded = jsonDecode(capturedBody) as Map<String, dynamic>;
      expect(decoded['name'], 'Test');
      expect(decoded['pricing_model'], 'subscription');
    });
  });

  // ---------------------------------------------------------------------------
  // listResources
  // ---------------------------------------------------------------------------

  group('listResources', () {
    test('returns list of ResourceResponse on success', () async {
      when(mockClient.get(any, headers: anyNamed('headers'))).thenAnswer(
        (_) async => jsonResponse({'data': [resourceJson]}),
      );

      final results = await client.listResources();

      expect(results, hasLength(1));
      expect(results.first.id, 'res_1');
    });

    test('returns empty list when data is empty', () async {
      when(mockClient.get(any, headers: anyNamed('headers'))).thenAnswer(
        (_) async => jsonResponse({'data': []}),
      );

      final results = await client.listResources();
      expect(results, isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // updateResource
  // ---------------------------------------------------------------------------

  group('updateResource', () {
    test('returns updated ResourceResponse', () async {
      final updated = Map<String, dynamic>.from(resourceJson)
        ..['name'] = 'Updated API';

      when(mockClient.put(any, headers: anyNamed('headers'), body: anyNamed('body')))
          .thenAnswer((_) async => jsonResponse(updated));

      final result = await client.updateResource(
        'res_1',
        const UpdateResourceRequest(name: 'Updated API'),
      );

      expect(result.name, 'Updated API');
    });

    test('throws MainlayerException when id is empty', () async {
      await expectLater(
        client.updateResource('', const UpdateResourceRequest()),
        throwsA(isA<MainlayerException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // deleteResource
  // ---------------------------------------------------------------------------

  group('deleteResource', () {
    test('completes without error on success', () async {
      when(mockClient.delete(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => http.Response('', 204));

      await expectLater(client.deleteResource('res_1'), completes);
    });

    test('throws MainlayerNotFoundException on 404', () async {
      when(mockClient.delete(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => errorResponse('Not found', statusCode: 404));

      await expectLater(
        client.deleteResource('res_missing'),
        throwsA(isA<MainlayerNotFoundException>()),
      );
    });

    test('throws MainlayerException when id is empty', () async {
      await expectLater(
        client.deleteResource(''),
        throwsA(isA<MainlayerException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // pay
  // ---------------------------------------------------------------------------

  group('pay', () {
    test('returns confirmed PaymentResponse', () async {
      when(mockClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
          .thenAnswer((_) async => jsonResponse(paymentJson));

      final result = await client.pay(
        const PayRequest(
          resourceId: 'res_1',
          payerWallet: 'wallet_xyz',
          amountUsdc: 0.05,
        ),
      );

      expect(result.id, 'pay_1');
      expect(result.status, PaymentStatus.confirmed);
      expect(result.isConfirmed, isTrue);
    });

    test('throws MainlayerPaymentException on 402', () async {
      when(mockClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
          .thenAnswer((_) async => errorResponse('Payment failed', statusCode: 402));

      await expectLater(
        client.pay(const PayRequest(
          resourceId: 'res_1',
          payerWallet: 'wallet_xyz',
          amountUsdc: 0.05,
        )),
        throwsA(isA<MainlayerPaymentException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // checkEntitlement
  // ---------------------------------------------------------------------------

  group('checkEntitlement', () {
    test('returns entitled EntitlementResponse', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse(entitlementJson));

      final result = await client.checkEntitlement('res_1', 'wallet_xyz');

      expect(result.entitled, isTrue);
      expect(result.resourceId, 'res_1');
    });

    test('returns not-entitled response correctly', () async {
      final notEntitled = Map<String, dynamic>.from(entitlementJson)
        ..['entitled'] = false
        ..['reason'] = 'no_payment';

      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse(notEntitled));

      final result = await client.checkEntitlement('res_1', 'wallet_xyz');
      expect(result.entitled, isFalse);
      expect(result.reason, 'no_payment');
    });

    test('throws MainlayerException when resourceId is empty', () async {
      await expectLater(
        client.checkEntitlement('', 'wallet_xyz'),
        throwsA(isA<MainlayerException>()),
      );
    });

    test('throws MainlayerException when payerWallet is empty', () async {
      await expectLater(
        client.checkEntitlement('res_1', ''),
        throwsA(isA<MainlayerException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // discover
  // ---------------------------------------------------------------------------

  group('discover', () {
    test('returns list of ResourceResponse', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse({'data': [resourceJson]}));

      final results = await client.discover();
      expect(results, hasLength(1));
    });

    test('includes query parameter when provided', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse({'data': []}));

      await client.discover(query: 'image', limit: 5);

      final capturedUri = verify(
        mockClient.get(captureAny, headers: anyNamed('headers')),
      ).captured.single as Uri;

      expect(capturedUri.queryParameters['q'], 'image');
      expect(capturedUri.queryParameters['limit'], '5');
    });

    test('uses default limit of 20', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse({'data': []}));

      await client.discover();

      final capturedUri = verify(
        mockClient.get(captureAny, headers: anyNamed('headers')),
      ).captured.single as Uri;

      expect(capturedUri.queryParameters['limit'], '20');
    });
  });

  // ---------------------------------------------------------------------------
  // getRevenue
  // ---------------------------------------------------------------------------

  group('getRevenue', () {
    test('returns RevenueResponse with breakdown', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => jsonResponse(revenueJson));

      final result = await client.getRevenue();

      expect(result.totalUsdc, 150.75);
      expect(result.totalTransactions, 42);
      expect(result.breakdown, hasLength(2));
      expect(result.breakdown.first.period, '2024-01');
    });

    test('throws MainlayerRateLimitException on 429', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => errorResponse('Rate limit exceeded', statusCode: 429));

      await expectLater(
        client.getRevenue(),
        throwsA(isA<MainlayerRateLimitException>()),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Error handling
  // ---------------------------------------------------------------------------

  group('Error handling', () {
    test('throws MainlayerException on 500', () async {
      when(mockClient.get(any, headers: anyNamed('headers')))
          .thenAnswer((_) async => errorResponse('Internal server error', statusCode: 500));

      await expectLater(
        client.getVendor(),
        throwsA(isA<MainlayerException>()),
      );
    });

    test('MainlayerException toString includes statusCode', () {
      const ex = MainlayerException(
        message: 'Bad request',
        statusCode: 400,
        errorCode: 'bad_request',
      );
      expect(ex.toString(), contains('400'));
      expect(ex.toString(), contains('bad_request'));
    });

    test('extracts errorCode from API response', () async {
      when(mockClient.get(any, headers: anyNamed('headers'))).thenAnswer(
        (_) async => http.Response(
          jsonEncode({'message': 'Not found', 'code': 'resource_not_found'}),
          404,
        ),
      );

      try {
        await client.getVendor();
        fail('Expected exception');
      } on MainlayerNotFoundException catch (e) {
        expect(e.errorCode, 'resource_not_found');
        expect(e.statusCode, 404);
      }
    });
  });
}
