import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/order_window_models.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

typedef CancelOrderSubmitFn = Future<Map<String, dynamic>> Function({
  required String orderno,
  int? orderId,
  required int customerId,
  required String reasonCode,
  String? otherReason,
});

/// Opens the 24-hour Order Cancellation modal bottom sheet with common reasons
/// and a required explanation field when "Other" is selected.
Future<bool?> showCancelOrderBottomSheet(
  BuildContext context, {
  required String orderno,
  int? orderId,
  required OrderCancelWindow cancelWindow,
  CancelOrderSubmitFn? onSubmitOverride,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => CancelOrderBottomSheet(
      orderno: orderno,
      orderId: orderId,
      cancelWindow: cancelWindow,
      onSubmitOverride: onSubmitOverride,
    ),
  );
}

class CancelOrderBottomSheet extends StatefulWidget {
  final String orderno;
  final int? orderId;
  final OrderCancelWindow cancelWindow;
  final CancelOrderSubmitFn? onSubmitOverride;

  const CancelOrderBottomSheet({
    super.key,
    required this.orderno,
    this.orderId,
    required this.cancelWindow,
    this.onSubmitOverride,
  });

  @override
  State<CancelOrderBottomSheet> createState() => _CancelOrderBottomSheetState();
}

class _CancelOrderBottomSheetState extends State<CancelOrderBottomSheet> {
  late List<CancelReasonOption> _reasons;
  String? _selectedCode;
  final TextEditingController _whyController = TextEditingController();
  bool _submitting = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _reasons = widget.cancelWindow.commonReasons.isNotEmpty
        ? widget.cancelWindow.commonReasons
        : CancelReasonOption.defaultReasons;
    if (_reasons.isNotEmpty) {
      _selectedCode = _reasons.first.code;
    }
    _refreshServerReasons();
  }

  Future<void> _refreshServerReasons() async {
    if (widget.onSubmitOverride != null) return;
    final fetched = await CreatorApiServices.fetchCancelReasons();
    if (!mounted || fetched.isEmpty) return;
    final parsed = fetched.map(CancelReasonOption.fromJson).toList();
    setState(() {
      _reasons = parsed;
      if (!_reasons.any((r) => r.code == _selectedCode) && _reasons.isNotEmpty) {
        _selectedCode = _reasons.first.code;
      }
    });
  }

  @override
  void dispose() {
    _whyController.dispose();
    super.dispose();
  }

  CancelReasonOption? get _selectedOption {
    for (final r in _reasons) {
      if (r.code == _selectedCode) return r;
    }
    return null;
  }

  Future<void> _handleConfirm() async {
    final option = _selectedOption;
    if (option == null) {
      setState(() => _validationError = 'Please choose a reason to cancel.');
      return;
    }

    final whyText = _whyController.text.trim();
    if (option.requiresOtherText && whyText.length < 3) {
      setState(() {
        _validationError = 'Please explain why you want to cancel this order.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _validationError = null;
    });

    final rawUid = await SharedPref.getUserLoginId();
    final customerId = int.tryParse(rawUid) ?? 0;

    final submitFn = widget.onSubmitOverride ?? CreatorApiServices.cancelOrder;
    final res = await submitFn(
      orderno: widget.orderno,
      orderId: widget.orderId,
      customerId: customerId,
      reasonCode: option.code,
      otherReason: whyText.isNotEmpty ? whyText : null,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['ok'] == true) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green.shade700,
          content: Text(
            res['message']?.toString() ??
                'Order #${widget.orderno} cancelled successfully.',
          ),
        ),
      );
    } else {
      setState(() {
        _validationError =
            res['message']?.toString() ?? 'Unable to cancel this order.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final option = _selectedOption;
    final bool showWhyRequired = option?.requiresOtherText == true;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.cancel_outlined,
                      color: Color(0xFFB91C1C),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cancel Order',
                          style: GoogleFonts.poppins(
                            fontSize: 16.5,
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
                  if (widget.cancelWindow.secondsRemaining > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Text(
                        widget.cancelWindow.formattedRemainingTime,
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Please select a reason for cancellation:',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              ..._reasons.map((r) {
                final bool selected = r.code == _selectedCode;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _submitting
                        ? null
                        : () {
                            setState(() {
                              _selectedCode = r.code;
                              _validationError = null;
                            });
                          },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryColor
                              : const Color(0xFFE5E7EB),
                          width: selected ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: 18,
                            color: selected
                                ? AppColors.primaryColor
                                : const Color(0xFF9CA3AF),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              r.label,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: const Color(0xFF111827),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              Text(
                showWhyRequired
                    ? 'Why are you cancelling? *'
                    : 'Additional details (optional)',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: showWhyRequired
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFF4B5563),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _whyController,
                enabled: !_submitting,
                maxLines: 3,
                minLines: 2,
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
                style: GoogleFonts.poppins(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: showWhyRequired
                      ? 'Please tell us why you want to cancel this order...'
                      : 'Optional note for our team...',
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: showWhyRequired
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFD1D5DB),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppColors.primaryColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    _validationError!,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFB91C1C),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _submitting ? null : () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFD1D5DB)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Keep Order',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF374151),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _handleConfirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Confirm Cancel',
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
