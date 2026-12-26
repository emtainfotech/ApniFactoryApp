import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/product_cart_stepper_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

/// Strips any trailing parenthesized color/shade suffix such as "Product (Red)"
/// so product titles stay clean when a shade color swatch is already shown.
String stripParenthesizedColor(String rawName, [String? rawColor]) {
  final String name = rawName.trim();
  if (name.isEmpty) return name;

  final String shade = (rawColor ?? '').trim();
  if (shade.isNotEmpty) {
    final String suffix = ' ($shade)';
    if (name.toLowerCase().endsWith(suffix.toLowerCase())) {
      return name.substring(0, name.length - suffix.length).trimRight();
    }
    final String tightSuffix = '($shade)';
    if (name.toLowerCase().endsWith(tightSuffix.toLowerCase())) {
      return name.substring(0, name.length - tightSuffix.length).trimRight();
    }
  }
  return name;
}

/// Formats bracketed pipe sizes like "8 (200)" or "1/2\" (15 mm)" into "8 inch / 200 mm".
String formatPipeSizeDisplay(String raw, {String? sizeInch, String? sizeMm}) {
  final String clean = raw.trim();
  final String inchStr = (sizeInch ?? '').trim();
  final String mmStr = (sizeMm ?? '').trim();

  if (clean.isEmpty && (inchStr.isNotEmpty || mmStr.isNotEmpty)) {
    if (inchStr.isNotEmpty && mmStr.isNotEmpty) {
      final String normInch = inchStr.toLowerCase().contains('inch')
          ? inchStr
          : '${inchStr.replaceAll(RegExp(r'"$'), '').trim()} inch';
      final String normMm = mmStr.toLowerCase().contains('mm') ? mmStr : '$mmStr mm';
      return '$normInch / $normMm';
    }
    return inchStr.isNotEmpty ? inchStr : mmStr;
  }
  if (clean.isEmpty) return '';

  // Already slash-separated inch / mm
  final slashMatch = RegExp(
    r'^([0-9]+(?:\s+[0-9]+\/[0-9]+|\/[0-9]+|\.[0-9]+)?(?:\s*x\s*[0-9]+(?:\s+[0-9]+\/[0-9]+|\/[0-9]+|\.[0-9]+)?)?)\s*(?:"|inch(?:es)?|in)?\s*\/\s*([0-9]+(?:\.[0-9]+)?(?:\s*x\s*[0-9]+(?:\.[0-9]+)?)?)\s*mm\b(.*)$',
    caseSensitive: false,
  ).firstMatch(clean);
  if (slashMatch != null) {
    final String i = (slashMatch.group(1) ?? '').trim();
    final String m = (slashMatch.group(2) ?? '').replaceAll(RegExp(r'\s*x\s*', caseSensitive: false), 'x').trim();
    final String tail = (slashMatch.group(3) ?? '').trim();
    final String base = '$i inch / $m mm';
    return tail.isNotEmpty ? '$base $tail' : base;
  }

  // Explicit bracketed mm e.g. `1/2" (15 mm)`, `4" (SWR/Eco) (110 mm)`
  final explicitMatch = RegExp(
    r'^([0-9]+(?:\s+[0-9]+\/[0-9]+|\/[0-9]+|\.[0-9]+)?(?:\s*x\s*[0-9]+(?:\s+[0-9]+\/[0-9]+|\/[0-9]+|\.[0-9]+)?)?)\s*(?:"|inch(?:es)?|in)?(?:\s*\(([^)]+)\))?\s*\(\s*([0-9]+(?:\.[0-9]+)?(?:\s*x\s*[0-9]+(?:\.[0-9]+)?)?)\s*mm\s*\)(.*)$',
    caseSensitive: false,
  ).firstMatch(clean);
  if (explicitMatch != null) {
    final String i = (explicitMatch.group(1) ?? '').trim();
    final String tag = (explicitMatch.group(2) ?? '').trim();
    final String m = (explicitMatch.group(3) ?? '').replaceAll(RegExp(r'\s*x\s*', caseSensitive: false), 'x').trim();
    final String tail = (explicitMatch.group(4) ?? '').trim();
    String base = '$i inch / $m mm';
    if (tag.isNotEmpty) base += ' ($tag)';
    return tail.isNotEmpty ? '$base $tail' : base;
  }

  // Bare numeric bracketed mm e.g. `8 (200)`, `6 (160)`, `4 (110)`
  final bareMatch = RegExp(
    r'^([0-9]+(?:\s+[0-9]+\/[0-9]+|\/[0-9]+|\.[0-9]+)?)\s*(?:"|inch(?:es)?|in)?\s*\(\s*([0-9]{2,3}(?:\.[0-9]+)?)\s*\)(.*)$',
    caseSensitive: false,
  ).firstMatch(clean);
  if (bareMatch != null) {
    final double mmNum = double.tryParse(bareMatch.group(2) ?? '') ?? 0;
    if (mmNum >= 10 && mmNum <= 1000) {
      final String i = (bareMatch.group(1) ?? '').trim();
      final String tail = (bareMatch.group(3) ?? '').trim();
      final String base = '$i inch / ${bareMatch.group(2)} mm';
      return tail.isNotEmpty ? '$base $tail' : base;
    }
  }

  return clean;
}

