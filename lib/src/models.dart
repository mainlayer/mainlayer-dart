/// Data models for the Mainlayer API.

// ---------------------------------------------------------------------------
// Vendor
// ---------------------------------------------------------------------------

/// Information about the authenticated vendor account.
class VendorResponse {
  final String id;
  final String name;
  final String email;
  final String? website;
  final DateTime createdAt;

  const VendorResponse({
    required this.id,
    required this.name,
    required this.email,
    this.website,
    required this.createdAt,
  });

  factory VendorResponse.fromJson(Map<String, dynamic> json) {
    return VendorResponse(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      website: json['website'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        if (website != null) 'website': website,
        'created_at': createdAt.toIso8601String(),
      };

  @override
  String toString() => 'VendorResponse(id: $id, name: $name)';
}

// ---------------------------------------------------------------------------
// Resources
// ---------------------------------------------------------------------------

/// Pricing model for a resource.
enum PricingModel {
  perCall,
  subscription,
  oneTime,
}

/// A payable resource registered in the Mainlayer catalog.
class ResourceResponse {
  final String id;
  final String name;
  final String description;
  final double priceUsdc;
  final PricingModel pricingModel;
  final String vendorId;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ResourceResponse({
    required this.id,
    required this.name,
    required this.description,
    required this.priceUsdc,
    required this.pricingModel,
    required this.vendorId,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ResourceResponse.fromJson(Map<String, dynamic> json) {
    return ResourceResponse(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      priceUsdc: (json['price_usdc'] as num).toDouble(),
      pricingModel: _parsePricingModel(json['pricing_model'] as String),
      vendorId: json['vendor_id'] as String,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price_usdc': priceUsdc,
        'pricing_model': _pricingModelToString(pricingModel),
        'vendor_id': vendorId,
        if (metadata != null) 'metadata': metadata,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  static PricingModel _parsePricingModel(String value) {
    switch (value) {
      case 'per_call':
        return PricingModel.perCall;
      case 'subscription':
        return PricingModel.subscription;
      case 'one_time':
        return PricingModel.oneTime;
      default:
        return PricingModel.perCall;
    }
  }

  static String _pricingModelToString(PricingModel model) {
    switch (model) {
      case PricingModel.perCall:
        return 'per_call';
      case PricingModel.subscription:
        return 'subscription';
      case PricingModel.oneTime:
        return 'one_time';
    }
  }

  @override
  String toString() =>
      'ResourceResponse(id: $id, name: $name, price: \$$priceUsdc)';
}

/// Request body for creating a new resource.
class CreateResourceRequest {
  final String name;
  final String description;
  final double priceUsdc;
  final PricingModel pricingModel;
  final Map<String, dynamic>? metadata;

  const CreateResourceRequest({
    required this.name,
    required this.description,
    required this.priceUsdc,
    this.pricingModel = PricingModel.perCall,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'price_usdc': priceUsdc,
        'pricing_model': _pricingModelToString(pricingModel),
        if (metadata != null) 'metadata': metadata,
      };

  static String _pricingModelToString(PricingModel model) {
    switch (model) {
      case PricingModel.perCall:
        return 'per_call';
      case PricingModel.subscription:
        return 'subscription';
      case PricingModel.oneTime:
        return 'one_time';
    }
  }
}

/// Request body for updating an existing resource.
class UpdateResourceRequest {
  final String? name;
  final String? description;
  final double? priceUsdc;
  final PricingModel? pricingModel;
  final Map<String, dynamic>? metadata;

  const UpdateResourceRequest({
    this.name,
    this.description,
    this.priceUsdc,
    this.pricingModel,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (name != null) map['name'] = name;
    if (description != null) map['description'] = description;
    if (priceUsdc != null) map['price_usdc'] = priceUsdc;
    if (pricingModel != null) {
      map['pricing_model'] = _pricingModelToString(pricingModel!);
    }
    if (metadata != null) map['metadata'] = metadata;
    return map;
  }

  static String _pricingModelToString(PricingModel model) {
    switch (model) {
      case PricingModel.perCall:
        return 'per_call';
      case PricingModel.subscription:
        return 'subscription';
      case PricingModel.oneTime:
        return 'one_time';
    }
  }
}

// ---------------------------------------------------------------------------
// Payments
// ---------------------------------------------------------------------------

/// Request body for initiating a payment.
class PayRequest {
  final String resourceId;
  final String payerWallet;
  final double amountUsdc;

  const PayRequest({
    required this.resourceId,
    required this.payerWallet,
    required this.amountUsdc,
  });

  Map<String, dynamic> toJson() => {
        'resource_id': resourceId,
        'payer_wallet': payerWallet,
        'amount_usdc': amountUsdc,
      };
}

/// Status of a payment transaction.
enum PaymentStatus {
  pending,
  confirmed,
  failed,
  refunded,
}

/// Result of a payment operation.
class PaymentResponse {
  final String id;
  final String resourceId;
  final String payerWallet;
  final double amountUsdc;
  final PaymentStatus status;
  final DateTime createdAt;

  const PaymentResponse({
    required this.id,
    required this.resourceId,
    required this.payerWallet,
    required this.amountUsdc,
    required this.status,
    required this.createdAt,
  });

  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    return PaymentResponse(
      id: json['id'] as String,
      resourceId: json['resource_id'] as String,
      payerWallet: json['payer_wallet'] as String,
      amountUsdc: (json['amount_usdc'] as num).toDouble(),
      status: _parseStatus(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'resource_id': resourceId,
        'payer_wallet': payerWallet,
        'amount_usdc': amountUsdc,
        'status': _statusToString(status),
        'created_at': createdAt.toIso8601String(),
      };

  static PaymentStatus _parseStatus(String value) {
    switch (value) {
      case 'pending':
        return PaymentStatus.pending;
      case 'confirmed':
        return PaymentStatus.confirmed;
      case 'failed':
        return PaymentStatus.failed;
      case 'refunded':
        return PaymentStatus.refunded;
      default:
        return PaymentStatus.pending;
    }
  }

  static String _statusToString(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.pending:
        return 'pending';
      case PaymentStatus.confirmed:
        return 'confirmed';
      case PaymentStatus.failed:
        return 'failed';
      case PaymentStatus.refunded:
        return 'refunded';
    }
  }

  bool get isConfirmed => status == PaymentStatus.confirmed;

  @override
  String toString() =>
      'PaymentResponse(id: $id, status: $status, amount: \$$amountUsdc)';
}

// ---------------------------------------------------------------------------
// Entitlements
// ---------------------------------------------------------------------------

/// Result of an entitlement check.
class EntitlementResponse {
  final String resourceId;
  final String payerWallet;
  final bool entitled;
  final DateTime? expiresAt;
  final String? reason;

  const EntitlementResponse({
    required this.resourceId,
    required this.payerWallet,
    required this.entitled,
    this.expiresAt,
    this.reason,
  });

  factory EntitlementResponse.fromJson(Map<String, dynamic> json) {
    return EntitlementResponse(
      resourceId: json['resource_id'] as String,
      payerWallet: json['payer_wallet'] as String,
      entitled: json['entitled'] as bool,
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      reason: json['reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'resource_id': resourceId,
        'payer_wallet': payerWallet,
        'entitled': entitled,
        if (expiresAt != null) 'expires_at': expiresAt!.toIso8601String(),
        if (reason != null) 'reason': reason,
      };

  @override
  String toString() =>
      'EntitlementResponse(resourceId: $resourceId, entitled: $entitled)';
}

// ---------------------------------------------------------------------------
// Analytics
// ---------------------------------------------------------------------------

/// Revenue breakdown for a time period.
class RevenuePeriod {
  final String period;
  final double totalUsdc;
  final int transactionCount;

  const RevenuePeriod({
    required this.period,
    required this.totalUsdc,
    required this.transactionCount,
  });

  factory RevenuePeriod.fromJson(Map<String, dynamic> json) {
    return RevenuePeriod(
      period: json['period'] as String,
      totalUsdc: (json['total_usdc'] as num).toDouble(),
      transactionCount: json['transaction_count'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'period': period,
        'total_usdc': totalUsdc,
        'transaction_count': transactionCount,
      };
}

/// Aggregated revenue analytics for the vendor.
class RevenueResponse {
  final double totalUsdc;
  final int totalTransactions;
  final List<RevenuePeriod> breakdown;
  final double averageTransactionUsdc;

  const RevenueResponse({
    required this.totalUsdc,
    required this.totalTransactions,
    required this.breakdown,
    required this.averageTransactionUsdc,
  });

  factory RevenueResponse.fromJson(Map<String, dynamic> json) {
    final breakdownJson = json['breakdown'] as List<dynamic>? ?? [];
    return RevenueResponse(
      totalUsdc: (json['total_usdc'] as num).toDouble(),
      totalTransactions: json['total_transactions'] as int,
      breakdown: breakdownJson
          .map((e) => RevenuePeriod.fromJson(e as Map<String, dynamic>))
          .toList(),
      averageTransactionUsdc:
          (json['average_transaction_usdc'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'total_usdc': totalUsdc,
        'total_transactions': totalTransactions,
        'breakdown': breakdown.map((e) => e.toJson()).toList(),
        'average_transaction_usdc': averageTransactionUsdc,
      };

  @override
  String toString() =>
      'RevenueResponse(totalUsdc: \$$totalUsdc, transactions: $totalTransactions)';
}
