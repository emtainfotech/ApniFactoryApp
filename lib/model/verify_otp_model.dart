class VerifyOtpModel {
  bool? status;
  int? code;
  String? msg;
  Data? data;

  VerifyOtpModel({this.status, this.code, this.msg, this.data});

  VerifyOtpModel.fromJson(Map<String, dynamic> json) {
    status = json['status'] == true ||
        json['status']?.toString().toLowerCase() == 'true' ||
        json['status'] == 1;
    code = num.tryParse('${json['code'] ?? ''}')?.toInt();
    msg = json['msg']?.toString();
    data = json['data'] is Map
        ? Data.fromJson(Map<String, dynamic>.from(json['data']))
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['code'] = code;
    data['msg'] = msg;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class Data {
  int? id;
  String? name;
  String? email;
  String? mobile;
  String? lastlogin;
  String? password;
  String? type;
  String? status;
  String? rememberToken;
  String? createdAt;
  String? updatedAt;
  String? deviceid;
  String? location;
  int? followers;
  int? following;
  String? image;
  int? otp;
  String? otpon;
  String? regby;

  Data(
      {this.id,
      this.name,
      this.email,
      this.mobile,
      this.lastlogin,
      this.password,
      this.type,
      this.status,
      this.rememberToken,
      this.createdAt,
      this.updatedAt,
      this.deviceid,
      this.location,
      this.followers,
      this.following,
      this.image,
      this.otp,
      this.otpon,
      this.regby});

  Data.fromJson(Map<String, dynamic> json) {
    id = num.tryParse('${json['id'] ?? ''}')?.toInt();
    name = json['name']?.toString();
    email = json['email']?.toString();
    mobile = json['mobile']?.toString();
    lastlogin = json['lastlogin']?.toString();
    password = json['password']?.toString();
    type = json['type']?.toString();
    status = json['status']?.toString();
    rememberToken = json['remember_token']?.toString();
    createdAt = json['created_at']?.toString();
    updatedAt = json['updated_at']?.toString();
    deviceid = json['deviceid']?.toString();
    location = json['location']?.toString();
    followers = num.tryParse('${json['followers'] ?? ''}')?.toInt();
    following = num.tryParse('${json['following'] ?? ''}')?.toInt();
    image = json['image']?.toString();
    otp = num.tryParse('${json['otp'] ?? ''}')?.toInt();
    otpon = json['otpon']?.toString();
    regby = json['regby']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['email'] = this.email;
    data['mobile'] = this.mobile;
    data['lastlogin'] = this.lastlogin;
    data['password'] = this.password;
    data['type'] = this.type;
    data['status'] = this.status;
    data['remember_token'] = this.rememberToken;
    data['created_at'] = this.createdAt;
    data['updated_at'] = this.updatedAt;
    data['deviceid'] = this.deviceid;
    data['location'] = this.location;
    data['followers'] = this.followers;
    data['following'] = this.following;
    data['image'] = this.image;
    data['otp'] = this.otp;
    data['regby'] = this.regby;
    return data;
  }
}