/// Formats a pack size label with its BoxPacking piece count cleanly (e.g. "900 ML BASES • 6 Pcs").
String formatPackSizeWithPcs(String packSize, int? packPcs) {
  final String cleanSize = formatPipeSizeDisplay(packSize);
  final int pcs = packPcs ?? 0;
  if (cleanSize.isEmpty) {
    return pcs > 0 ? '$pcs ${pcs == 1 ? 'Pc' : 'Pcs'}' : '';
  }
  if (pcs <= 0) return cleanSize;
  if (RegExp(r'\b\d+\s*pc', caseSensitive: false).hasMatch(cleanSize)) {
    return cleanSize;
  }
  return '$cleanSize • $pcs ${pcs == 1 ? 'Pc' : 'Pcs'}';
}

/// Formats a standalone separate-line box quantity subtitle such as "(6 pcs/ box)".
String formatBoxPcsSubtitle(int? packPcs) {
  final int pcs = packPcs ?? 0;
  if (pcs <= 0) return '';
  return '($pcs ${pcs == 1 ? 'pc' : 'pcs'}/ box)';
}

/// Splits a raw or structured price+pack payload into distinct lines:
/// [priceText] ("₹25.00"), [packSizeText] ("1 Ltr"), and [boxPcsText] ("(6 pcs/ box)").
({String priceText, String packSizeText, String boxPcsText}) splitPriceAndPackInfo({
  dynamic rawPrice,
  num? unitPrice,
  String? packSize,
  int? packPcs,
}) {
  String priceText = '';
  String resolvedSize = (packSize ?? '').trim();
  int? resolvedPcs = (packPcs != null && packPcs > 0) ? packPcs : null;

  if (unitPrice != null && unitPrice > 0) {
    priceText = '₹${unitPrice.toStringAsFixed(2)}';
  }

  final String raw = (rawPrice ?? '').toString().trim();
  if (raw.isNotEmpty) {
    final match = RegExp(
      r'^(?:Rs\.?|₹|\$)?\s*([0-9]+(?:\.[0-9]+)?)\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(raw);

    if (match != null) {
      final num? parsedNum = num.tryParse(match.group(1) ?? '');
      if (priceText.isEmpty && parsedNum != null) {
        priceText = '₹${parsedNum.toStringAsFixed(2)}';
      }
      String trailing = (match.group(2) ?? '').trim();
      if (trailing.startsWith('(') && trailing.endsWith(')') && trailing.length >= 2) {
        trailing = trailing.substring(1, trailing.length - 1).trim();
      }
      if (trailing.isNotEmpty) {
        final pcsMatch = RegExp(
          r'^\s*(\d+)\s*pc[s]?\s*(?:/\s*box)?\s*$',
          caseSensitive: false,
        ).firstMatch(trailing);
        if (pcsMatch != null) {
          resolvedPcs ??= int.tryParse(pcsMatch.group(1) ?? '');
        } else if (resolvedSize.isEmpty) {
          resolvedSize = trailing;
        }
      }
    } else if (priceText.isEmpty) {
      priceText = raw;
    }
  }

  if (priceText.isEmpty) {
    priceText = '₹0.00';
  }

  final String boxPcsText = formatBoxPcsSubtitle(resolvedPcs);
  return (
    priceText: priceText,
    packSizeText: formatPipeSizeDisplay(resolvedSize),
    boxPcsText: boxPcsText,
  );
}

class ProductPackOption {
  final int? attributeId;
  final String packSize;
  final int? packPcs;
  final String? variantSpec;
  final String? itemCode;
  final num price;
  final num? oldPrice;

  const ProductPackOption({
    this.attributeId,
    required this.packSize,
    this.packPcs,
    this.variantSpec,
    this.itemCode,
    required this.price,
    this.oldPrice,
  });
}

class ProductSizePickerSheet {
  static Future<void> show({
    required BuildContext context,
    required int productId,
    required String brandId,
    required String productName,
    String? imageUrl,
    String? companyName,
    String? companyLocation,
    String? colorId,
    String? shadeHex,
    String? shadeImage,
    String? shadeName,
    int? selectedAttributeId,
    List<ProductPackOption> options = const [],
    ValueChanged<ProductPackOption>? onOptionSelected,
    VoidCallback? onVisitFactory,
    bool isHomeScreen = false,
    bool isPurchasable = true,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return _ProductSizePickerContent(
          productId: productId,
          brandId: brandId,
          productName: stripParenthesizedColor(productName, shadeName),
          imageUrl: imageUrl,
          companyName: companyName,
          companyLocation: companyLocation,
          colorId: colorId,
          shadeHex: shadeHex,
          shadeImage: shadeImage,
          shadeName: shadeName,
          selectedAttributeId: selectedAttributeId,
          initialOptions: options,
          onOptionSelected: onOptionSelected,
          onVisitFactory: onVisitFactory,
          isHomeScreen: isHomeScreen,
          isPurchasable: isPurchasable,
        );
      },
    );
  }
}

