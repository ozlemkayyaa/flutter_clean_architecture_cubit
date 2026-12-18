import 'package:equatable/equatable.dart';

class TokenPair extends Equatable {
  const TokenPair({required this.accessToken, this.refreshToken});

  final String accessToken;
  final String? refreshToken;

  Map<String, dynamic> toMap() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };

  /// Returns null for anything unreadable: a broken stored session means
  /// "signed out", never a crash.
  static TokenPair? tryFromMap(Object? map) {
    if (map is! Map<String, dynamic>) return null;
    final accessToken = map['accessToken'];
    final refreshToken = map['refreshToken'];
    if (accessToken is! String || accessToken.isEmpty) return null;
    return TokenPair(
      accessToken: accessToken,
      refreshToken: refreshToken is String ? refreshToken : null,
    );
  }

  @override
  List<Object?> get props => [accessToken, refreshToken];
}
