import 'package:apni_factory/api_services/return_api_service.dart';
import 'package:apni_factory/model/order_window_models.dart';
import 'package:apni_factory/utils/cross_file_image.dart';
import 'package:apni_factory/model/return_request_model.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/screens/return_status_screen.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

class ReturnRequestScreen extends StatefulWidget {
  final int orderId;
  final String orderno;

  const ReturnRequestScreen({
    super.key,
    required this.orderId,
    required this.orderno,
  });

  @override
  State<ReturnRequestScreen> createState() => _ReturnRequestScreenState();
}

class _ReturnRequestScreenState extends State<ReturnRequestScreen> {
  bool _loading = true;
  bool _submitting = false;
  String? _loadError;

  ReturnOrderEligibility? _eligibility;
  List<ReturnPolicyReason> _policies = [];

  final Map<String, int> _selectedQuantities = {};
  String _returnType = 'refund';
  String? _selectedReasonCode;

  final TextEditingController _remarksCtrl = TextEditingController();
  final TextEditingController _batchCtrl = TextEditingController();
  final TextEditingController _mfgCtrl = TextEditingController();
  final TextEditingController _shadeCtrl = TextEditingController();

  final List<XFile> _evidenceFiles = [];
  final ImagePicker _picker = ImagePicker();
  late final String _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'ret-${widget.orderno}-${DateTime.now().millisecondsSinceEpoch}';
    _loadData();
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    _batchCtrl.dispose();
    _mfgCtrl.dispose();
    _shadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    final rawUid = await SharedPref.getUserLoginId();
    final int? customerId = int.tryParse(rawUid);

    final results = await Future.wait([
      ReturnApiService.fetchOrderEligibility(
        orderno: widget.orderno,
        orderId: widget.orderId,
        customerId: customerId,
      ),
      ReturnApiService.fetchPolicies(),
    ]);

    if (!mounted) return;
    final eligibility = results[0] as ReturnOrderEligibility?;
    final policies = results[1] as List<ReturnPolicyReason>;

