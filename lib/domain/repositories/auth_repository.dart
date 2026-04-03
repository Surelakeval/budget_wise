// lib/domain/repositories/auth_repository.dart
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import '../../core/errors/failures.dart';

abstract class AuthRepository {
  Stream<User?> get authStateChanges;
  Future<Either<Failure, User>> signIn({required String email, required String password});
  Future<Either<Failure, User>> signUp({required String email, required String password, required String name});
  Future<Either<Failure, Unit>> signOut();
  Future<Either<Failure, User>> signInWithGoogle();
  User? get currentUser;
}
