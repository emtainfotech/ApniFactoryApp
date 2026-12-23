import 'dart:convert';
import 'dart:developer';
import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/order_window_models.dart';
import 'package:apni_factory/model/single_order_detail_model.dart';
import 'package:apni_factory/provider/single_order_detail_provider.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/circular_progress_indicator_widget.dart';
import 'package:apni_factory/screens/return_list_screen.dart';
import 'package:apni_factory/screens/return_request_screen.dart';
import 'package:apni_factory/screens/widgets/cancel_order_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class TrackOrderScreen extends StatefulWidget {
  final orderid;
  const TrackOrderScreen({super.key, required this.orderid});

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  bool _sendingWhatsappTemplate = false;

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      log(widget.orderid);
      await Provider.of<SingleOrderDetailProvider>(context, listen: false)
          .singleOrderDetail(context: context, orderno: widget.orderid);
    });
    // TODO: implement initState
    super.initState();
  }

  Future<void> _sendOrderUpdateOnWhatsapp(
      BuildContext ctx, SingleOrderDetailProvider provider) async {
    setState(() => _sendingWhatsappTemplate = true);
    try {
      final String customerId = await SharedPref.getUserLoginId();
      final String mobile = await SharedPref.getUserMobile();
      final String orderNo =
          provider.singleOrderDetailModel?.data?.orderno?.toString() ??
              widget.orderid.toString();
      final statuses = provider.singleOrderDetailModel?.data?.status;
      final String latestStatus =
          (statuses != null && statuses.isNotEmpty)
              ? (statuses.last.status?.toString() ?? 'Processing')
              : 'Processing';
      final res = await CreatorApiServices.sendWhatsappTemplate(
        actionon: 'order_status',
        customerId: customerId,
        mobile: mobile,
        orderNo: orderNo,
        status: latestStatus,
        note: 'Latest order status copy from Apni Factory.',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          backgroundColor:
              res['ok'] == true ? Colors.green.shade700 : Colors.red.shade700,
          content: Text(
            res['ok'] == true
                ? 'WhatsApp order status template sent!'
                : (res['message']?.toString() ??
                    'Failed to send WhatsApp update'),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sendingWhatsappTemplate = false);
      }
    }
  }

  Future<int?> _resolveFulfilmentId(
      SingleOrderDetailProvider provider) async {
    final int? orderId = provider.singleOrderDetailModel?.data?.id;
    if (orderId == null) return null;

    final String rawUid = await SharedPref.getUserLoginId();
    final int? customerId = int.tryParse(rawUid);

    final trackingRes = await CreatorApiServices.fetchOrderTracking(
      orderId: orderId,
      customerId: customerId,
    );
    if (trackingRes['ok'] != true) {
      return null;
    }

    final dynamic data = trackingRes['data'];
    if (data is Map<String, dynamic> && data['sellers'] is List) {
      final List sellers = data['sellers'] as List;
      for (final item in sellers) {
        if (item is Map<String, dynamic>) {
          final dynamic rawFid = item['fulfilment_id'] ?? item['id'];
          final int? parsed = int.tryParse(rawFid?.toString() ?? '');
          if (parsed != null && parsed > 0) {
            return parsed;
          }
        }
      }
    }
    return null;
  }

  void _showReceiptAcknowledgementDialog(
      BuildContext parentContext, SingleOrderDetailProvider provider) {
    final TextEditingController notesController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: parentContext,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text("Confirm Receipt",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Are you sure you have received this shipment in good condition from the transporter or factory gate?",
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                enabled: !isSubmitting,
                decoration: const InputDecoration(
                  labelText: "Handover Notes (Optional)",
                  hintText: "e.g., Received at warehouse gate",
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() => isSubmitting = true);
                      final String token = await SharedPref.getAuthToken();
                      final int? fulfilmentId =
                          await _resolveFulfilmentId(provider);
                      final String rawUid = await SharedPref.getUserLoginId();
                      final int? customerId = int.tryParse(rawUid);
                      final orderObj = provider.singleOrderDetailModel?.data;

                      Map<String, dynamic> res;
                      if (token.isNotEmpty && fulfilmentId != null) {
                        res = await CreatorApiServices
                            .acknowledgeConsignmentReceipt(
                          fulfilmentId: fulfilmentId,
                          customerId: customerId,
                          notes: notesController.text,
                        );
                      } else {
                        res = await CreatorApiServices
                            .acknowledgeOrderDelivery(
                          orderId: orderObj?.id ?? 0,
                          orderno:
                              (orderObj?.orderno ?? widget.orderid).toString(),
                          customerId: customerId,
                          notes: notesController.text,
                        );
                      }

                      if (!mounted) return;
                      Navigator.pop(ctx);
                      final bool ok = res['ok'] == true;
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text(res['message']?.toString() ??
                              (ok
                                  ? "Order acknowledged and marked Successfully Delivered."
                                  : "Could not acknowledge consignment receipt.")),
                          backgroundColor: ok ? Colors.green : Colors.red,
                        ),
                      );
                      if (ok) {
                        await provider.singleOrderDetail(
                          context: parentContext,
                          orderno: widget.orderid,
                        );
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Confirm Handover",
                      style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    ).whenComplete(notesController.dispose);
  }

  void _showDisputeReportingDialog(
      BuildContext parentContext, SingleOrderDetailProvider provider) {
    String claimType = "shortage";
    final TextEditingController descController = TextEditingController();
    final TextEditingController qtyController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: parentContext,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Row(
            children: [
              Icon(Icons.report_problem, color: Colors.deepOrange),
              SizedBox(width: 8),
              Text("Report Issue / Claim",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Report shortages, transit damages, or incorrect items directly to the seller and operations team.",
                  style: TextStyle(fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                const Text("Issue Type",
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                DropdownButton<String>(
                  value: claimType,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                        value: "shortage",
                        child: Text("Shortage (Missing items/boxes)")),
                    DropdownMenuItem(
                        value: "damage",
                        child: Text("Damage (Damaged packaging/goods)")),
                    DropdownMenuItem(
                        value: "wrong_item",
                        child: Text("Wrong Item Delivered")),
                    DropdownMenuItem(
                        value: "other",
                        child: Text("Other Delivery Discrepancy")),
                  ],
                  onChanged: isSubmitting
                      ? null
                      : (val) {
                          if (val != null) {
                            setDialogState(() => claimType = val);
                          }
                        },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: qtyController,
                  enabled: !isSubmitting,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Affected Quantity",
                    hintText: "e.g., 2",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descController,
                  enabled: !isSubmitting,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: "Description of Discrepancy",
                    hintText:
                        "Provide details of the shortage or transit damage...",
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final String description = descController.text.trim();
                      if (description.length < 10) {
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "Please provide at least 10 characters describing the issue."),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSubmitting = true);
                      final String token = await SharedPref.getAuthToken();
                      if (token.isEmpty) {
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Claim submission requires an authenticated session token. Please sign in again once server token auth is enabled.",
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      final int? fulfilmentId =
                          await _resolveFulfilmentId(provider);
                      if (fulfilmentId == null) {
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Unable to resolve shipment fulfilment ID from server tracking.",
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      final String rawUid = await SharedPref.getUserLoginId();
                      final int? customerId = int.tryParse(rawUid);
                      final String qtyNote = qtyController.text.trim();
                      final String fullDesc = qtyNote.isNotEmpty
                          ? '$description (Affected qty: $qtyNote)'
                          : description;

                      final res = await CreatorApiServices.submitConsignmentClaim(
                        fulfilmentId: fulfilmentId,
                        claimType: claimType,
                        description: fullDesc,
                        customerId: customerId,
                        idempotencyKey:
                            'claim-$fulfilmentId-${DateTime.now().millisecondsSinceEpoch}',
                      );

                      if (!mounted) return;
                      Navigator.pop(ctx);
                      final bool ok = res['ok'] == true;
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text(res['message']?.toString() ??
                              (ok
                                  ? "Dispute claim submitted successfully."
                                  : "Could not submit dispute claim.")),
                          backgroundColor: ok ? Colors.deepOrange : Colors.red,
                        ),
                      );
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Submit Claim",
                      style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      descController.dispose();
      qtyController.dispose();
    });
  }
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: AppColors.primaryColor),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),
          child,
        ],
      ),
    );
  }

  String _formatTimelineStamp(String raw) {
    final String cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned == '0') return '';
    try {
      final dt = DateTime.parse(cleaned).toLocal();
      if (dt.year <= 1971) return '';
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
        'Dec'
      ];
      final String day = dt.day.toString().padLeft(2, '0');
      final String mon = months[dt.month - 1];
      final int hr12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final String min = dt.minute.toString().padLeft(2, '0');
      final String ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$day $mon ${dt.year}, $hr12:$min $ampm';
    } catch (_) {
      return '';
    }
  }

  Widget _buildFlipkartOrderTracker(Data order, List<Status> statuses) {
    Status? matchStage(List<String> keys) {
      for (final s in statuses.reversed) {
        final raw = (s.status ?? '').trim().toLowerCase();
        if (keys.any((k) => raw == k || raw.contains(k))) {
          return s;
        }
      }
      return null;
    }

    final Status? sReceived = matchStage(
        ['order received', 'pending', 'wait for confirmation', 'confirmed', 'placed']);
    final Status? sProcessing = matchStage(
        ['order processing', 'order processed', 'processing', 'packed']);
    final Status? sOut = matchStage(
        ['out for delivery', 'in transit', 'dispatched', 'shipped']);
    final Status? sDelivered = matchStage(
        ['successfully delivered', 'delivered', 'completed']);
    final Status? sNegative = matchStage(
        ['cancel', 'reject', 'return']);

    final bool hasDelivered =
        sDelivered != null || order.isDelivered == true;

    // Infer furthest completed standard stage (0..3)
    int highestStage = 0;
    if (sProcessing != null) highestStage = 1;
    if (sOut != null) highestStage = 2;
    if (hasDelivered) highestStage = 3;

    final String transName = (order.track?.transname ?? '').trim();
    final String lrNo = (order.track?.lrno ?? '').trim();
    final bool hasLr = lrNo.isNotEmpty && lrNo.toUpperCase() != 'NA';
    final String dispatchNote = [
      if (transName.isNotEmpty) transName,
      if (hasLr) 'LR #$lrNo',
    ].join(' • ');

    final List<Map<String, dynamic>> steps = [
      {
        'title': 'Order Received',
        'subtitle': (sReceived?.msg ?? '').trim().isNotEmpty
            ? sReceived!.msg!.trim()
            : 'Your order has been placed and received by the factory.',
        'time': _formatTimelineStamp(
            sReceived?.createdAt ?? order.createdAt ?? ''),
        'done': true,
        'active': highestStage == 0 && sNegative == null,
        'isError': false,
      },
      {
        'title': 'Order Processing',
        'subtitle': (sProcessing?.msg ?? '').trim().isNotEmpty
            ? sProcessing!.msg!.trim()
            : highestStage >= 1
                ? 'Seller has accepted and processed your items for dispatch.'
                : 'Waiting for factory confirmation & packing.',
        'time': _formatTimelineStamp(sProcessing?.createdAt ?? ''),
        'done': highestStage >= 1,
        'active': highestStage == 1 && sNegative == null,
        'isError': false,
      },
      {
        'title': 'Out For Delivery',
        'subtitle': (sOut?.msg ?? '').trim().isNotEmpty
            ? '${sOut!.msg!.trim()}${dispatchNote.isNotEmpty ? ' ($dispatchNote)' : ''}'
            : dispatchNote.isNotEmpty
                ? 'Dispatched via $dispatchNote'
                : highestStage >= 2
                    ? 'Consignment dispatched from factory to your location.'
                    : 'Shipment will leave factory after processing.',
        'time': _formatTimelineStamp(sOut?.createdAt ?? ''),
        'done': highestStage >= 2,
        'active': highestStage == 2 && sNegative == null,
        'isError': false,
      },
      if (sNegative == null)
        {
          'title': 'Successfully Delivered',
          'subtitle': (sDelivered?.msg ?? '').trim().isNotEmpty
              ? sDelivered!.msg!.trim()
              : hasDelivered
                  ? 'Order delivered successfully. Invoice unlocked.'
                  : 'Delivered after handover confirmation or 21-day window.',
          'time': _formatTimelineStamp(sDelivered?.createdAt ?? ''),
          'done': hasDelivered,
          'active': hasDelivered,
          'isError': false,
        },
    ];

    if (sNegative != null) {
      final rawNeg = (sNegative.status ?? '').toLowerCase();
      final String negTitle = rawNeg.contains('reject')
          ? 'Order Rejected'
          : rawNeg.contains('return')
              ? 'Order Returned'
              : 'Order Cancelled';
      // Keep only stages already reached plus terminal step
      final reachedSteps = steps.where((e) => e['done'] == true).toList();
      steps
        ..clear()
        ..addAll(reachedSteps)
        ..add({
          'title': negTitle,
          'subtitle': (sNegative.msg ?? '').trim().isNotEmpty
              ? sNegative.msg!.trim()
              : 'Order lifecycle closed ($negTitle).',
          'time': _formatTimelineStamp(sNegative.createdAt ?? ''),
          'done': true,
          'active': true,
          'isError': true,
        });
    }

    final String headerBadgeText = sNegative != null
        ? (sNegative.status ?? 'CLOSED').toUpperCase()
        : hasDelivered
            ? 'DELIVERED'
            : highestStage == 2
                ? 'ON THE WAY'
                : highestStage == 1
                    ? 'PROCESSING'
                    : 'CONFIRMED';

    final Color headerBadgeBg = sNegative != null
        ? const Color(0xFFFEE2E2)
        : hasDelivered
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFE0F2FE);
    final Color headerBadgeFg = sNegative != null
        ? const Color(0xFFDC2626)
        : hasDelivered
            ? const Color(0xFF15803D)
            : const Color(0xFF0369A1);

    return _buildSectionCard(
      title: 'Order Status Tracker',
      icon: Icons.local_shipping_outlined,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: headerBadgeBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          headerBadgeText,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: headerBadgeFg,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            Builder(
              builder: (context) {
                final step = steps[i];
                final bool isDone = step['done'] == true;
                final bool isActive = step['active'] == true;
                final bool isErr = step['isError'] == true;
                final bool isLast = i == steps.length - 1;
                final bool nextDone =
                    !isLast && (steps[i + 1]['done'] == true);
                final bool nextErr =
                    !isLast && (steps[i + 1]['isError'] == true);

                final Color dotColor = isErr
                    ? const Color(0xFFDC2626)
                    : isDone
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD1D5DB);

                final Color lineColor = nextErr
                    ? const Color(0xFFDC2626)
                    : (isDone && nextDone)
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFE5E7EB);

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Column(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isActive
                                    ? dotColor.withOpacity(0.18)
                                    : Colors.transparent,
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDone
                                      ? dotColor
                                      : const Color(0xFFF3F4F6),
                                  border: Border.all(
                                    color: isDone
                                        ? dotColor
                                        : const Color(0xFFD1D5DB),
                                    width: 1.5,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: isDone
                                    ? Icon(
                                        isErr
                                            ? Icons.close_rounded
                                            : Icons.check_rounded,
                                        size: 12,
                                        color: Colors.white,
                                      )
                                    : Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ),
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2.5,
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  decoration: BoxDecoration(
                                    color: lineColor,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: isLast ? 4 : 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      step['title'] as String,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: isDone
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isErr
                                            ? const Color(0xFFDC2626)
                                            : isDone
                                                ? const Color(0xFF111827)
                                                : const Color(0xFF9CA3AF),
                                      ),
                                    ),
                                  ),
                                  if ((step['time'] as String).isNotEmpty)
                                    Text(
                                      step['time'] as String,
                                      style: GoogleFonts.poppins(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF6B7280),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                step['subtitle'] as String,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: isDone
                                      ? const Color(0xFF4B5563)
                                      : const Color(0xFF9CA3AF),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          if (statuses.length > 1) ...[
            const Divider(height: 14, color: Color(0xFFF1F5F9)),
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity.compact,
                title: Text(
                  'See all status updates (${statuses.length})',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2563EB),
                  ),
                ),
                children: [
                  for (final s in statuses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(top: 5, right: 8),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (s.status ?? '').trim(),
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _formatTimelineStamp(s.createdAt ?? ''),
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                                if ((s.msg ?? '').trim().isNotEmpty)
                                  Text(
                                    s.msg!.trim(),
                                    style: GoogleFonts.poppins(
                                      fontSize: 10.5,
                                      color: const Color(0xFF475569),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeyValueRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: isBold ? 13 : 12,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                color: isBold
                    ? const Color(0xFF111827)
                    : const Color(0xFF6B7280),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value.trim().isNotEmpty ? value.trim() : '—',
              textAlign: TextAlign.right,
              style: GoogleFonts.poppins(
                fontSize: isBold ? 14 : 12,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? const Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _resolveAttributePackText(Attribute attr) {
    final String pack = (attr.boxpacking ?? '').trim();
    final int? pcs = attr.boxpcs;
    final String cleanPack =
        (pack.isNotEmpty && pack.toLowerCase() != 'null')
            ? pack
            : 'Standard Pack';
    if (pcs != null && pcs > 0) {
      return '$cleanPack × $pcs pcs';
    }
    return cleanPack;
  }

  num _resolveAttributeLineTotal(Attribute attr) {
    if ((attr.totalprice ?? 0) > 0) return attr.totalprice!;
    if ((attr.amntaftrcoupn ?? 0) > 0) return attr.amntaftrcoupn!;
    final num unit = _resolveAttributeUnitPrice(attr);
    final int qty = attr.qty ?? 1;
    return unit * (qty > 0 ? qty : 1);
  }

  num _resolveAttributeUnitPrice(Attribute attr) {
    if ((attr.unitprice ?? 0) > 0) return attr.unitprice!;
    if ((attr.prprice ?? 0) > 0) return attr.prprice!;
    if ((attr.totalprice ?? 0) > 0 && (attr.qty ?? 0) > 0) {
      return attr.totalprice! / attr.qty!;
    }
    return 0;
  }

  List<Map<String, String>> _parseTaxItems(String? taxDetailJson) {
    if (taxDetailJson == null || taxDetailJson.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(taxDetailJson);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((m) => {
                  'name': (m['name'] ?? 'GST').toString(),
                  'value': (m['value'] ?? '0').toString(),
                })
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Map<String, String> _parseTxnFields(Transection? txn) {
    final Map<String, String> out = {};
    final raw = (txn?.txndetail ?? '').trim();
    if (raw.isEmpty || raw == '0') return out;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((k, v) {
          final val = (v ?? '').toString().trim();
          if (val.isNotEmpty && val.toLowerCase() != 'null') {
            out[k.toString()] = val;
          }
        });
      }
    } catch (_) {}
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Order Summary",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF111827),
          ),
        ),
        actions: [
          IconButton(
            tooltip: "Refresh Order",
            icon: const Icon(Icons.refresh_rounded,
                size: 22, color: Color(0xFF64748B)),
            onPressed: () {
              Provider.of<SingleOrderDetailProvider>(context, listen: false)
                  .singleOrderDetail(context: context, orderno: widget.orderid);
            },
          ),
        ],
      ),
      body: Consumer<SingleOrderDetailProvider>(
        builder: (context, provider, child) {
          if (provider.loadingSingleOrderDetail) {
            return const Center(child: CircularProgressIndicatorWidget());
          }

          final Data? order = provider.singleOrderDetailModel?.data;
          if (order == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.receipt_long_outlined,
                        size: 56,
                        color: AppColors.primaryColor.withOpacity(0.5)),
                    const SizedBox(height: 14),
                    Text(
                      "Unable to load order details",
                      style: GoogleFonts.poppins(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => provider.singleOrderDetail(
                          context: context, orderno: widget.orderid),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text("Retry",
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            );
          }

          final List<Status> statuses = order.status ?? [];
          final String latestStatus = statuses.isNotEmpty
              ? (statuses.last.status ?? 'Pending').toUpperCase()
              : 'PENDING';
          final String paymentStatus =
              (order.paymentStatus ?? order.transection?.status ?? 'Paid')
                  .trim();
          final bool isPaid = paymentStatus.toLowerCase() == 'paid' ||
              paymentStatus.toLowerCase() == 'success' ||
              paymentStatus.toLowerCase() == 'captured';

          final List<Orderdetail> items = order.orderdetail ?? [];
          num computedItemsSubtotal = 0;
          int totalUnits = 0;
          for (final item in items) {
            for (final attr in (item.attribute ?? <Attribute>[])) {
              computedItemsSubtotal += _resolveAttributeLineTotal(attr);
              totalUnits += (attr.qty ?? 1);
            }
          }

          final num netAmount =
              (order.netamount ?? 0) > 0 ? order.netamount! : computedItemsSubtotal;
          final num taxAmount = order.taxamount ?? 0;
          final num sellerCoupon = order.sellercouponamount ?? 0;
          final num adminCoupon = order.admincouponamount ?? 0;
          final num grandTotal =
              (order.grandtotal ?? 0) > 0 ? order.grandtotal! : (netAmount + taxAmount);

          final taxRows = _parseTaxItems(order.taxdetail);
          final txnFields = _parseTxnFields(order.transection);
          final String sellerName = (order.company?.name ?? '').trim().isNotEmpty
              ? order.company!.name!.trim()
              : (items.isNotEmpty && (items.first.brdcmpcat ?? '').isNotEmpty
                  ? items.first.brdcmpcat!.split('/').first.trim()
                  : 'Verified Factory Seller');
          final String sellerLoc = [
            if ((order.company?.city ?? '').trim().isNotEmpty &&
                order.company!.city!.trim().toUpperCase() != 'NA')
              order.company!.city!.trim(),
            if ((order.company?.state ?? '').trim().isNotEmpty &&
                order.company!.state!.trim().toUpperCase() != 'NA')
              order.company!.state!.trim(),
          ].join(', ');

          return RefreshIndicator(
            color: AppColors.primaryColor,
            onRefresh: () => provider.singleOrderDetail(
                context: context, orderno: widget.orderid),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              children: [
                // 1. Official Order Hero Banner
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7F1D1D), Color(0xFFB91C1C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryColor.withOpacity(0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ORDER REFERENCE',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withOpacity(0.78),
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        order.orderno ?? '',
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () {
                                        Clipboard.setData(ClipboardData(
                                            text: order.orderno ?? ''));
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Order number copied'),
                                            duration: Duration(seconds: 1),
                                          ),
                                        );
                                      },
                                      child: Icon(Icons.copy_rounded,
                                          size: 15,
                                          color: Colors.white.withOpacity(0.9)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isPaid
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFD97706),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isPaid ? 'PAID' : paymentStatus.toUpperCase(),
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Placed: ${formatDateTime(order.createdAt ?? '')}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Status: $latestStatus • ${items.length} SKU${items.length == 1 ? '' : 's'} ($totalUnits units)',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withOpacity(0.88),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'GRAND TOTAL',
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: Colors.white.withOpacity(0.75),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '₹${grandTotal.toStringAsFixed(2)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Flipkart-Style Order Status Tracker
                _buildFlipkartOrderTracker(order, statuses),

                // 3. Itemized Products Breakdown
                _buildSectionCard(
                  title: 'Itemized Products (${items.length})',
                  icon: Icons.inventory_2_outlined,
                  child: Column(
                    children: [
                      for (int index = 0; index < items.length; index++) ...[
                        if (index > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1, color: Color(0xFFE5E7EB)),
                          ),
                        Builder(
                          builder: (context) {
                            final item = items[index];
                            final attrs = item.attribute ?? <Attribute>[];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF9FAFB),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: const Color(0xFFE5E7EB)),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(11),
                                        child: ColoredBox(
                                          color: Colors.white,
                                          child: AppNetworkImage(
                                            imageUrl: AppAssetImage
                                                .buildStorageImageUrl(
                                                    item.productimage),
                                            width: 56,
                                            height: 56,
                                            fit: BoxFit.contain,
                                            fallbackIcon:
                                                Icons.format_paint_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.productname ?? 'Factory Item',
                                            style: GoogleFonts.poppins(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF111827),
                                            ),
                                          ),
                                          if ((item.brdcmpcat ?? '')
                                              .trim()
                                              .isNotEmpty)
                                            Text(
                                              item.brdcmpcat!.trim(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                color: const Color(0xFF6B7280),
                                              ),
                                            ),
                                          if ((item.hsn ?? '').trim().isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 4),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 1.5),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFF3F4F6),
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                ),
                                                child: Text(
                                                  'HSN: ${item.hsn!.trim()}',
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        const Color(0xFF374151),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFB),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: const Color(0xFFF1F5F9)),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            flex: 5,
                                            child: Text(
                                              'Pack / Variant',
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF6B7280),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              'Qty',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF6B7280),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              'Amount',
                                              textAlign: TextAlign.right,
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF6B7280),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(
                                          height: 12,
                                          color: Color(0xFFE5E7EB)),
                                      if (attrs.isEmpty)
                                        Row(
                                          children: [
                                            Expanded(
                                              flex: 5,
                                              child: Text(
                                                'Standard Pack',
                                                style: GoogleFonts.poppins(
                                                    fontSize: 11.5,
                                                    color: const Color(
                                                        0xFF111827)),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                '1',
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.poppins(
                                                    fontSize: 11.5,
                                                    fontWeight:
                                                        FontWeight.w600),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Included',
                                                textAlign: TextAlign.right,
                                                style: GoogleFonts.poppins(
                                                    fontSize: 11.5,
                                                    fontWeight:
                                                        FontWeight.w600),
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        for (final attr in attrs) ...[
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 3),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  flex: 5,
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _resolveAttributePackText(
                                                            attr),
                                                        style:
                                                            GoogleFonts.poppins(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: const Color(
                                                              0xFF111827),
                                                        ),
                                                      ),
                                                      Text(
                                                        [
                                                          if ((attr.color ?? '')
                                                                  .isNotEmpty &&
                                                              attr.color !=
                                                                  'Standard' &&
                                                              attr.color != '0')
                                                            'Shade: ${attr.color}',
                                                          if (_resolveAttributeUnitPrice(
                                                                  attr) >
                                                              0)
                                                            'Rate: ₹${_resolveAttributeUnitPrice(attr).toStringAsFixed(2)}',
                                                          if ((attr.tax ?? 0) >
                                                              0)
                                                            'GST ${attr.tax}%',
                                                        ].join(' • '),
                                                        style:
                                                            GoogleFonts.poppins(
                                                          fontSize: 10,
                                                          color: const Color(
                                                              0xFF6B7280),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                    '${attr.qty ?? 1}',
                                                    textAlign: TextAlign.center,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: const Color(
                                                          0xFF111827),
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: 3,
                                                  child: Text(
                                                    _resolveAttributeLineTotal(
                                                                attr) >
                                                            0
                                                        ? '₹${_resolveAttributeLineTotal(attr).toStringAsFixed(2)}'
                                                        : '—',
                                                    textAlign: TextAlign.right,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: const Color(
                                                          0xFF111827),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                // 4. Seller, Buyer & Delivery Address (Dispute-Proof Party Record)
                _buildSectionCard(
                  title: 'Seller, Buyer & Delivery Address',
                  icon: Icons.storefront_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildKeyValueRow('Seller Factory', sellerName),
                      if (sellerLoc.isNotEmpty)
                        _buildKeyValueRow('Factory Location', sellerLoc),
                      if ((order.company?.gstno ?? '').trim().isNotEmpty)
                        _buildKeyValueRow(
                            'Seller GSTIN', order.company!.gstno!.trim()),
                      if ((order.company?.mobile ?? '').trim().isNotEmpty)
                        _buildKeyValueRow(
                            'Seller Contact', order.company!.mobile!.trim()),
                      if (order.customer != null) ...[
                        const Divider(height: 16, color: Color(0xFFF1F5F9)),
                        _buildKeyValueRow(
                            'Buyer Name', order.customer!.name ?? ''),
                        if ((order.customer!.mobile ?? '').trim().isNotEmpty)
                          _buildKeyValueRow(
                              'Buyer Mobile', order.customer!.mobile!.trim()),
                        if ((order.customer!.gstorpan ?? '').trim().isNotEmpty)
                          _buildKeyValueRow('Buyer GSTIN / PAN',
                              order.customer!.gstorpan!.trim()),
                      ],
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      Text(
                        'SHIPPING / TRANSPORT ADDRESS',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF6B7280),
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatAddress(order.address ?? ''),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF1F2937),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),

                // 5. Tax Invoice, Payment & Transaction Audit
                _buildSectionCard(
                  title: 'Billing, Tax & Payment Verification',
                  icon: Icons.receipt_long_outlined,
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isPaid
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isPaid ? 'VERIFIED' : paymentStatus.toUpperCase(),
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: isPaid
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildKeyValueRow(
                          'Item(s) Net Subtotal', '₹${netAmount.toStringAsFixed(2)}'),
                      if (sellerCoupon > 0)
                        _buildKeyValueRow('Seller Coupon Discount',
                            '- ₹${sellerCoupon.toStringAsFixed(2)}',
                            valueColor: const Color(0xFF15803D)),
                      if (adminCoupon > 0)
                        _buildKeyValueRow(
                            'Platform Coupon ${(order.admincoupondetail ?? '').isNotEmpty ? "(${order.admincoupondetail})" : ""}',
                            '- ₹${adminCoupon.toStringAsFixed(2)}',
                            valueColor: const Color(0xFF15803D)),
                      if (taxRows.isNotEmpty)
                        for (final t in taxRows)
                          _buildKeyValueRow(
                              t['name'] ?? 'GST', '+ ₹${t['value'] ?? '0'}')
                      else
                        _buildKeyValueRow(
                            'Tax / GST', '+ ₹${taxAmount.toStringAsFixed(2)}'),
                      _buildKeyValueRow(
                          'Freight Terms',
                          order.freightTerms ?? 'To-Pay (Buyer-Paid Freight)'),
                      const Divider(height: 14, color: Color(0xFFE5E7EB)),
                      _buildKeyValueRow(
                        'Grand Total Paid',
                        '₹${grandTotal.toStringAsFixed(2)}',
                        isBold: true,
                        valueColor: AppColors.primaryColor,
                      ),
                      const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      _buildKeyValueRow(
                          'Payment Gateway',
                          (order.transection?.gatewayName ?? 'PayU')
                              .toUpperCase()),
                      _buildKeyValueRow(
                          'Transaction ID',
                          (order.transection?.txnid ?? '').trim().isNotEmpty
                              ? order.transection!.txnid!
                              : (isPaid ? (order.orderno ?? 'Verified') : 'Pending')),
                      if ((order.transection?.gatewayPaymentId ?? '')
                              .trim()
                              .isNotEmpty &&
                          order.transection?.gatewayPaymentId !=
                              order.transection?.txnid)
                        _buildKeyValueRow('Gateway Payment ID',
                            order.transection!.gatewayPaymentId!),
                      _buildKeyValueRow(
                          'Payment Mode / Source',
                          txnFields['mode'] ??
                              txnFields['payment_source'] ??
                              order.transection?.txnmethod ??
                              'Online'),
                      if ((txnFields['bank_ref_num'] ?? '').isNotEmpty)
                        _buildKeyValueRow(
                            'Bank Reference No', txnFields['bank_ref_num']!),
                      if ((order.paidAt ?? '').trim().isNotEmpty)
                        _buildKeyValueRow(
                            'Paid Timestamp', formatDateTime(order.paidAt!)),
                    ],
                  ),
                ),

                // 6. Transport / LR Dispatch & Invoice Download
                _buildSectionCard(
                  title: 'Logistics, LR / Bilty & Invoice',
                  icon: Icons.local_shipping_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildKeyValueRow(
                        'Transporter Name',
                        (order.track?.transname ?? '').trim().isNotEmpty
                            ? order.track!.transname!
                            : 'Awaiting seller dispatch',
                      ),
                      _buildKeyValueRow(
                        'Transporter Contact',
                        (order.track?.transcontact ?? '').trim().isNotEmpty
                            ? order.track!.transcontact!
                            : '—',
                      ),
                      _buildKeyValueRow(
                        'LR / Bilty Number',
                        (order.track?.lrno ?? '').trim().isNotEmpty &&
                                order.track!.lrno!.trim().toUpperCase() != 'NA'
                            ? order.track!.lrno!
                            : 'Not uploaded yet',
                      ),
                      if (order.isDelivered == true &&
                          (order.sellerInvoiceNo ?? '').trim().isNotEmpty)
                        _buildKeyValueRow(
                          'Seller Invoice No.',
                          order.sellerInvoiceNo!.trim(),
                        ),
                      if ((order.ewayBillNo ?? '').trim().isNotEmpty)
                        _buildKeyValueRow(
                          'E-Way Bill No.',
                          order.ewayBillNo!.trim(),
                        ),
                      if ((order.orderDetailsReceiptUrl ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                openInvoice(order.orderDetailsReceiptUrl!),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF1E293B),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.description_outlined,
                                size: 18),
                            label: Text(
                              'Download Order Details Receipt',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (order.isDelivered == true &&
                          (order.invoiceurl ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => openInvoice(order.invoiceurl!),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              (order.sellerInvoiceNo ?? '').trim().isNotEmpty
                                  ? 'Download Official Tax Invoice'
                                  : 'Download Order Summary',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (order.isDelivered == true &&
                          (order.sellerInvoiceUrl ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                openInvoice(order.sellerInvoiceUrl!),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryColor,
                              side: BorderSide(color: AppColors.primaryColor),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.receipt_long_rounded,
                                size: 18),
                            label: Text(
                              'Download Seller Tax Invoice',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 7. Consignment Handover & Quality Verification (Single clean card)
                _buildSectionCard(
                  title: 'Consignment Handover & Quality Verification',
                  icon: Icons.verified_user_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Upon physical handover from transporter or factory gate, verify your shipment. Note: LR upload is dispatch evidence, not proof of delivery.",
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: const Color(0xFF4B5563),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showDisputeReportingDialog(
                                  context, provider),
                              icon: const Icon(Icons.report_problem_outlined,
                                  color: Colors.deepOrange, size: 17),
                              label: Text(
                                "Report Issue",
                                style: GoogleFonts.poppins(
                                    color: Colors.deepOrange,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                              style: OutlinedButton.styleFrom(
                                side:
                                    const BorderSide(color: Colors.deepOrange),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _showReceiptAcknowledgementDialog(
                                      context, provider),
                              icon: const Icon(Icons.check_circle_outline,
                                  color: Colors.white, size: 17),
                              label: Text(
                                "Acknowledge",
                                style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final OrderCancelWindow cancelWindow =
                              order.resolvedCancelWindow;
                          final OrderReturnExchangeWindow returnWindow =
                              order.resolvedReturnExchangeWindow;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (cancelWindow.eligible) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFFDE68A)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.timer_outlined,
                                              size: 18,
                                              color: Color(0xFFB45309)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              cancelWindow.policyMode ==
                                                      'until_seller_accept_and_invoice'
                                                  ? 'Order Cancellation Available'
                                                  : '24-Hour Order Cancellation Available',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF92400E),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                  color:
                                                      const Color(0xFFFCD34D)),
                                            ),
                                            child: Text(
                                              cancelWindow
                                                  .formattedRemainingTime,
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFFB45309),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        cancelWindow.reason,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          color: const Color(0xFF78350F),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: () async {
                                            final cancelled =
                                                await showCancelOrderBottomSheet(
                                              context,
                                              orderno: (order.orderno ??
                                                      widget.orderid)
                                                  .toString(),
                                              orderId: order.id,
                                              cancelWindow: cancelWindow,
                                            );
                                            if (cancelled == true && mounted) {
                                              await provider.singleOrderDetail(
                                                context: context,
                                                orderno: widget.orderid,
                                              );
                                            }
                                          },
                                          icon: const Icon(Icons.cancel_outlined,
                                              color: Color(0xFFDC2626),
                                              size: 17),
                                          label: Text(
                                            'Cancel Order (Select Reason)',
                                            style: GoogleFonts.poppins(
                                              color: const Color(0xFFDC2626),
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            side: const BorderSide(
                                                color: Color(0xFFDC2626)),
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 11),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: returnWindow.delivered
                                      ? (returnWindow.eligible
                                          ? const Color(0xFFF0FDF4)
                                          : const Color(0xFFF3F4F6))
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: returnWindow.delivered
                                        ? (returnWindow.eligible
                                            ? const Color(0xFFBBF7D0)
                                            : const Color(0xFFE5E7EB))
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          returnWindow.delivered
                                              ? Icons.autorenew_rounded
                                              : Icons.schedule_rounded,
                                          size: 17,
                                          color: returnWindow.delivered &&
                                                  returnWindow.eligible
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFF475569),
                                        ),
                                        const SizedBox(width: 7),
                                        Expanded(
                                          child: Text(
                                            'Return & Exchange Window (${returnWindow.windowDays} Days Post-Delivery)',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF111827),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      returnWindow.delivered &&
                                              returnWindow.eligible
                                          ? 'Delivered ${OrderReturnExchangeWindow.formatShortDate(returnWindow.deliveredAt)} • Open until ${OrderReturnExchangeWindow.formatShortDate(returnWindow.endsAt)} (${returnWindow.daysRemaining} ${returnWindow.daysRemaining == 1 ? 'day' : 'days'} left)'
                                          : returnWindow.statusLabel,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        color: returnWindow.delivered &&
                                                returnWindow.eligible
                                            ? const Color(0xFF166534)
                                            : const Color(0xFF4B5563),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: !(returnWindow.delivered &&
                                              returnWindow.eligible)
                                          ? null
                                          : () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      ReturnRequestScreen(
                                                    orderId: order.id ?? 0,
                                                    orderno: (order.orderno ??
                                                            widget.orderid)
                                                        .toString(),
                                                  ),
                                                ),
                                              );
                                            },
                                      icon: const Icon(
                                          Icons.assignment_return_outlined,
                                          color: Colors.white,
                                          size: 17),
                                      label: Text(
                                        "Return / Exchange",
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primaryColor,
                                        disabledBackgroundColor:
                                            const Color(0xFFD1D5DB),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ReturnListScreen(
                                              orderno: (order.orderno ??
                                                      widget.orderid)
                                                  .toString(),
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                          Icons.track_changes_outlined,
                                          color: AppColors.primaryColor,
                                          size: 17),
                                      label: Text(
                                        "Return / Exchange Status",
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(
                                          color: AppColors.primaryColor,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: AppColors.primaryColor),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _sendingWhatsappTemplate
                              ? null
                              : () =>
                                  _sendOrderUpdateOnWhatsapp(context, provider),
                          icon: _sendingWhatsappTemplate
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.chat_rounded,
                                  color: Color(0xFF16A34A), size: 18),
                          label: Text(
                            _sendingWhatsappTemplate
                                ? "Sending WhatsApp Template..."
                                : "Get Order Update on WhatsApp",
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF15803D),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF16A34A)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String formatDateTime(String date) {
  if (date.trim().isEmpty) return "—";
  try {
    final dt = DateTime.parse(date).toLocal();
    if (dt.year <= 1971) return "—";
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d • $hh:$mm';
  } catch (_) {
    return date.split(' ').first;
  }
}

String formatAddress(String addressString) {
  if (addressString.isEmpty || addressString == "0") {
    return "Address not available";
  }
  try {
    final decoded = jsonDecode(addressString);
    if (decoded is! Map) return addressString;
    final String nameLine = [
      (decoded['name'] ?? '').toString().trim(),
      if ((decoded['identityname'] ?? '').toString().trim().isNotEmpty)
        '(${decoded['identityname'].toString().trim()})',
    ].where((e) => e.isNotEmpty).join(' ');
    final List<String> lines = [
      nameLine,
      (decoded['landmark1'] ?? '').toString().trim(),
      (decoded['landmark2'] ?? '').toString().trim(),
      [
        (decoded['city'] ?? '').toString().trim(),
        (decoded['state'] ?? '').toString().trim(),
      ].where((e) => e.isNotEmpty).join(', ') +
          ((decoded['pincode'] ?? '').toString().trim().isNotEmpty
              ? ' - ${decoded['pincode'].toString().trim()}'
              : ''),
      (decoded['country'] ?? '').toString().trim(),
      if ((decoded['phoneno'] ?? '').toString().trim().isNotEmpty)
        'Phone: ${decoded['phoneno'].toString().trim()}',
    ].where((l) => l.isNotEmpty && l.toLowerCase() != 'null').toList();
    return lines.isNotEmpty ? lines.join('\n') : "Address not available";
  } catch (_) {
    return addressString;
  }
}

Future<void> openInvoice(String url) async {
  final Uri uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    throw Exception('Could not launch $url');
  }
}
