import 'dart:convert';

class ProductDetailModel {
  bool? status;
  int? code;
  String? msg;
  Data? data;

  ProductDetailModel({this.status, this.code, this.msg, this.data});

  ProductDetailModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    code = json['code'];
    msg = json['msg'];
    data = json['data'] != null ? new Data.fromJson(json['data']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['status'] = this.status;
    data['code'] = this.code;
    data['msg'] = this.msg;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class SpecItem {
  String? key;
  String? label;
  String? value;

  SpecItem({this.key, this.label, this.value});

  SpecItem.fromJson(Map<String, dynamic> json) {
    key = json['key']?.toString();
    label = json['label']?.toString();
    value = json['value']?.toString();
  }

  Map<String, dynamic> toJson() {
    return {'key': key, 'label': label, 'value': value};
  }
}

class Data {
  int? id;
  int? productId;
  int? maincategoryId;
  int? categoryId;
  int? subcategoryId;
  String? name;
  String? slug;
  String? title;
  String? image;
  String? description;
  List<String>? multipleimages;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? brandId;
  int? userId;
  String? hsncode;
  num? tax;
  String? catalogueType;
  String? catalogueLabel;
  bool supportsShades = true;
  String? sizeColumnLabel;
  String? pcsColumnLabel;
  List<SpecItem>? specItems;
  List<Attributes>? attributes;
  Sellerdetail? sellerdetail;
  List<Reviewlist>? reviewlist;
  bool? postreview;
  bool? wishlist;
  bool isPurchasable = true;
  List<Relatedproductlist>? relatedproductlist;

  Data(
      {this.id,
      this.productId,
      this.maincategoryId,
      this.categoryId,
      this.subcategoryId,
      this.name,
      this.slug,
      this.title,
      this.image,
      this.description,
      this.multipleimages,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.brandId,
      this.userId,
      this.hsncode,
      this.tax,
      this.attributes,
      this.sellerdetail,
      this.reviewlist,
      this.postreview,
      this.wishlist,
      this.relatedproductlist});

  Data.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    productId = json['product_id'];
    maincategoryId = json['maincategory_id'];
    categoryId = json['category_id'];
    subcategoryId = json['subcategory_id'];
    name = json['name'];
    slug = json['slug'];
    title = json['title'];
    image = json['image'];
    description = json['description'];
    if (json['multipleimages'] is List) {
      multipleimages = (json['multipleimages'] as List)
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
          .toList();
    } else if (json['multipleimages'] is String && (json['multipleimages'] as String).trim().isNotEmpty) {
      try {
        final decoded = jsonDecode((json['multipleimages'] as String).trim());
        if (decoded is List) {
          multipleimages = decoded
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
              .toList();
        } else {
          multipleimages = [];
        }
      } catch (_) {
        multipleimages = (json['multipleimages'] as String)
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
            .toList();
      }
    } else {
      multipleimages = [];
    }
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    brandId = json['brand_id'];
    userId = json['user_id'];
    hsncode = json['hsncode'];
    tax = json['tax'];
    catalogueType = json['catalogue_type']?.toString();
    catalogueLabel = json['catalogue_label']?.toString();
    final rawShades = json['supports_shades'];
    supportsShades = rawShades == null
        ? (catalogueType == null || catalogueType == 'paints')
        : (rawShades is bool
            ? rawShades
            : !['0', 'false', 'no'].contains(rawShades.toString().trim().toLowerCase()));
    sizeColumnLabel = json['size_column_label']?.toString();
    pcsColumnLabel = json['pcs_column_label']?.toString();
    if (json['spec_items'] is List) {
      specItems = (json['spec_items'] as List)
          .whereType<Map>()
          .map((e) => SpecItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (json['attributes'] != null) {
      attributes = <Attributes>[];
      json['attributes'].forEach((v) {
        attributes!.add(new Attributes.fromJson(v));
      });
    }
    sellerdetail = json['sellerdetail'] != null
        ? new Sellerdetail.fromJson(json['sellerdetail'])
        : null;
    if (json['reviewlist'] != null) {
      reviewlist = <Reviewlist>[];
      json['reviewlist'].forEach((v) {
        reviewlist!.add(new Reviewlist.fromJson(v));
      });
    }
    postreview = json['postreview'];
    wishlist = json['wishlist'];
    final rawP = json['is_purchasable'];
    isPurchasable = rawP == null
        ? (sellerdetail?.isPurchasable ?? true)
        : (rawP is bool
            ? rawP
            : !['0', 'false', 'no'].contains(rawP.toString().trim().toLowerCase()));
    if (json['relatedproductlist'] != null) {
      relatedproductlist = <Relatedproductlist>[];
      json['relatedproductlist'].forEach((v) {
        relatedproductlist!.add(new Relatedproductlist.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['product_id'] = this.productId;
    data['maincategory_id'] = this.maincategoryId;
    data['category_id'] = this.categoryId;
    data['subcategory_id'] = this.subcategoryId;
    data['name'] = this.name;
    data['slug'] = this.slug;
    data['title'] = this.title;
    data['image'] = this.image;
    data['description'] = this.description;
    data['multipleimages'] = this.multipleimages;
    data['status'] = this.status;
    data['created_at'] = this.createdAt;
    data['updated_at'] = this.updatedAt;
    data['brand_id'] = this.brandId;
    data['user_id'] = this.userId;
    data['hsncode'] = this.hsncode;
    data['tax'] = this.tax;
    if (this.attributes != null) {
      data['attributes'] = this.attributes!.map((v) => v.toJson()).toList();
    }
    if (this.sellerdetail != null) {
      data['sellerdetail'] = this.sellerdetail!.toJson();
    }
    if (this.reviewlist != null) {
      data['reviewlist'] = this.reviewlist!.map((v) => v.toJson()).toList();
    }
    data['postreview'] = this.postreview;
    data['wishlist'] = this.wishlist;
    if (this.relatedproductlist != null) {
      data['relatedproductlist'] =
          this.relatedproductlist!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Attributes {
  String? color;
  String? boxpacking;
  int? quantity;
  num? price;
  num? oldprice;
  int? attributeid;
  String? sizeInch;
  String? sizeMm;
  String? variantSpec;
  String? itemCode;

  Attributes(
      {this.color,
      this.boxpacking,
      this.quantity,
      this.price,
      this.oldprice,
      this.attributeid,
      this.sizeInch,
      this.sizeMm,
      this.variantSpec,
      this.itemCode});

  Attributes.fromJson(Map<String, dynamic> json) {
    color = json['color']?.toString();
    boxpacking = json['boxpacking']?.toString();
    quantity = int.tryParse(json['quantity']?.toString() ?? '');
    price = num.tryParse(json['price']?.toString() ?? '');
    oldprice = num.tryParse(json['oldprice']?.toString() ?? '');
    attributeid = int.tryParse(json['attributeid']?.toString() ?? json['attribute_id']?.toString() ?? '');
    sizeInch = json['size_inch']?.toString();
    sizeMm = json['size_mm']?.toString();
    variantSpec = json['variant_spec']?.toString();
    itemCode = json['item_code']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['color'] = this.color;
    data['boxpacking'] = this.boxpacking;
    data['quantity'] = this.quantity;
    data['price'] = this.price;
    data['oldprice'] = this.oldprice;
    data['attributeid'] = this.attributeid;
    data['size_inch'] = this.sizeInch;
    data['size_mm'] = this.sizeMm;
    data['variant_spec'] = this.variantSpec;
    data['item_code'] = this.itemCode;
    return data;
  }
}

class Sellerdetail {
  int? companyId;
  String? name;
  String? email;
  String? mobile;
  String? city;
  String? photo;
  bool isPurchasable = true;

  Sellerdetail({this.companyId, this.name, this.email, this.mobile, this.city, this.photo, this.isPurchasable = true});

  Sellerdetail.fromJson(Map<String, dynamic> json) {
    companyId = int.tryParse(json['company_id']?.toString() ?? '');
    name = json['name'];
    email = json['email'];
    mobile = json['mobile'];
    city = json['city'];
    photo = json['photo'];
    final rawP = json['is_purchasable'];
    isPurchasable = rawP == null
        ? true
        : (rawP is bool
            ? rawP
            : !['0', 'false', 'no'].contains(rawP.toString().trim().toLowerCase()));
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['company_id'] = this.companyId;
    data['name'] = this.name;
    data['email'] = this.email;
    data['mobile'] = this.mobile;
    data['city'] = this.city;
    data['photo'] = this.photo;
    return data;
  }
}

class Reviewlist {
  String? customername;
  String? customerimage;
  String? review;
  int? rating;
  String? date;

  Reviewlist(
      {this.customername,
      this.customerimage,
      this.review,
      this.rating,
      this.date});

  Reviewlist.fromJson(Map<String, dynamic> json) {
    customername = json['customername'];
    customerimage = json['customerimage'];
    review = json['review'];
    rating = json['rating'];
    date = json['date'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['customername'] = this.customername;
    data['customerimage'] = this.customerimage;
    data['review'] = this.review;
    data['rating'] = this.rating;
    data['date'] = this.date;
    return data;
  }
}

class Relatedproductlist {
  int? id;
  String? name;
  String? image;
  String? colorid;
  String? color;
  String? price;
  num? unitPrice;
  String? packSize;
  int? packPcs;

  Relatedproductlist(
      {this.id,
      this.name,
      this.image,
      this.color,
      this.price,
      this.colorid,
      this.unitPrice,
      this.packSize,
      this.packPcs});

  Relatedproductlist.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    image = json['image'];
    colorid = json['colorid']?.toString();
    color = json['color']?.toString();
    price = json['price']?.toString();
    unitPrice = num.tryParse('${json['unit_price'] ?? ''}');
    packSize = json['pack_size']?.toString();
    packPcs = int.tryParse('${json['pack_pcs'] ?? json['pcs'] ?? ''}');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['image'] = image;
    data['colorid'] = colorid;
    data['color'] = color;
    data['price'] = price;
    data['unit_price'] = unitPrice;
    data['pack_size'] = packSize;
    data['pack_pcs'] = packPcs;
    return data;
  }
}
