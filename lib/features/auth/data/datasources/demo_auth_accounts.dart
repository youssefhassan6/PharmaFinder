import '../models/auth_account_model.dart';

/// Deterministic demo account used for mock/demo execution only.
///
/// This is not a backend contract and the credentials are never persisted or
/// exposed outside the auth data layer.
const List<AuthAccountModel> demoAuthAccounts = <AuthAccountModel>[
  AuthAccountModel(
    email: 'existing@example.com',
    password: 'correct-password',
    userId: 'user-0',
    displayName: 'Demo Customer',
  ),
];
