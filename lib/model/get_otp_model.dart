class GetOtpModel {
  bool? status;
  int? code;
  bool? whatsappSent;
  String? msg;
  Data? data;

  GetOtpModel({this.status, this.code, this.whatsappSent, this.msg, this.data});

  GetOtpModel.fromJson(Map<String, dynamic> json) {
    status = json['status'] == true || json['status']?.toString() == 'true';
    code = int.tryParse('${json['code'] ?? ''}');
    whatsappSent = json['whatsapp_sent'] == null
        ? null
        : (json['whatsapp_sent'] == true || json['whatsapp_sent']?.toString() == 'true');
    msg = json['msg']?.toString();
    data = json['data'] is Map
        ? Data.fromJson(Map<String, dynamic>.from(json['data']))
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['code'] = code;
    data['whatsapp_sent'] = whatsappSent;
    data['msg'] = msg;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class Data {
  int? otp;

  Data({this.otp});

  Data.fromJson(Map<String, dynamic> json) {
    otp = int.tryParse('${json['otp'] ?? ''}');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['otp'] = otp;
    return data;
  }
}