class _ProductSizePickerContent extends StatefulWidget {
  final int productId;
  final String brandId;
  final String productName;
  final String? imageUrl;
  final String? companyName;
  final String? companyLocation;
  final String? colorId;
  final String? shadeHex;
  final String? shadeImage;
  final String? shadeName;
  final int? selectedAttributeId;
  final List<ProductPackOption> initialOptions;
  final ValueChanged<ProductPackOption>? onOptionSelected;
  final VoidCallback? onVisitFactory;
  final bool isHomeScreen;
  final bool isPurchasable;

  const _ProductSizePickerContent({
    required this.productId,
    required this.brandId,
    required this.productName,
    this.imageUrl,
    this.companyName,
    this.companyLocation,
    this.colorId,
    this.shadeHex,
    this.shadeImage,
    this.shadeName,
    this.selectedAttributeId,
    required this.initialOptions,
    this.onOptionSelected,
    this.onVisitFactory,
    this.isHomeScreen = false,
    this.isPurchasable = true,
  });

  @override
  State<_ProductSizePickerContent> createState() =>
      _ProductSizePickerContentState();
}

class _ProductSizePickerContentState extends State<_ProductSizePickerContent> {
  late List<ProductPackOption> _options;
  int? _activeAttrId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _options = List<ProductPackOption>.from(widget.initialOptions);
    _activeAttrId = widget.selectedAttributeId ??
        (_options.isNotEmpty ? _options.first.attributeId : null);

