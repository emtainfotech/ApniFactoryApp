import 'package:apni_factory/model/order_window_models.dart';

num? _parseNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return num.tryParse(trimmed);
  }
  return null;
}

int? _parseInt(dynamic value) => _parseNum(value)?.toInt();

class SingleOrderDetailModel {
  bool? status;
  int? code;
  String? msg;
  Data? data;

  SingleOrderDetailModel({this.status, this.code, this.msg, this.data});

  SingleOrderDetailModel.fromJson(Map<String, dynamic> json) {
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

class Data {
  int? id;
  String? orderno;
  int? customerId;
  int? userId;
  String? address;
  num? sellercouponamount;
  num? admincouponamount;
  String? admincoupondetail;
  num? netamount;
  String? taxdetail;
  num? taxamount;
  num? grandtotal;
  String? createdAt;
  String? updatedAt;
  String? paymentStatus;
  String? paidAt;
  String? freightTerms;
  CompanyInfo? company;
  CustomerInfo? customer;
  List<Orderdetail>? orderdetail;
  Transection? transection;
  Track? track;
  List<Status>? status;
  String? invoiceurl;
  String? orderDetailsReceiptUrl;
  bool? isDelivered;
  bool? canAcknowledge;
  int? sellerFulfilmentId;
  String? sellerInvoiceNo;
  String? sellerInvoiceUrl;
  bool? sellerInvoiceUploaded;
  String? ewayBillNo;
  String? ewayBillUrl;
  OrderCancelWindow? cancelWindow;
  OrderReturnExchangeWindow? returnExchangeWindow;

  Data(
      {this.id,
      this.orderno,
      this.customerId,
      this.userId,
      this.address,
      this.sellercouponamount,
      this.admincouponamount,
      this.admincoupondetail,
      this.netamount,
      this.taxdetail,
      this.taxamount,
      this.grandtotal,
      this.createdAt,
      this.updatedAt,
      this.paymentStatus,
      this.paidAt,
      this.freightTerms,
      this.company,
      this.customer,
      this.orderdetail,
      this.transection,
      this.track,
      this.status,
      this.invoiceurl});

  Data.fromJson(Map<String, dynamic> json) {
    id = _parseInt(json['id']);
    orderno = json['orderno']?.toString();
    customerId = _parseInt(json['customer_id']);
    userId = _parseInt(json['user_id']);
    address = json['address']?.toString();
    sellercouponamount = _parseNum(json['sellercouponamount']);
    admincouponamount = _parseNum(json['admincouponamount']);
    admincoupondetail = json['admincoupondetail']?.toString();
    netamount = _parseNum(json['netamount']);
    taxdetail = json['taxdetail']?.toString();
    taxamount = _parseNum(json['taxamount']);
    grandtotal = _parseNum(json['grandtotal']);
    createdAt = json['created_at']?.toString();
    updatedAt = json['updated_at']?.toString();
    paymentStatus = json['payment_status']?.toString();
    paidAt = json['paid_at']?.toString();
    freightTerms = json['freight_terms']?.toString();
    company = json['company'] is Map<String, dynamic>
        ? CompanyInfo.fromJson(json['company'])
        : null;
    customer = json['customer'] is Map<String, dynamic>
        ? CustomerInfo.fromJson(json['customer'])
        : null;
    if (json['orderdetail'] != null) {
      orderdetail = <Orderdetail>[];
      json['orderdetail'].forEach((v) {
        orderdetail!.add(new Orderdetail.fromJson(v));
      });
    }

    transection = json['transection'] != null
        ? new Transection.fromJson(json['transection'])
        : null;
    track = json['track'] != null 
    ? new Track.fromJson(json['track']) : null;


    if (json['status'] != null) {
      status = <Status>[];
      json['status'].forEach((v) {
        status!.add(new Status.fromJson(v));
      });
    }
    invoiceurl = json['invoiceurl'];
    orderDetailsReceiptUrl = json['order_details_receipt_url']?.toString();
    isDelivered = json['is_delivered'] == true;
    canAcknowledge = json['can_acknowledge'] == true;
    sellerFulfilmentId = _parseInt(json['seller_fulfilment_id']);
    sellerInvoiceNo = json['seller_invoice_no']?.toString();
    sellerInvoiceUrl = json['seller_invoice_url']?.toString();
    sellerInvoiceUploaded = json['seller_invoice_uploaded'] == true;
    ewayBillNo = json['eway_bill_no']?.toString();
    ewayBillUrl = json['eway_bill_url']?.toString();
    if (json['cancel_window'] is Map) {
      cancelWindow = OrderCancelWindow.fromJson(
        Map<String, dynamic>.from(json['cancel_window']),
      );
    }
    if (json['return_exchange_window'] is Map) {
      returnExchangeWindow = OrderReturnExchangeWindow.fromJson(
        Map<String, dynamic>.from(json['return_exchange_window']),
      );
    }
  }

  OrderCancelWindow get resolvedCancelWindow =>
      cancelWindow ??
      OrderCancelWindow.fromApiOrFallback(
        createdAt: createdAt,
        statuses: (status ?? const [])
            .map((e) => (e.status ?? '').toString())
            .toList(),
        trackInvoiceNo: track?.invoiceno,
        trackInvoiceFile: track?.invoice,
        trackStatus: track?.status,
      );

  OrderReturnExchangeWindow get resolvedReturnExchangeWindow =>
      returnExchangeWindow ??
      OrderReturnExchangeWindow.fromApiOrFallback(
        statuses: (status ?? const [])
            .map((e) => {
                  'status': e.status ?? '',
                  'created_at': e.createdAt ?? '',
                })
            .toList(),
      );

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['orderno'] = this.orderno;
    data['customer_id'] = this.customerId;
    data['user_id'] = this.userId;
    data['address'] = this.address;
    data['sellercouponamount'] = this.sellercouponamount;
    data['admincouponamount'] = this.admincouponamount;
    data['admincoupondetail'] = this.admincoupondetail;
    data['netamount'] = this.netamount;
    data['taxdetail'] = this.taxdetail;
    data['taxamount'] = this.taxamount;
    data['grandtotal'] = this.grandtotal;
    data['created_at'] = this.createdAt;
    data['updated_at'] = this.updatedAt;
    if (this.orderdetail != null) {
      data['orderdetail'] = this.orderdetail!.map((v) => v.toJson()).toList();
    }
    if (this.transection != null) {
      data['transection'] = this.transection!.toJson();
    }
    if (this.track != null) {
      data['track'] = this.track!.toJson();
    }
    if (this.status != null) {
      data['status'] = this.status!.map((v) => v.toJson()).toList();
    }
    data['invoiceurl'] = this.invoiceurl;
    return data;
  }
}

class Orderdetail {
  int? id;
  int? productId;
  String? productname;
  String? productimage;
  String? hsn;
  String? brdcmpcat;
  List<Attribute>?  attribute;
  String? coupondetail;

