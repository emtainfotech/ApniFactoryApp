class ReturnPolicyReason {
  final String code;
  final String label;
  final bool eligible;
  final String responsibility;
  final String description;

  const ReturnPolicyReason({
    required this.code,
    required this.label,
    required this.eligible,
    required this.responsibility,
    required this.description,
  });

  factory ReturnPolicyReason.fromJson(Map<String, dynamic> json) {
    return ReturnPolicyReason(
      code: (json['code'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      eligible: json['eligible'] == true,
      responsibility: (json['responsibility'] ?? 'seller').toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

class ReturnEligibleItem {
  final String itemKey;
  final int orderDetailId;
  final int? productId;
  final int? productAttributesId;
  final String productName;
  final String? productImage;
  final String? hsnCode;
  final String packSize;
  final String color;
  final int purchasedQty;
  final int alreadyReturnedQty;
  final int remainingQty;
  final double unitPrice;
  final double taxRate;
  final double lineTotal;

  const ReturnEligibleItem({
    required this.itemKey,
    required this.orderDetailId,
    this.productId,
    this.productAttributesId,
    required this.productName,
    this.productImage,
    this.hsnCode,
    required this.packSize,
    required this.color,
    required this.purchasedQty,
    required this.alreadyReturnedQty,
    required this.remainingQty,
    required this.unitPrice,
    required this.taxRate,
    required this.lineTotal,
  });

  factory ReturnEligibleItem.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, [int d = 0]) =>
        v is int ? v : (num.tryParse(v?.toString() ?? '')?.toInt() ?? d);
    double toDouble(dynamic v, [double d = 0]) =>
        v is num ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? d);

    return ReturnEligibleItem(
      itemKey: (json['item_key'] ?? '').toString(),
      orderDetailId: toInt(json['order_detail_id']),
      productId: json['product_id'] != null ? toInt(json['product_id']) : null,
      productAttributesId: json['product_attributes_id'] != null
          ? toInt(json['product_attributes_id'])
          : null,
      productName: (json['product_name'] ?? 'Product').toString(),
      productImage: json['product_image']?.toString(),
      hsnCode: json['hsn_code']?.toString(),
      packSize: (json['pack_size'] ?? 'Standard Pack').toString(),
      color: (json['color'] ?? 'Standard').toString(),
      purchasedQty: toInt(json['purchased_qty'], 1),
      alreadyReturnedQty: toInt(json['already_returned_qty']),
      remainingQty: toInt(json['remaining_qty']),
      unitPrice: toDouble(json['unit_price']),
      taxRate: toDouble(json['tax_rate']),
      lineTotal: toDouble(json['line_total']),
    );
  }
}

class ReturnOrderEligibility {
  final int orderId;
  final String orderno;
  final bool eligible;
  final bool delivered;
  final String reason;
  final String orderStatus;
  final int windowDays;
  final int daysRemaining;
  final bool withinWindow;
  final String? deliveredAt;
  final String? returnWindowEndsAt;
  final List<ReturnEligibleItem> items;

  const ReturnOrderEligibility({
    required this.orderId,
    required this.orderno,
    required this.eligible,
    this.delivered = false,
    required this.reason,
    required this.orderStatus,
    required this.windowDays,
    this.daysRemaining = 0,
    required this.withinWindow,
    this.deliveredAt,
    this.returnWindowEndsAt,
    required this.items,
  });

  factory ReturnOrderEligibility.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return ReturnOrderEligibility(
      orderId: num.tryParse(json['order_id']?.toString() ?? '')?.toInt() ?? 0,
      orderno: (json['orderno'] ?? '').toString(),
      eligible: json['eligible'] == true,
      delivered: json['delivered'] == true,
      reason: (json['reason'] ?? '').toString(),
      orderStatus: (json['order_status'] ?? '').toString(),
      windowDays:
          num.tryParse(json['window_days']?.toString() ?? '')?.toInt() ?? 21,
      daysRemaining:
          num.tryParse(json['return_window_days_remaining']?.toString() ?? '')
                  ?.toInt() ??
              0,
      withinWindow: json['within_window'] != false,
      deliveredAt: json['delivered_at']?.toString(),
      returnWindowEndsAt: json['return_window_ends_at']?.toString(),
      items: rawItems
          .whereType<Map>()
          .map((m) => ReturnEligibleItem.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

class ReturnRequestItemModel {
  final int id;
  final String productName;
  final String packSize;
  final String color;
  final int orderedQty;
  final int returnQty;
  final double unitPrice;
  final double lineTotal;

  const ReturnRequestItemModel({
    required this.id,
    required this.productName,
    required this.packSize,
    required this.color,
    required this.orderedQty,
    required this.returnQty,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory ReturnRequestItemModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, [int d = 0]) =>
        v is int ? v : (num.tryParse(v?.toString() ?? '')?.toInt() ?? d);
    double toDouble(dynamic v, [double d = 0]) =>
        v is num ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? d);
    return ReturnRequestItemModel(
      id: toInt(json['id']),
      productName: (json['product_name'] ?? '').toString(),
      packSize: (json['pack_size'] ?? 'Standard Pack').toString(),
      color: (json['color'] ?? 'Standard').toString(),
      orderedQty: toInt(json['ordered_qty'], 1),
      returnQty: toInt(json['return_qty'], 1),
      unitPrice: toDouble(json['unit_price']),
      lineTotal: toDouble(json['line_total']),
    );
  }
}

class ReturnStatusHistoryModel {
  final String? fromStatus;
  final String toStatus;
  final String actorRole;
  final String? actorName;
  final String? remarks;
  final String? createdAt;

  const ReturnStatusHistoryModel({
    this.fromStatus,
    required this.toStatus,
    required this.actorRole,
    this.actorName,
    this.remarks,
    this.createdAt,
  });

  factory ReturnStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    return ReturnStatusHistoryModel(
      fromStatus: json['from_status']?.toString(),
      toStatus: (json['to_status'] ?? '').toString(),
      actorRole: (json['actor_role'] ?? 'system').toString(),
      actorName: json['actor_name']?.toString(),
      remarks: json['remarks']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class ReturnRequestModel {
  final int id;
  final String rmaNumber;
  final int orderId;
  final String orderno;
  final String returnType;
  final String reasonCode;
  final String reasonLabel;
  final String responsibilityType;
  final String status;
  final String? buyerRemarks;
  final String? rejectionReason;
  final String? freightPayer;
  final String? requestedAt;
  final String? returnWindowEndsAt;
  final String? sellerResponseDeadline;
  final int totalReturnQty;
  final double totalReturnAmount;
  final String? batchNumber;
  final String? mfgDate;
  final String? shadeCode;
  final List<ReturnRequestItemModel> items;
  final List<Map<String, dynamic>> evidence;
  final List<Map<String, dynamic>> shipments;
  final Map<String, dynamic>? refund;
  final Map<String, dynamic>? replacement;
  final List<ReturnStatusHistoryModel> statusHistory;

  const ReturnRequestModel({
    required this.id,
    required this.rmaNumber,
    required this.orderId,
    required this.orderno,
    required this.returnType,
    required this.reasonCode,
    required this.reasonLabel,
    required this.responsibilityType,
    required this.status,
    this.buyerRemarks,
    this.rejectionReason,
    this.freightPayer,
    this.requestedAt,
    this.returnWindowEndsAt,
    this.sellerResponseDeadline,
    required this.totalReturnQty,
    required this.totalReturnAmount,
    this.batchNumber,
    this.mfgDate,
    this.shadeCode,
    this.items = const [],
    this.evidence = const [],
    this.shipments = const [],
    this.refund,
    this.replacement,
    this.statusHistory = const [],
  });

  String get formattedStatus => status
      .split('_')
      .map((w) => w.isEmpty ? '' : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');

  factory ReturnRequestModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, [int d = 0]) =>
        v is int ? v : (num.tryParse(v?.toString() ?? '')?.toInt() ?? d);
    double toDouble(dynamic v, [double d = 0]) =>
        v is num ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? d);

    final rawItems = (json['items'] as List?) ?? const [];
    final rawEv = (json['evidence'] as List?) ?? const [];
    final rawSh = (json['shipments'] as List?) ?? const [];
    final rawHist = (json['status_history'] as List?) ?? const [];

    return ReturnRequestModel(
      id: toInt(json['id']),
      rmaNumber: (json['rma_number'] ?? '').toString(),
      orderId: toInt(json['order_id']),
      orderno: (json['orderno'] ?? '').toString(),
      returnType: (json['return_type'] ?? 'refund').toString(),
      reasonCode: (json['reason_code'] ?? '').toString(),
      reasonLabel: (json['reason_label'] ?? '').toString(),
      responsibilityType: (json['responsibility_type'] ?? 'seller').toString(),
      status: (json['status'] ?? 'REQUESTED').toString(),
      buyerRemarks: json['buyer_remarks']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      freightPayer: json['freight_payer']?.toString(),
      requestedAt: json['requested_at']?.toString(),
      returnWindowEndsAt: json['return_window_ends_at']?.toString(),
      sellerResponseDeadline: json['seller_response_deadline']?.toString(),
      totalReturnQty: toInt(json['total_return_qty']),
      totalReturnAmount: toDouble(json['total_return_amount']),
      batchNumber: json['batch_number']?.toString(),
      mfgDate: json['mfg_date']?.toString(),
      shadeCode: json['shade_code']?.toString(),
      items: rawItems
          .whereType<Map>()
          .map((m) =>
              ReturnRequestItemModel.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      evidence: rawEv
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList(),
      shipments: rawSh
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList(),
      refund: json['refund'] is Map
          ? Map<String, dynamic>.from(json['refund'] as Map)
          : null,
      replacement: json['replacement'] is Map
          ? Map<String, dynamic>.from(json['replacement'] as Map)
          : null,
      statusHistory: rawHist
          .whereType<Map>()
          .map((m) =>
              ReturnStatusHistoryModel.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}
