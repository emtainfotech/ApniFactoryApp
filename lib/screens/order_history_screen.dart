import 'dart:convert';
import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/order_histort_model.dart';
import 'package:apni_factory/model/order_window_models.dart';
import 'package:apni_factory/provider/order_history_provider.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/circular_progress_indicator_widget.dart';
import 'package:apni_factory/screens/return_request_screen.dart';
import 'package:apni_factory/screens/track_order_screen.dart';
import 'package:apni_factory/screens/widgets/cancel_order_sheet.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<OrderHistoryProvider>(context, listen: false)
          .orderHistory(context: context);
    });
  }

  Future<void> _showAcknowledgeDeliveryDialog(
      BuildContext parentContext, Data order) async {
    final notesController = TextEditingController();
    bool isSubmitting = false;

    await showDialog<void>(
      context: parentContext,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              Icon(Icons.check_circle_outline_rounded,
                  color: Colors.green.shade700),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Acknowledge Delivery',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confirm that Order #${order.orderno ?? ''} has been delivered to you in good condition. Status will update to Successfully Delivered.',
                style: GoogleFonts.poppins(
                    fontSize: 12.5, color: const Color(0xFF374151)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                enabled: !isSubmitting,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Delivery Note (Optional)',
                  hintText: 'e.g., Received complete shipment',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() => isSubmitting = true);
                      final rawUid = await SharedPref.getUserLoginId();
                      final customerId = int.tryParse(rawUid);
                      final res =
                          await CreatorApiServices.acknowledgeOrderDelivery(
                        orderId: order.id ?? 0,
                        orderno: (order.orderno ?? '').toString(),
                        customerId: customerId,
                        notes: notesController.text,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      if (!parentContext.mounted) return;
                      final ok = res['ok'] == true;
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text(res['message']?.toString() ??
                              (ok
                                  ? 'Order acknowledged and marked Successfully Delivered.'
                                  : 'Unable to acknowledge delivery.')),
                          backgroundColor: ok ? Colors.green : Colors.red,
                        ),
                      );
                      if (ok && parentContext.mounted) {
                        await Provider.of<OrderHistoryProvider>(
                          parentContext,
                          listen: false,
                        ).orderHistory(context: parentContext);
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Confirm Delivery'),
            ),
          ],
        ),
      ),
    ).whenComplete(notesController.dispose);
  }

  Color _statusBg(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('deliver') || s.contains('complet')) {
      return const Color(0xFFDCFCE7);
    }
    if (s.contains('reject') || s.contains('cancel') || s.contains('fail')) {
      return const Color(0xFFFEE2E2);
    }
    if (s.contains('dispatch') || s.contains('ship') || s.contains('process')) {
      return const Color(0xFFFFEDD5);
    }
    return const Color(0xFFFEF3C7);
  }

  Color _statusFg(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('deliver') || s.contains('complet')) {
      return const Color(0xFF15803D);
    }
    if (s.contains('reject') || s.contains('cancel') || s.contains('fail')) {
      return const Color(0xFFB91C1C);
    }
    if (s.contains('dispatch') || s.contains('ship') || s.contains('process')) {
      return const Color(0xFFC2410C);
    }
    return const Color(0xFFB45309);
  }

  IconData _statusIcon(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('deliver') || s.contains('complet')) {
      return Icons.check_circle_rounded;
    }
    if (s.contains('reject') || s.contains('cancel') || s.contains('fail')) {
      return Icons.cancel_rounded;
    }
    if (s.contains('dispatch') || s.contains('ship')) {
      return Icons.local_shipping_rounded;
    }
    return Icons.inventory_2_rounded;
  }

  int _countOrderUnits(Data order) {
    final details = order.orderdetail ?? [];
    int units = 0;
    for (final d in details) {
      final rawAttr = (d.attribute ?? '').trim();
      if (rawAttr.isEmpty) {
        units += 1;
        continue;
      }
      try {
        final decoded = jsonDecode(rawAttr);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              units += int.tryParse('${item['qty'] ?? item['quantity'] ?? 1}') ?? 1;
            }
          }
        } else if (decoded is Map) {
          units += int.tryParse('${decoded['qty'] ?? decoded['quantity'] ?? 1}') ?? 1;
        } else {
          units += 1;
        }
      } catch (_) {
        units += 1;
      }
    }
    return units > 0 ? units : details.length;
  }

  String _resolveCompanyName(Data order) {
    if ((order.companyName ?? '').trim().isNotEmpty) {
      return order.companyName!.trim();
    }
    final details = order.orderdetail ?? [];
    if (details.isNotEmpty) {
      final b = (details.first.brdcmpcat ?? '').trim();
      if (b.isNotEmpty) {
        return b.split('/').first.trim();
      }
    }
    return 'Verified Factory Direct';
  }

  String _summarizeProducts(Data order) {
    final details = order.orderdetail ?? [];
    if (details.isEmpty) return 'Factory order items';
    final first = (details.first.productname ?? 'Factory Product').trim();
    if (details.length == 1) return first;
    return '$first + ${details.length - 1} more item${details.length - 1 > 1 ? 's' : ''}';
  }

  /// Renders a single-row Blinkit / Zepto style thumbnail strip showing up to 4
  /// product images cleanly; if there are more items, the last tile overlays `+N`.
  Widget _buildProductThumbRow(List<Orderdetail> items) {
    if (items.isEmpty) {
      return Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: const Icon(Icons.inventory_2_outlined,
            size: 22, color: Color(0xFF9CA3AF)),
      );
    }

    const int maxSlots = 4;
    final bool hasOverflow = items.length > maxSlots;
    final int visibleThumbs = hasOverflow ? maxSlots - 1 : items.length;
    final int extraCount = items.length - visibleThumbs;

    return Row(
      children: [
        for (int i = 0; i < visibleThumbs; i++) ...[
          Container(
            width: 54,
            height: 54,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: ColoredBox(
                color: Colors.white,
                child: AppNetworkImage(
                  imageUrl:
                      AppAssetImage.buildStorageImageUrl(items[i].productimage),
                  width: 54,
                  height: 54,
                  fit: BoxFit.contain,
                  fallbackIcon: Icons.format_paint_outlined,
                ),
              ),
            ),
          ),
        ],
        if (hasOverflow)
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Opacity(
                    opacity: 0.25,
                    child: AppNetworkImage(
                      imageUrl: AppAssetImage.buildStorageImageUrl(
                          items[visibleThumbs].productimage),
                      width: 54,
                      height: 54,
                      fit: BoxFit.contain,
                      fallbackIcon: Icons.inventory_2_outlined,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827).withOpacity(0.62),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: Text(
                      extraCount >= 10 ? '+10+' : '+$extraCount',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildOrderCard(BuildContext context, Data order) {
    final latestStatusObj =
        (order.orderstatus != null && order.orderstatus!.isNotEmpty)
            ? order.orderstatus!.first
            : null;
    final String statusText = (latestStatusObj?.status ?? 'Pending').trim();
    final String statusLabel =
        statusText.isNotEmpty ? statusText.toUpperCase() : 'PENDING';
    final String statusMsg = (latestStatusObj?.msg ?? '').trim();
    final String paymentStatus = (order.paymentStatus ?? 'Paid').trim();
    final bool isPaid = paymentStatus.toLowerCase() == 'paid' ||
        paymentStatus.toLowerCase() == 'success';
    final List<Orderdetail> items = order.orderdetail ?? [];
    final int skuCount = items.length;
    final int unitCount = _countOrderUnits(order);
    final String companyName = _resolveCompanyName(order);
    final String summaryText = _summarizeProducts(order);
    final num grandTotal = order.grandtotal ?? 0;
    final OrderCancelWindow cancelWindow = order.resolvedCancelWindow;
    final OrderReturnExchangeWindow returnWindow =
        order.resolvedReturnExchangeWindow;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    TrackOrderScreen(orderid: order.orderno ?? ''),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Status Row + Order # & Date
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _statusBg(statusText),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _statusIcon(statusText),
                        size: 20,
                        color: _statusFg(statusText),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  statusLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _statusFg(statusText),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: isPaid
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isPaid ? 'PAID' : paymentStatus.toUpperCase(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: isPaid
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '#${order.orderno ?? ''} • ${formatDate(order.createdAt ?? '')}',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF6B7280),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 15,
                      color: Color(0xFF9CA3AF),
                    ),
                  ],
                ),

                if (statusMsg.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      statusMsg,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: const Color(0xFF4B5563),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Blinkit / Zepto Single-Row Product Thumbnail Strip
                _buildProductThumbRow(items),

                const SizedBox(height: 10),

                // Company + Product & Qty Summary
                Text(
                  companyName,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  summaryText,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF111827),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                if (order.ordertrack?.lrno != null &&
                    order.ordertrack!.lrno!.trim().isNotEmpty &&
                    order.ordertrack!.lrno!.trim().toUpperCase() != 'NA') ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined,
                          size: 13, color: Color(0xFF0284C7)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'LR: ${order.ordertrack!.lrno} • ${order.ordertrack?.transname ?? 'Transport Dispatched'}',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0369A1),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                ),

                if (cancelWindow.eligible) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timer_outlined,
                            size: 14, color: Color(0xFFB45309)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '24h Cancel Window • ${cancelWindow.formattedRemainingTime}',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (returnWindow.delivered) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: returnWindow.eligible
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: returnWindow.eligible
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.autorenew_rounded,
                          size: 14,
                          color: returnWindow.eligible
                              ? const Color(0xFF15803D)
                              : const Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            returnWindow.eligible
                                ? 'Return & Exchange Open • ${returnWindow.daysRemaining}d left (until ${OrderReturnExchangeWindow.formatShortDate(returnWindow.endsAt)})'
                                : 'Return & Exchange Window Closed',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: returnWindow.eligible
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Bottom Total + Quick Actions + View Summary Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$skuCount item${skuCount == 1 ? '' : 's'} ($unitCount pack${unitCount == 1 ? '' : 's'})',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        Text(
                          '₹${grandTotal.toStringAsFixed(2)}',
                          style: GoogleFonts.poppins(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (order.resolvedCanAcknowledge)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () =>
                                _showAcknowledgeDeliveryDialog(context, order),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: const Color(0xFF059669)),
                              ),
                              child: Text(
                                'Acknowledge Delivery',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF047857),
                                ),
                              ),
                            ),
                          ),
                        if (cancelWindow.eligible)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () async {
                              final cancelled =
                                  await showCancelOrderBottomSheet(
                                context,
                                orderno: (order.orderno ?? '').toString(),
                                orderId: order.id,
                                cancelWindow: cancelWindow,
                              );
                              if (cancelled == true && context.mounted) {
                                await Provider.of<OrderHistoryProvider>(
                                  context,
                                  listen: false,
                                ).orderHistory(context: context);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: const Color(0xFFDC2626)),
                              ),
                              child: Text(
                                'Cancel Order',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFDC2626),
                                ),
                              ),
                            ),
                          )
                        else if (returnWindow.delivered &&
                            returnWindow.eligible)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ReturnRequestScreen(
                                    orderId: order.id ?? 0,
                                    orderno: (order.orderno ?? '').toString(),
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: const Color(0xFF16A34A)),
                              ),
                              child: Text(
                                'Return / Exchange',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View Summary',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: AppColors.primaryColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
        title: Consumer<OrderHistoryProvider>(
          builder: (context, prov, _) {
            final count = prov.orderHistoryModel?.data?.length ?? 0;
            return Row(
              children: [
                Text(
                  'My Orders',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      '$count',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Orders',
            icon: const Icon(Icons.refresh_rounded,
                size: 22, color: Color(0xFF64748B)),
            onPressed: () {
              Provider.of<OrderHistoryProvider>(context, listen: false)
                  .orderHistory(context: context);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Consumer<OrderHistoryProvider>(
        builder: (context, provider, child) {
          if (provider.loadingOrderHistory) {
            return const Center(child: CircularProgressIndicatorWidget());
          }

          if (provider.orderHistoryModel == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_off_rounded,
                        size: 56, color: AppColors.primaryColor.withOpacity(0.6)),
                    const SizedBox(height: 14),
                    Text(
                      'Unable to load orders',
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Please check your internet connection and try again.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: () => provider.orderHistory(context: context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text('Retry',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            );
          }

          final orders = provider.orderHistoryModel?.data ?? [];
          if (orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF2F2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.inventory_2_outlined,
                          size: 42, color: AppColors.primaryColor),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'No Orders Yet',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'When you place a factory direct order, it will appear here with live tracking and invoice details.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primaryColor,
            onRefresh: () => provider.orderHistory(context: context),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemCount: orders.length,
              itemBuilder: (context, index) =>
                  _buildOrderCard(context, orders[index]),
            ),
          );
        },
      ),
    );
  }
}

String formatDate(String date) {
  final parsed = DateTime.tryParse(date);
  return parsed != null ? parsed.toLocal().toString().split(' ')[0] : '';
}