  Orderdetail(
      {this.id,
      this.productId,
      this.productname,
      this.productimage,
      this.hsn,
      this.brdcmpcat,
      this.attribute,
      this.coupondetail});

  Orderdetail.fromJson(Map<String, dynamic> json) {
    id = _parseInt(json['id']);
    productId = _parseInt(json['product_id']);
    productname = json['productname'];
    productimage = json['productimage'];
    hsn = json['hsn'];
    brdcmpcat = json['brdcmpcat'];
   if (json['attribute'] != null) {
  attribute = <Attribute>[];
  json['attribute'].forEach((v) {
    attribute!.add(Attribute.fromJson(v));
  });
}
    coupondetail = json['coupondetail'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['productname'] = this.productname;
    data['productimage'] = this.productimage;
    data['hsn'] = this.hsn;
    data['brdcmpcat'] = this.brdcmpcat;
   if (attribute != null) {
  data['attribute'] = attribute!.map((e) => e.toJson()).toList();
}
    data['coupondetail'] = this.coupondetail;
    return data;
  }
}

class Attribute {
  int? productAttributesId;
  String? boxpacking;
  String? color;
  int? qty;
  int? boxpcs;
  num? prprice;
  num? coupon;
  num? amntaftrcoupn;
  num? unitprice;
  num? totalprice;
  int? tax;
  num? taxamount;

