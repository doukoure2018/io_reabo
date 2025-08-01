class HttpResponseModel {
  final String timeStamp;
  final int statusCode;
  final String status;
  final String message;
  final Map<String, dynamic> data;

  HttpResponseModel({
    required this.timeStamp,
    required this.statusCode,
    required this.status,
    required this.message,
    required this.data,
  });

  factory HttpResponseModel.fromJson(Map<String, dynamic> json) {
    return HttpResponseModel(
      timeStamp: json['timeStamp'],
      statusCode: json['statusCode'],
      status: json['status'],
      message: json['message'],
      data: json['data'],
    );
  }
}
