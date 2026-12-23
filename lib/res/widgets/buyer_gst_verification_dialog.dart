import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/get_profile_model.dart';
import 'package:apni_factory/model/gst_verification_model.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Enforces mandatory verified 15-digit buyer GSTIN before checkout or order creation.
/// Returns `true` if the buyer's GST is verified & synced with Backend/Admin/CRM.
Future<bool> ensureBuyerGstVerifiedForCheckout(BuildContext context) async {
  final profile = await CreatorApiServices.getProfileDetails(context);
  if (!context.mounted) return false;
  if (profile?.data?.isGstVerified == true) {
    return true;
  }

  return await showBuyerGstVerificationDialog(
    context,
    initialGst: profile?.data?.gstorpan ?? '',
  );
}

Future<bool> showBuyerGstVerificationDialog(
  BuildContext context, {
  String initialGst = '',
}) async {
  final bool? res = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BuyerGstVerificationSheet(initialGst: initialGst),
  );
  return res == true;
}

class _BuyerGstVerificationSheet extends StatefulWidget {
  final String initialGst;

  const _BuyerGstVerificationSheet({required this.initialGst});

  @override
  State<_BuyerGstVerificationSheet> createState() =>
      _BuyerGstVerificationSheetState();
}

class _BuyerGstVerificationSheetState
    extends State<_BuyerGstVerificationSheet> {
  late final TextEditingController _gstController;
  bool _verifying = false;
  String? _errorMsg;
  GstDetails? _verifiedDetails;

  @override
  void initState() {
    super.initState();
    _gstController =
        TextEditingController(text: widget.initialGst.trim().toUpperCase());
  }

  @override
  void dispose() {
    _gstController.dispose();
    super.dispose();
  }

  Future<void> _verifyAndSync() async {
    final String gst = _gstController.text.trim().toUpperCase();
    if (!Data.gstRegex.hasMatch(gst)) {
      setState(() {
        _errorMsg =
            'Enter a valid 15-character GSTIN (e.g. 08AAACA3622K1ZV). Mandatory for B2B orders.';
      });
      return;
    }

    setState(() {
      _verifying = true;
      _errorMsg = null;
    });

    try {
      final GstVerificationModel? resp =
          await CreatorApiServices.gstVerificationDetails(
        context,
        gstNumber: gst,
        saveForCustomer: true,
        requireGstin: true,
      );

      if (!mounted) return;
      if (resp != null && (resp.status == true || resp.code == 100)) {
        setState(() {
          _verifying = false;
          _verifiedDetails = resp.data?.data ?? GstDetails(gstin: gst, status: 'Active');
          _errorMsg = null;
        });
      } else {
        setState(() {
          _verifying = false;
          _errorMsg = (resp?.msg != null && resp!.msg!.trim().isNotEmpty)
              ? resp.msg!
              : 'GST verification failed. Please check your 15-digit GSTIN and retry.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _errorMsg = 'Unable to connect to GST verification service right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.primaryColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GST Verification Mandatory',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondaryColor,
                            ),
                          ),
                          Text(
                            'Verify your 15-digit GSTIN once before placing B2B orders.',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _verifying ? null : () => Navigator.pop(context, false),
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _gstController,
                  enabled: _verifiedDetails == null && !_verifying,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 15,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                  ),
                  decoration: InputDecoration(
                    labelText: '15-Digit Buyer GSTIN *',
                    hintText: '08AAACA3622K1ZV',
                    counterText: '',
                    prefixIcon: const Icon(Icons.receipt_long_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                  ),
                ),
                if (_errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMsg!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFFB91C1C),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_verifiedDetails != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.verified_rounded, color: Color(0xFF16A34A), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'GSTIN Verified & Saved',
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if ((_verifiedDetails!.legalName ?? '').isNotEmpty)
                          Text(
                            'Legal Name: ${_verifiedDetails!.legalName}',
                            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        if ((_verifiedDetails!.businessName ?? '').isNotEmpty)
                          Text(
                            'Trade Name: ${_verifiedDetails!.businessName}',
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                        if ((_verifiedDetails!.address?.full ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Address: ${_verifiedDetails!.address!.full}',
                              style: GoogleFonts.poppins(fontSize: 11.5, color: const Color(0xFF475569)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: _verifiedDetails == null
                      ? ElevatedButton(
                          onPressed: _verifying ? null : _verifyAndSync,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _verifying
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Verify GST & Continue',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context, true),
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: Text(
                            'Proceed to Checkout',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
