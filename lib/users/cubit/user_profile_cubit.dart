import 'package:authentication_repository/authentication_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zita_conecta/users/user_profile_repository.dart';

sealed class UserProfileState {}

class ProfileLoading extends UserProfileState {}

class ProfileLoaded extends UserProfileState {
  ProfileLoaded(this.profile);

  final UserProfile profile;
}

class ProfileError extends UserProfileState {}

class UserProfileCubit extends Cubit<UserProfileState> {
  UserProfileCubit(this._repository) : super(ProfileLoading());

  final UserProfileRepository _repository;

  Future<void> loadProfile(User user) async {
    emit(ProfileLoading());

    try {
      final profile = await _repository.getOrCreateProfile(user);

      if (!isClosed) {
        emit(ProfileLoaded(profile));
      }
    } catch (error, stackTrace) {
      if (!isClosed) {
        addError(error, stackTrace);
        emit(ProfileError());
      }
    }
  }
}