  Attribute(
      {this.boxpacking,
      this.color,
      this.qty,
      this.boxpcs,
      this.prprice,
      this.coupon,
      this.amntaftrcoupn,
      this.unitprice,
      this.totalprice,
      this.tax,
      this.taxamount});

  Attribute.fromJson(Map<String, dynamic> json) {
    productAttributesId = _parseInt(json['product_attributes_id']);
    final String rawPack =
        (json['boxpacking'] ?? json['pack_size'] ?? json['size'] ?? '').toString().trim();
    boxpacking = rawPack.isNotEmpty && rawPack.toLowerCase() != 'null' ? rawPack : 'Standard Pack';
    final String rawColor = (json['color'] ?? json['shade'] ?? '').toString().trim();
    color = rawColor.isNotEmpty && rawColor.toLowerCase() != 'null' ? rawColor : 'Standard';
    qty = _parseInt(json['qty'] ?? json['quantity']) ?? 1;
    final int? parsedPcs = _parseInt(json['boxpcs'] ?? json['pcs']);
    boxpcs = (parsedPcs != null && parsedPcs > 0) ? parsedPcs : null;
    prprice = _parseNum(json['prprice'] ?? json['price']);
    coupon = _parseNum(json['coupon']);
    amntaftrcoupn = _parseNum(json['amntaftrcoupn']);
    unitprice = _parseNum(json['unitprice'] ?? json['unit_price'] ?? json['prprice'] ?? json['price']);
    totalprice = _parseNum(
      json['totalprice'] ??
          json['total_price'] ??
          json['amntaftrcoupn'] ??
          json['amount'] ??
          json['total'],
    );
    if ((totalprice == null || totalprice == 0) && (unitprice ?? 0) > 0) {
      totalprice = (unitprice ?? 0) * (qty ?? 1);
    }
    if ((unitprice == null || unitprice == 0) && (totalprice ?? 0) > 0 && (qty ?? 0) > 0) {
      unitprice = (totalprice ?? 0) / (qty ?? 1);
    }
    tax = _parseInt(json['tax']?.toString().replaceAll('%', ''));
    taxamount = _parseNum(json['taxamount']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['boxpacking'] = this.boxpacking;
    data['color'] = this.color;
    data['qty'] = this.qty;
    data['boxpcs'] = this.boxpcs;
    data['prprice'] = this.prprice;
    data['coupon'] = this.coupon;
    data['amntaftrcoupn'] = this.amntaftrcoupn;
    data['unitprice'] = this.unitprice;
    data['totalprice'] = this.totalprice;
    data['tax'] = this.tax;
    data['taxamount'] = this.taxamount;
    return data;
  }
}

class Transection {
  String? txnid;
  String? status;
  String? txndetail;
  String? txnmethod;
  String? gatewayName;
  String? gatewayPaymentId;
  String? verificationStatus;
  String? createdAt;

  Transection({
    this.txnid,
    this.status,
    this.txndetail,
    this.txnmethod,
    this.gatewayName,
    this.gatewayPaymentId,
    this.verificationStatus,
    this.createdAt,
  });