    setState(() {
      _eligibility = eligibility;
      _policies = policies;
      _loading = false;
      if (eligibility == null) {
        _loadError = 'Unable to load eligible return items for this order.';
      }
      final firstEligible = policies.where((p) => p.eligible).toList();
      if (firstEligible.isNotEmpty && _selectedReasonCode == null) {
        _selectedReasonCode = firstEligible.first.code;
      }
    });
  }

  Future<void> _pickImages() async {
    if (_evidenceFiles.length >= 5) {
      _showSnack('Maximum 5 photos/files can be attached.', isError: true);
      return;
    }
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    if (picked.isEmpty) return;
    setState(() {
      for (final x in picked) {
        if (_evidenceFiles.length < 5) {
          _evidenceFiles.add(x);
        }
      }
    });
  }

  Future<void> _pickVideo() async {
    final picked = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 45),
    );
    if (picked == null) return;
    setState(() {
      _evidenceFiles.add(picked);
    });
  }

  double get _estimatedAmount {
    if (_eligibility == null) return 0;
    double total = 0;
    for (final item in _eligibility!.items) {
      final qty = _selectedQuantities[item.itemKey] ?? 0;
      if (qty > 0 && item.purchasedQty > 0) {
        total += (item.lineTotal / item.purchasedQty) * qty;
      }
    }
    return total;
  }

  int get _selectedTotalQty =>
      _selectedQuantities.values.fold(0, (sum, q) => sum + q);

  Future<void> _submit() async {
    if (_eligibility == null || !_eligibility!.eligible) {
      _showSnack(_eligibility?.reason ?? 'Order is not eligible for return.',
          isError: true);
      return;
    }

    final selectedItems = <Map<String, dynamic>>[];
    for (final item in _eligibility!.items) {
      final qty = _selectedQuantities[item.itemKey] ?? 0;
      if (qty > 0) {
        selectedItems.add({
          'item_key': item.itemKey,
          'order_detail_id': item.orderDetailId,
          'product_id': item.productId,
          'product_attributes_id': item.productAttributesId,
          'pack_size': item.packSize,
          'color': item.color,
          'return_qty': qty,
        });
      }
    }

    if (selectedItems.isEmpty) {
      _showSnack('Select at least one product & pack size quantity to return.',
          isError: true);
      return;
    }

    if (_selectedReasonCode == null || _selectedReasonCode!.isEmpty) {
      _showSnack('Please select a return reason.', isError: true);
      return;
    }

    final rawUid = await SharedPref.getUserLoginId();
    final int customerId = int.tryParse(rawUid) ?? 0;
    if (customerId <= 0) {
      _showSnack('Please sign in to submit a return request.', isError: true);
      return;
    }

    setState(() => _submitting = true);

    final res = await ReturnApiService.submitReturnRequest(
      customerId: customerId,
      orderId: _eligibility!.orderId,
      orderno: widget.orderno,
      reasonCode: _selectedReasonCode!,
      returnType: _returnType,
      items: selectedItems,
      remarks: _remarksCtrl.text,
      batchNumber: _batchCtrl.text,
      mfgDate: _mfgCtrl.text,
      shadeCode: _shadeCtrl.text,
      evidenceFiles: _evidenceFiles,
      idempotencyKey: _idempotencyKey,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['ok'] == true && res['data'] is ReturnRequestModel) {
      final ReturnRequestModel created = res['data'] as ReturnRequestModel;
      _showSnack(res['message']?.toString() ?? 'Return request submitted.');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ReturnStatusScreen(rmaOrId: created.rmaNumber),
        ),
      );
    } else {
      _showSnack(
        res['message']?.toString() ?? 'Unable to submit return request.',
        isError: true,
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0.5,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Return & Exchange Items',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111827),
              ),
            ),
            Text(
              'Order #${widget.orderno}',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 48, color: Colors.redAccent),
                        const SizedBox(height: 12),
                        Text(_loadError!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(fontSize: 14)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadData,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPolicyBanner(),
                      const SizedBox(height: 14),
                      _buildSectionTitle(
                          '1. Select Product, Pack Size & Return Quantity'),
                      const SizedBox(height: 8),
                      ..._eligibility!.items.map(_buildItemCard),
                      const SizedBox(height: 16),
                      _buildSectionTitle('2. Preferred Resolution'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTypeChip(
                              label: 'Return (Refund)',
                              value: 'refund',
                              icon: Icons.currency_rupee_rounded,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildTypeChip(
                              label: 'Exchange (Replace)',
                              value: 'replacement',
                              icon: Icons.autorenew_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildSectionTitle('3. Return / Exchange Reason'),
                      const SizedBox(height: 8),
                      ..._policies.map(_buildReasonOption),
                      const SizedBox(height: 16),
                      _buildSectionTitle('4. Photos / Video Proof & Notes'),
                      const SizedBox(height: 8),
                      _buildEvidenceSection(),
                      const SizedBox(height: 14),
                      _buildBatchDetailsCard(),
                    ],
                  ),
                ),
      bottomNavigationBar: _loading || _loadError != null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_selectedTotalQty unit(s) selected',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                          Text(
                            'Est. ₹${_estimatedAmount.toStringAsFixed(2)}',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: (_submitting || !_eligibility!.eligible)
                          ? null
                          : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              'Submit Return / Exchange',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPolicyBanner() {
    final bool ok = _eligibility!.eligible;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ok ? const Color(0xFFFEF2F2) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: ok ? const Color(0xFFFECACA) : const Color(0xFFFED7AA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.verified_user_outlined : Icons.info_outline,
            color: ok ? AppColors.primaryColor : Colors.deepOrange,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ok
                      ? '${_eligibility!.windowDays}-Day Post-Delivery Return & Exchange Window'
                      : 'Return & Exchange Window Notice',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _eligibility!.delivered &&
                          _eligibility!.returnWindowEndsAt != null
                      ? 'Delivered ${OrderReturnExchangeWindow.formatShortDate(_eligibility!.deliveredAt)} • Valid until ${OrderReturnExchangeWindow.formatShortDate(_eligibility!.returnWindowEndsAt)} (${_eligibility!.daysRemaining} ${_eligibility!.daysRemaining == 1 ? 'day' : 'days'} left). ${_eligibility!.reason}'
                      : _eligibility!.reason,
                  style: GoogleFonts.poppins(
                      fontSize: 11.5, color: const Color(0xFF4B5563)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF111827),
      ),
    );
  }

  Widget _buildItemCard(ReturnEligibleItem item) {
    final int selected = _selectedQuantities[item.itemKey] ?? 0;
    final bool canReturn = item.remainingQty > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected > 0
              ? AppColors.primaryColor
              : const Color(0xFFE5E7EB),
          width: selected > 0 ? 1.5 : 1,
        ),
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
                      item.productName,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _tag('Size: ${item.packSize}',
                            const Color(0xFFF3F4F6), const Color(0xFF111827)),
                        if (item.color.isNotEmpty)
                          _tag('Shade: ${item.color}', const Color(0xFFEFF6FF),
                              const Color(0xFF1D4ED8)),
                        _tag(
                            'Ordered: ${item.purchasedQty}',
                            const Color(0xFFF0FDF4),
                            const Color(0xFF15803D)),
                        if (item.alreadyReturnedQty > 0)
                          _tag(
                              'Returned: ${item.alreadyReturnedQty}',
                              const Color(0xFFFEF2F2),
                              const Color(0xFFB91C1C)),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                '₹${item.unitPrice.toStringAsFixed(2)}/u',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF374151),
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                canReturn
                    ? 'Eligible to return: ${item.remainingQty} unit(s)'
                    : 'All units returned',
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: canReturn
                      ? const Color(0xFF4B5563)
                      : Colors.red.shade600,
                ),
              ),
              if (canReturn)
                Row(
                  children: [
                    _qtyBtn(
                      icon: Icons.remove,
                      onTap: selected > 0
                          ? () => setState(() =>
                              _selectedQuantities[item.itemKey] = selected - 1)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '$selected',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: selected > 0
                              ? AppColors.primaryColor
                              : const Color(0xFF6B7280),
                        ),
                      ),
                    ),
                    _qtyBtn(
                      icon: Icons.add,
                      onTap: selected < item.remainingQty
                          ? () => setState(() =>
                              _selectedQuantities[item.itemKey] = selected + 1)
                          : null,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn({required IconData icon, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: onTap != null
              ? AppColors.primaryColor.withOpacity(0.1)
              : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color:
              onTap != null ? AppColors.primaryColor : const Color(0xFF9CA3AF),
        ),
      ),
    );
  }

  Widget _tag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(text,
          style: GoogleFonts.poppins(
              fontSize: 10.5, fontWeight: FontWeight.w600, color: fg)),
    );
  }

  Widget _buildTypeChip({
    required String label,
    required String value,
    required IconData icon,
  }) {
    final bool selected = _returnType == value;
    return InkWell(
      onTap: () => setState(() => _returnType = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryColor.withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                selected ? AppColors.primaryColor : const Color(0xFFE5E7EB),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 18,
                color: selected
                    ? AppColors.primaryColor
                    : const Color(0xFF6B7280)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primaryColor
                      : const Color(0xFF374151),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReasonOption(ReturnPolicyReason r) {
    final bool isSelected = _selectedReasonCode == r.code;
    return Opacity(
      opacity: r.eligible ? 1.0 : 0.65,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color:
                isSelected ? AppColors.primaryColor : const Color(0xFFE5E7EB),
          ),
        ),
        child: RadioListTile<String>(
          value: r.code,
          groupValue: _selectedReasonCode,
          activeColor: AppColors.primaryColor,
          onChanged: r.eligible
              ? (val) => setState(() => _selectedReasonCode = val)
              : (val) => _showSnack(
                    'Not eligible under standard policy: ${r.description}',
                    isError: true,
                  ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  r.label,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _tag(
                r.eligible ? 'Eligible' : 'Not Eligible',
                r.eligible ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                r.eligible ? const Color(0xFF166534) : const Color(0xFF991B1B),
              ),
            ],
          ),
          subtitle: Text(
            r.description,
            style: GoogleFonts.poppins(
                fontSize: 11, color: const Color(0xFF6B7280)),
          ),
          dense: true,
        ),
      ),
    );
  }

  Widget _buildEvidenceSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _remarksCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Describe the issue (damage, box condition, shortage)',
              hintText:
                  'Example: 2 buckets of 20 Ltr White leaked during transit...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(
                    'Add Photos (${_evidenceFiles.length}/5)',
                    style: GoogleFonts.poppins(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickVideo,
                  icon: const Icon(Icons.videocam_outlined, size: 18),
                  label: Text(
                    'Add Video',
                    style: GoogleFonts.poppins(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          if (_evidenceFiles.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _evidenceFiles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final f = _evidenceFiles[idx];
                  final isVideo = f.path.toLowerCase().endsWith('.mp4') ||
                      f.path.toLowerCase().endsWith('.mov');
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 72,
                          height: 72,
                          color: const Color(0xFFF3F4F6),
                          child: isVideo
                              ? const Icon(Icons.play_circle_fill,
                                  color: Colors.black54, size: 32)
                              : CrossFileImage(file: f, fit: BoxFit.cover),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _evidenceFiles.removeAt(idx)),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                                color: Colors.black87, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBatchDetailsCard() {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      backgroundColor: Colors.white,
      collapsedBackgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      title: Text(
        'Optional: Paint / Batch / Shade Info',
        style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: [
        TextField(
          controller: _batchCtrl,
          decoration: const InputDecoration(
            labelText: 'Batch Number',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _mfgCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mfg / Exp Date',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _shadeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Shade Code',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
