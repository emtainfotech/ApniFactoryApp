class CancelReasonOption {
  final String code;
  final String label;
  final bool requiresOtherText;

  const CancelReasonOption({
    required this.code,
    required this.label,
    this.requiresOtherText = false,
  });

  factory CancelReasonOption.fromJson(Map<String, dynamic> json) {
    final code = (json['code'] ?? '').toString();
    return CancelReasonOption(
      code: code,
      label: (json['label'] ?? code).toString(),
      requiresOtherText:
          json['requires_other_text'] == true || code.toLowerCase() == 'other',
    );
  }

  static const List<CancelReasonOption> defaultReasons = [
    CancelReasonOption(
      code: 'ordered_by_mistake',
      label: 'Ordered by mistake / duplicate order',
    ),
    CancelReasonOption(
      code: 'wrong_item_or_size',
      label: 'Wrong product, shade, or pack size selected',
    ),
    CancelReasonOption(
      code: 'found_better_price',
      label: 'Found a better price / changed mind',
    ),
    CancelReasonOption(
      code: 'dispatch_delay',
      label: 'Need urgent delivery / delayed dispatch',
    ),
    CancelReasonOption(
      code: 'wrong_address_gst',
      label: 'Wrong delivery address or GST details',
    ),
    CancelReasonOption(
      code: 'quantity_or_payment',
      label: 'Need to change quantity or payment method',
    ),
    CancelReasonOption(
      code: 'other',
      label: 'Other reason',
      requiresOtherText: true,
    ),
  ];
}

class OrderCancelWindow {
  final int windowHours;
  final bool eligible;
  final bool isCancelled;
  final bool isDispatched;
  final bool isDelivered;
  final bool withinWindow;
  final String? expiresAt;
  final int secondsRemaining;
  final String reason;
  final List<CancelReasonOption> commonReasons;

  const OrderCancelWindow({
    required this.windowHours,
    required this.eligible,
    required this.isCancelled,
    required this.isDispatched,
    required this.isDelivered,
    required this.withinWindow,
    this.expiresAt,
    required this.secondsRemaining,
    required this.reason,
    required this.commonReasons,
  });

  factory OrderCancelWindow.fromJson(Map<String, dynamic> json) {
    final rawReasons = (json['common_reasons'] as List?) ?? const [];
    final reasons = rawReasons
        .whereType<Map>()
        .map((m) => CancelReasonOption.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    return OrderCancelWindow(
      windowHours:
          num.tryParse(json['window_hours']?.toString() ?? '')?.toInt() ?? 24,
      eligible: json['eligible'] == true,
      isCancelled: json['is_cancelled'] == true,
      isDispatched: json['is_dispatched'] == true,
      isDelivered: json['is_delivered'] == true,
      withinWindow: json['within_window'] == true,
      expiresAt: json['expires_at']?.toString(),
      secondsRemaining:
          num.tryParse(json['seconds_remaining']?.toString() ?? '')?.toInt() ??
              0,
      reason: (json['reason'] ?? '').toString(),
      commonReasons:
          reasons.isNotEmpty ? reasons : CancelReasonOption.defaultReasons,
    );
  }

  /// Resolves from server JSON if provided; otherwise computes cleanly from order timestamps & status list.
  static OrderCancelWindow fromApiOrFallback({
    Map<String, dynamic>? raw,
    String? createdAt,
    Iterable<String> statuses = const [],
  }) {
    if (raw != null && raw.containsKey('eligible')) {
      return OrderCancelWindow.fromJson(raw);
    }

    const int windowHours = 24;
    bool cancelled = false;
    bool dispatched = false;
    bool delivered = false;

    for (final s in statuses) {
      final low = s.toLowerCase().trim();
      if (low.contains('cancel') ||
          low.contains('reject') ||
          low.contains('fail')) {
        cancelled = true;
      }
      if (low.contains('deliver') || low.contains('complet')) {
        delivered = true;
      }
      if (low.contains('dispatch') ||
          low.contains('transit') ||
          low.contains('ship') ||
          low.contains('out for')) {
        dispatched = true;
      }
    }

    final parsedCreated = createdAt != null ? DateTime.tryParse(createdAt) : null;
    final expiresDt = parsedCreated?.add(const Duration(hours: windowHours));
    final secs = expiresDt != null
        ? expiresDt.difference(DateTime.now()).inSeconds.clamp(0, 86400 * 2)
        : 0;
    final within = expiresDt != null && DateTime.now().isBefore(expiresDt);
    final eligible = !cancelled && !delivered && !dispatched && within;

    String msg;
    if (cancelled) {
      msg = 'This order has already been cancelled.';
    } else if (delivered) {
      msg = 'Order delivered. Please use Return / Exchange instead.';
    } else if (dispatched) {
      msg = 'Order has already been dispatched and cannot be cancelled.';
    } else if (!within) {
      msg = 'The 24-hour cancellation window has expired.';
    } else {
      msg = 'You can cancel this order within 24 hours of placing it.';
    }

    return OrderCancelWindow(
      windowHours: windowHours,
      eligible: eligible,
      isCancelled: cancelled,
      isDispatched: dispatched,
      isDelivered: delivered,
      withinWindow: within,
      expiresAt: expiresDt?.toIso8601String(),
      secondsRemaining: eligible ? secs : 0,
      reason: msg,
      commonReasons: CancelReasonOption.defaultReasons,
    );
  }

  String get formattedRemainingTime {
    if (secondsRemaining <= 0) return 'Expired';
    final int hrs = secondsRemaining ~/ 3600;
    final int mins = (secondsRemaining % 3600) ~/ 60;
    if (hrs > 0) return '${hrs}h ${mins}m left';
    return '${mins > 0 ? mins : 1}m left';
  }
}

class OrderReturnExchangeWindow {
  final int windowDays;
  final bool delivered;
  final String? deliveredAt;
  final String? endsAt;
  final bool withinWindow;
  final int daysRemaining;
  final bool eligible;
  final String statusLabel;