  Transection.fromJson(Map<String, dynamic> json) {
    txnid = json['txnid']?.toString();
    status = json['status']?.toString();
    txndetail = json['txndetail']?.toString();
    txnmethod = json['txnmethod']?.toString();
    gatewayName = json['gateway_name']?.toString();
    gatewayPaymentId = json['gateway_payment_id']?.toString();
    verificationStatus = json['verification_status']?.toString();
    createdAt = json['created_at']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['txnid'] = this.txnid;
    data['status'] = this.status;
    data['txndetail'] = this.txndetail;
    data['txnmethod'] = this.txnmethod;
    data['gateway_name'] = this.gatewayName;
    data['gateway_payment_id'] = this.gatewayPaymentId;
    data['verification_status'] = this.verificationStatus;
    data['created_at'] = this.createdAt;
    return data;
  }
}

class CompanyInfo {
  int? id;
  String? name;
  String? mobile;
  String? email;
  String? city;
  String? state;
  String? gstno;
  String? pincode;

  CompanyInfo({
    this.id,
    this.name,
    this.mobile,
    this.email,
    this.city,
    this.state,
    this.gstno,
    this.pincode,
  });

  CompanyInfo.fromJson(Map<String, dynamic> json) {
    id = _parseInt(json['id']);
    name = json['name']?.toString();
    mobile = json['mobile']?.toString();
    email = json['email']?.toString();
    city = json['city']?.toString();
    state = json['state']?.toString();
    gstno = json['gstno']?.toString();
    pincode = json['pincode']?.toString();
  }
}

class CustomerInfo {
  int? id;
  String? name;
  String? email;
  String? mobile;
  String? whatsappno;
  String? gstorpan;
  String? location;

  CustomerInfo({
    this.id,
    this.name,
    this.email,
    this.mobile,
    this.whatsappno,
    this.gstorpan,
    this.location,
  });

  CustomerInfo.fromJson(Map<String, dynamic> json) {
    id = _parseInt(json['id']);
    name = json['name']?.toString();
    email = json['email']?.toString();
    mobile = json['mobile']?.toString();
    whatsappno = json['whatsappno']?.toString();
    gstorpan = json['gstorpan']?.toString();
    location = json['location']?.toString();
  }
}

class Track {
  int? id;
  int? orderId;
  String? transname;
  String? text;
  String? createdAt;
  String? updatedAt;
  String? transcontact;
  String? lrno;
  int? status;
  String? orderno;
  num? creditamnt;
  String? invoiceno;
  String? billty;
  String? invoice;

  Track(
      {this.id,
      this.orderId,
      this.transname,
      this.text,
      this.createdAt,
      this.updatedAt,
      this.transcontact,
      this.lrno,
      this.status,
      this.orderno,
      this.creditamnt,
      this.invoiceno,
      this.billty,
      this.invoice});

  Track.fromJson(Map<String, dynamic> json) {
    id = _parseInt(json['id']);
    orderId = _parseInt(json['order_id']);
    transname = json['transname'];
    text = json['text'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    transcontact = json['transcontact'];
    lrno = json['lrno'];
    status = _parseInt(json['status']);
    orderno = json['orderno'];
    creditamnt = _parseNum(json['creditamnt']);
    invoiceno = json['invoiceno'];
    billty = json['billty'];
    invoice = json['invoice'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['order_id'] = this.orderId;
    data['transname'] = this.transname;
    data['text'] = this.text;
    data['created_at'] = this.createdAt;
    data['updated_at'] = this.updatedAt;
    data['transcontact'] = this.transcontact;
    data['lrno'] = this.lrno;
    data['status'] = this.status;
    data['orderno'] = this.orderno;
    data['creditamnt'] = this.creditamnt;
    data['invoiceno'] = this.invoiceno;
    data['billty'] = this.billty;
    data['invoice'] = this.invoice;
    return data;
  }
}

class Status {
  String? msg;
  String? status;
  String? createdAt;

  Status({this.msg, this.status, this.createdAt});

  Status.fromJson(Map<String, dynamic> json) {
    msg = json['msg'];
    status = json['status'];
    createdAt = json['created_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['msg'] = this.msg;
    data['status'] = this.status;
    data['created_at'] = this.createdAt;
    return data;
  }
}
