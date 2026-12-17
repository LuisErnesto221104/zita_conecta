import 'dart:async';

import 'package:authentication_repository/authentication_repository.dart';
import 'package:cache/cache.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:meta/meta.dart';

/// {@template sign_up_with_email_and_password_failure}
/// Thrown during the sign up process if a failure occurs.
/// {@endtemplate}
class SignUpWithEmailAndPasswordFailure implements Exception {
  /// {@macro sign_up_with_email_and_password_failure}
  const SignUpWithEmailAndPasswordFailure([
    this.message = 'Ocurrió un error inesperado al crear la cuenta.',
  ]);

  /// Create an authentication message
  /// from a firebase authentication exception code.
  /// https://pub.dev/documentation/firebase_auth/latest/firebase_auth/FirebaseAuth/createUserWithEmailAndPassword.html
  factory SignUpWithEmailAndPasswordFailure.fromCode(String code) {
    switch (code) {
      case 'invalid-email':
        return const SignUpWithEmailAndPasswordFailure(
          'El correo electrónico no es válido.',
        );
      case 'user-disabled':
        return const SignUpWithEmailAndPasswordFailure(
          'Esta cuenta fue deshabilitada. Contacta al administrador.',
        );
      case 'email-already-in-use':
        return const SignUpWithEmailAndPasswordFailure(
          'Ya existe una cuenta registrada con ese correo.',
        );
      case 'operation-not-allowed':
        return const SignUpWithEmailAndPasswordFailure(
          'El registro con correo no está habilitado.',
        );
      case 'weak-password':
        return const SignUpWithEmailAndPasswordFailure(
          'Ingresa una contraseña más segura.',
        );
      case 'too-many-requests':
        return const SignUpWithEmailAndPasswordFailure(
          'Demasiados intentos. Espera un momento e inténtalo de nuevo.',
        );
      case 'network-request-failed':
        return const SignUpWithEmailAndPasswordFailure(
          'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.',
        );
      default:
        return const SignUpWithEmailAndPasswordFailure();
    }
  }

  /// The associated error message.
  final String message;
}

/// {@template log_in_with_email_and_password_failure}
/// Thrown during the login process if a failure occurs.
/// https://pub.dev/documentation/firebase_auth/latest/firebase_auth/FirebaseAuth/signInWithEmailAndPassword.html
/// {@endtemplate}
class LogInWithEmailAndPasswordFailure implements Exception {
  /// {@macro log_in_with_email_and_password_failure}
  const LogInWithEmailAndPasswordFailure([
    this.message = 'No se pudo iniciar sesión. Inténtalo de nuevo.',
  ]);

  /// Create an authentication message
  /// from a firebase authentication exception code.
  factory LogInWithEmailAndPasswordFailure.fromCode(String code) {
    switch (code) {
      case 'invalid-email':
        return const LogInWithEmailAndPasswordFailure(
          'El correo electrónico no es válido.',
        );
      case 'user-disabled':
        return const LogInWithEmailAndPasswordFailure(
          'Esta cuenta fue deshabilitada. Contacta al administrador.',
        );
      case 'user-not-found':
        return const LogInWithEmailAndPasswordFailure(
          'No encontramos una cuenta con ese correo.',
        );
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return const LogInWithEmailAndPasswordFailure(
          'Correo o contraseña incorrectos. Verifica tus datos.',
        );
      case 'too-many-requests':
        return const LogInWithEmailAndPasswordFailure(
          'Demasiados intentos fallidos. Inténtalo más tarde.',
        );
      case 'network-request-failed':
        return const LogInWithEmailAndPasswordFailure(
          'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.',
        );
      default:
        return const LogInWithEmailAndPasswordFailure();
    }
  }

  /// The associated error message.
  final String message;
}

/// {@template log_in_with_google_failure}
/// Thrown during the sign in with google process if a failure occurs.
/// https://pub.dev/documentation/firebase_auth/latest/firebase_auth/FirebaseAuth/signInWithCredential.html
/// {@endtemplate}
class LogInWithGoogleFailure implements Exception {
  /// {@macro log_in_with_google_failure}
  const LogInWithGoogleFailure([
    this.message = 'No se pudo iniciar sesión con Google.',
  ]);

  /// Create an authentication message
  /// from a firebase authentication exception code.
  factory LogInWithGoogleFailure.fromCode(String code) {
    switch (code) {
      case 'account-exists-with-different-credential':
        return const LogInWithGoogleFailure(
          'Ya existe una cuenta con ese correo usando otro método de acceso.',
        );
      case 'invalid-credential':
        return const LogInWithGoogleFailure(
          'La credencial de Google expiró o no es válida.',
        );
      case 'operation-not-allowed':
        return const LogInWithGoogleFailure(
          'El acceso con Google no está habilitado.',
        );
      case 'user-disabled':
        return const LogInWithGoogleFailure(
          'Esta cuenta fue deshabilitada. Contacta al administrador.',
        );
      case 'user-not-found':
        return const LogInWithGoogleFailure(
          'No encontramos una cuenta asociada a ese correo.',
        );
      case 'wrong-password':
        return const LogInWithGoogleFailure(
          'Contraseña incorrecta. Inténtalo de nuevo.',
        );
      case 'invalid-verification-code':
        return const LogInWithGoogleFailure(
          'El código de verificación no es válido.',
        );
      case 'invalid-verification-id':
        return const LogInWithGoogleFailure(
          'El identificador de verificación no es válido.',
        );
      case 'network-request-failed':
        return const LogInWithGoogleFailure(
          'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.',
        );
      default:
        return const LogInWithGoogleFailure();
    }
  }

