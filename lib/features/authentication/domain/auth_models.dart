class AuthAccount {
  const AuthAccount({
    required this.accountId,
    required this.fullName,
    required this.email,
    required this.role,
  });

  final String accountId;
  final String fullName;
  final String email;
  final String role;

  bool get isCustomer => role == 'customer';
  bool get isProvider => role == 'provider';

  factory AuthAccount.fromJson(Map<String, dynamic> json) {
    final role = json['role'];
    final status = json['status'];
    if (status != 'active' || (role != 'customer' && role != 'provider')) {
      throw const AuthRepositoryException('ACCOUNT_NOT_READY');
    }
    return AuthAccount(
      accountId: json['accountId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: role as String,
    );
  }
}

class RegistrationDraft {
  const RegistrationDraft({
    required this.fullName,
    required this.email,
    required this.password,
    required this.role,
    this.phoneNumber,
    this.defaultAddress,
  });

  final String fullName;
  final String email;
  final String password;
  final String role;
  final String? phoneNumber;
  final Map<String, String>? defaultAddress;

  Map<String, Object?> toRequest(String verificationCode) => {
    'verificationCode': verificationCode,
    'fullName': fullName,
    'role': role,
    if (phoneNumber != null && phoneNumber!.isNotEmpty)
      'phoneNumber': phoneNumber,
    if (role == 'customer' && defaultAddress != null)
      'defaultAddress': defaultAddress,
  };
}

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.code);

  final String code;
}
