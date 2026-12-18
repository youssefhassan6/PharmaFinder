// Read-only auth surface for other features and the composition root.
//
// Consumers must not import auth data or presentation layers, and must not use
// the app-level AuthCubit directly. Protected repositories still enforce
// authorization at their own boundary.
export 'domain/entities/user_session.dart';
export 'domain/repositories/user_session_repository.dart';
export 'domain/usecases/get_current_session.dart';
export 'domain/usecases/observe_session.dart';
