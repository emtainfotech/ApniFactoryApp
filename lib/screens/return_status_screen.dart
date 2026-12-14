import 'package:apni_factory/api_services/return_api_service.dart';
import 'package:apni_factory/model/return_request_model.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ReturnStatusScreen extends StatefulWidget {
  final String rmaOrId;

  const ReturnStatusScreen({super.key, required this.rmaOrId});

  @override
  State<ReturnStatusScreen> createState() => _ReturnStatusScreenState();
}

class _ReturnStatusScreenState extends State<ReturnStatusScreen> {
  bool _loading = true;
  ReturnRequestModel? _rma;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rawUid = await SharedPref.getUserLoginId();
    final int customerId = int.tryParse(rawUid) ?? 0;
    final detail = await ReturnApiService.fetchReturnDetail(
      rmaOrId: widget.rmaOrId,
      customerId: customerId,
    );
    if (!mounted) return;
    setState(() {
      _rma = detail;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0.5,
        title: Text(
          _rma?.rmaNumber ?? widget.rmaOrId,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF111827),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _rma == null
                ? const Center(child: Text('Unable to load return details.'))
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummaryCard(_rma!),
                        const SizedBox(height: 12),
                        if (_rma!.refund != null) ...[
                          _buildRefundCard(_rma!.refund!),
                          const SizedBox(height: 12),
                        ],
                        if (_rma!.replacement != null) ...[
                          _buildReplacementCard(_rma!.replacement!),
                          const SizedBox(height: 12),
                        ],
                        if (_rma!.shipments.isNotEmpty) ...[
                          _buildShipmentsCard(_rma!.shipments),
                          const SizedBox(height: 12),
                        ],
                        _buildItemsCard(_rma!),
                        const SizedBox(height: 12),
                        _buildTimelineCard(_rma!),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildSummaryCard(ReturnRequestModel r) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                r.rmaNumber,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryColor,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  r.formattedStatus,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _kv('Order Number', '#${r.orderno}'),
          _kv('Resolution Type', r.returnType.toUpperCase()),
          _kv('Reason', r.reasonLabel),
          _kv('Return Qty / Value',
              '${r.totalReturnQty} unit(s) • ₹${r.totalReturnAmount.toStringAsFixed(2)}'),
          if ((r.rejectionReason ?? '').isNotEmpty)
            _kv('Rejection Note', r.rejectionReason!, valueColor: Colors.red),
        ],
      ),
    );
  }

  Widget _buildRefundCard(Map<String, dynamic> ref) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Refund Details',
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF166534),
            ),
          ),
          const SizedBox(height: 6),
          _kv('Refund Ref', (ref['refund_ref'] ?? '').toString()),
          _kv('Amount', '₹${ref['refund_amount'] ?? 0}'),
          _kv('Mode / Gateway', (ref['refund_mode'] ?? '').toString().toUpperCase()),
          if ((ref['gateway_refund_id'] ?? '').toString().isNotEmpty)
            _kv('Gateway Ref', ref['gateway_refund_id'].toString()),
          _kv('Status', (ref['status'] ?? '').toString().toUpperCase()),
        ],
      ),
    );
  }

  Widget _buildReplacementCard(Map<String, dynamic> rep) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Replacement Shipment',
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E40AF),
            ),
          ),
          const SizedBox(height: 6),
          _kv('Replacement Ref', (rep['replacement_ref'] ?? '').toString()),
          _kv('Status', (rep['status'] ?? '').toString().toUpperCase()),
          if ((rep['transporter_name'] ?? '').toString().isNotEmpty)
            _kv('Transporter', rep['transporter_name'].toString()),
          if ((rep['lr_awb_number'] ?? '').toString().isNotEmpty)
            _kv('LR / AWB', rep['lr_awb_number'].toString()),
        ],
      ),
    );
  }

  Widget _buildShipmentsCard(List<Map<String, dynamic>> shipments) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reverse Pickup Logistics',
              style: GoogleFonts.poppins(
                  fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...shipments.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Courier', (s['courier_name'] ?? '-').toString()),
                    _kv('LR / AWB No', (s['awb_lr_number'] ?? 'Pending').toString()),
                    _kv('Stage', (s['status'] ?? '-').toString().toUpperCase()),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildItemsCard(ReturnRequestModel r) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Returned Items & Pack Sizes',
              style: GoogleFonts.poppins(
                  fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...r.items.map((item) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName,
                              style: GoogleFonts.poppins(
                                  fontSize: 12.5, fontWeight: FontWeight.w600)),
                          Text(
                            'Size: ${item.packSize} • Shade: ${item.color} • Returning ${item.returnQty} of ${item.orderedQty}',
                            style: GoogleFonts.poppins(
                                fontSize: 11, color: const Color(0xFF6B7280)),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${item.lineTotal.toStringAsFixed(2)}',
                      style: GoogleFonts.poppins(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(ReturnRequestModel r) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Status Timeline',
              style: GoogleFonts.poppins(
                  fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          ...r.statusHistory.map((h) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.fiber_manual_record,
                        size: 12, color: AppColors.primaryColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.toStatus.replaceAll('_', ' '),
                            style: GoogleFonts.poppins(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          if ((h.remarks ?? '').isNotEmpty)
                            Text(
                              h.remarks!,
                              style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: const Color(0xFF4B5563)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _kv(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 11.5, color: const Color(0xFF6B7280))),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: valueColor ?? const Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