  const OrderReturnExchangeWindow({
    required this.windowDays,
    required this.delivered,
    this.deliveredAt,
    this.endsAt,
    required this.withinWindow,
    required this.daysRemaining,
    required this.eligible,
    required this.statusLabel,
  });

  factory OrderReturnExchangeWindow.fromJson(Map<String, dynamic> json) {
    return OrderReturnExchangeWindow(
      windowDays:
          num.tryParse(json['window_days']?.toString() ?? '')?.toInt() ?? 21,
      delivered: json['delivered'] == true,
      deliveredAt: json['delivered_at']?.toString(),
      endsAt: json['ends_at']?.toString(),
      withinWindow: json['within_window'] == true,
      daysRemaining:
          num.tryParse(json['days_remaining']?.toString() ?? '')?.toInt() ?? 0,
      eligible: json['eligible'] == true,
      statusLabel: (json['status_label'] ?? '').toString(),
    );
  }

  static OrderReturnExchangeWindow fromApiOrFallback({
    Map<String, dynamic>? raw,
    Iterable<Map<String, dynamic>> statuses = const [],
  }) {
    if (raw != null && raw.containsKey('delivered')) {
      return OrderReturnExchangeWindow.fromJson(raw);
    }

    const int windowDays = 21;
    bool cancelled = false;
    DateTime? deliveredDt;

    for (final st in statuses) {
      final s = (st['status'] ?? '').toString().toLowerCase().trim();
      if (s.contains('cancel') || s.contains('reject') || s.contains('fail')) {
        cancelled = true;
      }
      if (s.contains('deliver') || s.contains('complet')) {
        final ts = (st['created_at'] ?? '').toString();
        deliveredDt = DateTime.tryParse(ts) ?? DateTime.now();
      }
    }

    final bool delivered = !cancelled && deliveredDt != null;
    final DateTime? endsDt =
        delivered ? deliveredDt!.add(const Duration(days: windowDays)) : null;
    final bool within = delivered && endsDt != null && !DateTime.now().isAfter(endsDt);
    int daysRem = 0;
    if (within && endsDt != null) {
      daysRem = endsDt.difference(DateTime.now()).inDays;
      if (daysRem == 0 && DateTime.now().isBefore(endsDt)) {
        daysRem = 1;
      }
    }

    String label;
    if (cancelled) {
      label = 'Return & Exchange unavailable for cancelled/rejected orders.';
    } else if (!delivered) {
      label =
          'Return & Exchange ($windowDays-day window) activates after successful delivery.';
    } else if (within) {
      label =
          'Return & Exchange open ($daysRem ${daysRem == 1 ? 'day' : 'days'} left).';
    } else {
      label = 'The $windowDays-day Return & Exchange window has expired.';
    }

    return OrderReturnExchangeWindow(
      windowDays: windowDays,
      delivered: delivered,
      deliveredAt: deliveredDt?.toIso8601String(),
      endsAt: endsDt?.toIso8601String(),
      withinWindow: within,
      daysRemaining: daysRem,
      eligible: within && !cancelled,
      statusLabel: label,
    );
  }

  static String formatShortDate(String? rawIso) {
    if (rawIso == null || rawIso.trim().isEmpty) return '';
    final dt = DateTime.tryParse(rawIso.trim());
    if (dt == null) return rawIso;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }
}