    if (widget.productId > 0 &&
        (_options.isEmpty || _options.any((o) => o.packPcs == null))) {
      _loading = _options.isEmpty;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fetchOptions());
    }
  }

  Future<void> _fetchOptions() async {
    try {
      final detail = await CreatorApiServices.producDetailsDetails(
        context,
        productid: widget.productId.toString(),
        colorid: (widget.colorId ?? '0').trim().isNotEmpty
            ? widget.colorId!.trim()
            : '0',
      );
      if (!mounted) return;
      final attrs = detail?.data?.attributes ?? [];
      final List<ProductPackOption> loaded = [];
      final Set<int> seenIds = {};
      for (final a in attrs) {
        final int aid = a.attributeid ?? 0;
        if (aid <= 0 || seenIds.contains(aid)) continue;
        seenIds.add(aid);
        final String box = formatPipeSizeDisplay(
          (a.boxpacking ?? '').trim(),
          sizeInch: a.sizeInch,
          sizeMm: a.sizeMm,
        );
        final String label = box.isNotEmpty
            ? box
            : ((a.quantity ?? 0) > 0 ? '${a.quantity} Pcs' : 'Standard Pack');
        loaded.add(ProductPackOption(
          attributeId: aid,
          packSize: label,
          packPcs: a.quantity,
          variantSpec: a.variantSpec,
          itemCode: a.itemCode,
          price: a.price ?? 0,
          oldPrice: a.oldprice,
        ));
      }
      setState(() {
        if (loaded.isNotEmpty || _options.isEmpty) {
          _options = loaded;
        }
        if (_activeAttrId == null && _options.isNotEmpty) {
          _activeAttrId = _options.first.attributeId;
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Color _parseColor(String raw) {
    try {
      String hex = raw.replaceFirst('#', '').trim();
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String resolvedImage =
        AppAssetImage.buildStorageImageUrl(widget.imageUrl);
    final String shadeHex = (widget.shadeHex ?? '').trim();
    final String shadeImg = (widget.shadeImage ?? '').trim();
    final bool hasShadeSwatch =
        shadeHex.startsWith('#') || (shadeHex.length == 6) || shadeImg.isNotEmpty;
    final String companyLabel = (widget.companyName ?? '').trim();
    final String locationLabel = (widget.companyLocation ?? '').trim();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Rich Product Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (resolvedImage.isNotEmpty)
                  Container(
                    width: 54,
                    height: 54,
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: AppNetworkImage(
                      imageUrl: resolvedImage,
                      width: 46,
                      height: 46,
                      fit: BoxFit.contain,
                      fallbackIcon: Icons.format_paint_outlined,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.isHomeScreen && companyLabel.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                      color: const Color(0xFFFED7AA)),
                                ),
                                child: Text(
                                  locationLabel.isNotEmpty
                                      ? '$companyLabel • $locationLabel'
                                      : companyLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFC2410C),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Text(
                        widget.productName.isNotEmpty
                            ? widget.productName
                            : 'Select Pack Size',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondaryColor,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (hasShadeSwatch) ...[
                            Container(
                              width: 14,
                              height: 14,
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.all(1),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(3.5),
                                border: Border.all(
                                    color: const Color(0xFF9CA3AF), width: 0.9),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2.5),
                                child: (shadeHex.startsWith('#') ||
                                        shadeHex.length == 6)
                                    ? Container(color: _parseColor(shadeHex))
                                    : AppNetworkImage(
                                        imageUrl:
                                            AppAssetImage.buildStorageImageUrl(
                                                shadeImg),
                                        width: 12,
                                        height: 12,
                                        fit: BoxFit.cover,
                                        fallbackIcon: Icons.palette_outlined,
                                      ),
                              ),
                            ),
                          ],
                          Expanded(
                            child: Text(
                              _loading
                                  ? 'Loading available sizes...'
                                  : '${_options.length} ${_options.length == 1 ? 'Pack Size' : 'Pack Sizes'} Available',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF6B7280),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      size: 20, color: Color(0xFF6B7280)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const Divider(height: 18, color: Color(0xFFF1F5F9)),

            if (!widget.isPurchasable)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 16, color: Color(0xFF92400E)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Currently Unavailable — Displayed for preview only and cannot be purchased right now.',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primaryColor,
                  ),
                ),
              )
            else if (_options.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No pack sizes available right now.',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.46,
                ),
                child: Consumer<CartScreenProvider>(
                  builder: (context, cartProv, _) {
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: _options.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final opt = _options[idx];
                        final int? aid = opt.attributeId;
                        final int cartQty = (aid != null && aid > 0)
                            ? cartProv.getProductAttributeCartQty(
                                widget.productId,
                                attributeId: aid,
                              )
                            : 0;
                        final bool isSelected =
                            cartQty > 0 || opt.attributeId == _activeAttrId;
                        final num oldP = opt.oldPrice ?? 0;
                        final bool hasDiscount =
                            oldP > opt.price && opt.price > 0;
                        final int discountPct = hasDiscount
                            ? (((oldP - opt.price) / oldP) * 100).round()
                            : 0;

                        return InkWell(
                          onTap: () {
                            setState(() => _activeAttrId = opt.attributeId);
                            widget.onOptionSelected?.call(opt);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: cartQty > 0
                                  ? const Color(0xFFF0FDF4)
                                  : (isSelected
                                      ? AppColors.primaryColor.withOpacity(0.05)
                                      : const Color(0xFFFAFAFA)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: cartQty > 0
                                    ? const Color(0xFF16A34A)
                                    : (isSelected
                                        ? AppColors.primaryColor
                                        : const Color(0xFFE5E7EB)),
                                width: isSelected ? 1.2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              opt.packSize,
                                              style: GoogleFonts.poppins(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.secondaryColor,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (hasDiscount &&
                                              discountPct > 0) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                      vertical: 1.5),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF16A34A),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '$discountPct% OFF',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Text(
                                            opt.price > 0
                                                ? '₹${opt.price.toStringAsFixed(2)}'
                                                : 'Factory Rate',
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primaryColor,
                                            ),
                                          ),
                                          if (hasDiscount) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              '₹${oldP.toStringAsFixed(2)}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                                color: const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if ((opt.packPcs ?? 0) > 0)
                                        Text(
                                          formatBoxPcsSubtitle(opt.packPcs),
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF4B5563),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ProductCartStepperButton(
                                  productId: widget.productId,
                                  brandId: (widget.brandId.isNotEmpty &&
                                          widget.brandId != '0')
                                      ? widget.brandId
                                      : '1',
                                  attributeId: (aid != null && aid > 0)
                                      ? aid.toString()
                                      : null,
                                  isPurchasable: widget.isPurchasable,
                                  onAdded: () {
                                    if (mounted) {
                                      setState(() => _activeAttrId = aid);
                                    }
                                    widget.onOptionSelected?.call(opt);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

            const SizedBox(height: 12),

            // Footer Bar (Home Screen shows Factory Store shortcut alongside Done)
            Consumer<CartScreenProvider>(
              builder: (context, cartProv, _) {
                final int totalInCart =
                    cartProv.getProductCartQty(widget.productId);
                return Row(
                  children: [
                    if (widget.isHomeScreen && widget.onVisitFactory != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            widget.onVisitFactory!();
                          },
                          icon: const Icon(Icons.storefront_outlined,
                              size: 16, color: Color(0xFFEA580C)),
                          label: Text(
                            'Factory & Shades',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFEA580C),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            side: const BorderSide(color: Color(0xFFFED7AA)),
                            backgroundColor: const Color(0xFFFFF7ED),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    if (widget.isHomeScreen && widget.onVisitFactory != null)
                      const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: totalInCart > 0
                              ? const Color(0xFF16A34A)
                              : AppColors.secondaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          totalInCart > 0
                              ? 'Done ($totalInCart Added)'
                              : 'Close',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