  /// The associated error message.
  final String message;
}

/// Thrown during the logout process if a failure occurs.
class LogOutFailure implements Exception {}

/// {@template authentication_repository}
/// Repository which manages user authentication.
/// {@endtemplate}
class AuthenticationRepository {
  /// {@macro authentication_repository}
  AuthenticationRepository({
    CacheClient? cache,
    firebase_auth.FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  }) : _cache = cache ?? CacheClient(),
       _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn.standard();

  final CacheClient _cache;
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  /// Whether or not the current environment is web
  /// Should only be overridden for testing purposes. Otherwise,
  /// defaults to [kIsWeb]
  @visibleForTesting
  bool isWeb = kIsWeb;

  /// User cache key.
  /// Should only be used for testing purposes.
  @visibleForTesting
  static const userCacheKey = '__user_cache_key__';

  /// Stream of [User] which will emit the current user when
  /// the authentication state changes.
  ///
  /// Emits [User.empty] if the user is not authenticated.
  Stream<User> get user {
    return _firebaseAuth.authStateChanges().map((firebaseUser) {
      final user = firebaseUser == null ? User.empty : firebaseUser.toUser;
      _cache.write(key: userCacheKey, value: user);
      return user;
    });
  }

  /// Returns the current cached user.
  /// Defaults to [User.empty] if there is no cached user.
  User get currentUser {
    return _cache.read<User>(key: userCacheKey) ?? User.empty;
  }

  /// Creates a new user with the provided [email] and [password].
  ///
  /// Throws a [SignUpWithEmailAndPasswordFailure] if an exception occurs.
  Future<void> signUp({required String email, required String password}) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Verificación del correo: si el envío falla, la persona puede
      // pedirlo de nuevo desde su perfil.
      try {
        await credential.user?.sendEmailVerification();
      } on Exception catch (_) {}
    } on firebase_auth.FirebaseAuthException catch (e, stackTrace) {
      Error.throwWithStackTrace(
        SignUpWithEmailAndPasswordFailure.fromCode(e.code),
        stackTrace,
      );
    } on Exception catch (_, stackTrace) {
      Error.throwWithStackTrace(
        const SignUpWithEmailAndPasswordFailure(),
        stackTrace,
      );
    }
  }

  /// Starts the Sign In with Google Flow.
  ///
  /// Throws a [LogInWithGoogleFailure] if an exception occurs.
  Future<void> logInWithGoogle() async {
    try {
      late final firebase_auth.AuthCredential credential;
      if (isWeb) {
        final googleProvider = firebase_auth.GoogleAuthProvider();
        final userCredential = await _firebaseAuth.signInWithPopup(
          googleProvider,
        );
        credential = userCredential.credential!;
      } else {
        final googleUser = await _googleSignIn.signIn();
        final googleAuth = await googleUser!.authentication;
        credential = firebase_auth.GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
      }

      await _firebaseAuth.signInWithCredential(credential);
    } on firebase_auth.FirebaseAuthException catch (e, stackTrace) {
      Error.throwWithStackTrace(
        LogInWithGoogleFailure.fromCode(e.code),
        stackTrace,
      );
    } on Exception catch (_, stackTrace) {
      Error.throwWithStackTrace(const LogInWithGoogleFailure(), stackTrace);
    }
  }

  /// Signs in with the provided [email] and [password].
  ///
  /// Throws a [LogInWithEmailAndPasswordFailure] if an exception occurs.
  Future<void> logInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on firebase_auth.FirebaseAuthException catch (e, stackTrace) {
      Error.throwWithStackTrace(
        LogInWithEmailAndPasswordFailure.fromCode(e.code),
        stackTrace,
      );
    } on Exception catch (_, stackTrace) {
      Error.throwWithStackTrace(
        const LogInWithEmailAndPasswordFailure(),
        stackTrace,
      );
    }
  }

  /// Signs out the current user which will emit
  /// [User.empty] from the [user] Stream.
  ///
  /// Throws a [LogOutFailure] if an exception occurs.
  Future<void> logOut() async {
    try {
      await Future.wait([_firebaseAuth.signOut(), _googleSignIn.signOut()]);
    } on Exception catch (_, stackTrace) {
      Error.throwWithStackTrace(LogOutFailure(), stackTrace);
    }
  }
}

extension on firebase_auth.User {
  /// Maps a [firebase_auth.User] into a [User].
  User get toUser {
    return User(id: uid, email: email, name: displayName, photo: photoURL);
  }
}
