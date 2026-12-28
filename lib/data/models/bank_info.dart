import 'package:sipup_app/core/utils/json_utils.dart';

/// Bank details of a supplier / delivery partner (`bank` in `/suppliers/me` and
/// `/partners/me`). The account number is always masked ("XXXX1234").
class BankInfo {
  final String accountName;
  final String accountNumber;
  final String ifsc;
  final String bankName;
  final String branchName;
  final String mobile;
  final String upiId;

  /// Link of the uploaded cancelled cheque (photo or PDF).
  final String? cancelledCheque;
  final bool isSet;

  const BankInfo({
    this.accountName = '',
    this.accountNumber = '',
    this.ifsc = '',
    this.bankName = '',
    this.branchName = '',
    this.mobile = '',
    this.upiId = '',
    this.cancelledCheque,
    this.isSet = false,
  });

  factory BankInfo.fromJson(dynamic json) {
    final j = Json.map(json);
    return BankInfo(
      accountName: Json.string(j['accountName']),
      accountNumber: Json.string(j['accountNumber']),
      ifsc: Json.string(j['ifsc']),
      bankName: Json.string(j['bankName']),
      branchName: Json.string(j['branchName']),
      mobile: Json.string(j['mobile']),
      upiId: Json.string(j['upiId']),
      cancelledCheque: Json.url(j['cancelledCheque']),
      isSet: Json.boolean(j['isSet']),
    );
  }
}
