import 'package:authentication_repository/authentication_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_inputs/form_inputs.dart';
import 'package:formz/formz.dart';
import 'package:mocktail/mocktail.dart';
import 'package:zita_conecta/app/app.dart';
import 'package:zita_conecta/home/home.dart';
import 'package:zita_conecta/login/login.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';
import 'package:zita_conecta/sign_up/sign_up.dart';
import 'package:zita_conecta/theme.dart';
import 'package:zita_conecta/users/cubit/user_profile_cubit.dart';
import 'package:zita_conecta/users/user_profile_repository.dart';

class MockAuthenticationRepository extends Mock
    implements AuthenticationRepository {}

class MockUserProfileRepository extends Mock implements UserProfileRepository {}

class MockAppBloc extends MockBloc<AppEvent, AppState> implements AppBloc {}

void main() {
  const testUser = User(
    id: 'user-123',
    email: 'ciudadano@zitacuaro.gob.mx',
    name: 'Juan Pérez',
  );

  setUpAll(() {
    registerFallbackValue(User.empty);
  });

  group('Form Inputs (Email, Password, ConfirmedPassword)', () {
    test('Email valida formatos correctos e incorrectos', () {
      expect(const Email.pure().isValid, isFalse);
      expect(const Email.dirty('invalido').isValid, isFalse);
      expect(const Email.dirty('usuario@zitacuaro.tecnm.mx').isValid, isTrue);
    });

    test(
      'Password exige mínimo 8 caracteres alfanuméricos con letra y dígito',
      () {
        expect(const Password.pure().isValid, isFalse);
        expect(const Password.dirty('corta1').isValid, isFalse);
        expect(const Password.dirty('sololetras').isValid, isFalse);
        expect(const Password.dirty('12345678').isValid, isFalse);
        expect(const Password.dirty('Zita2026').isValid, isTrue);
      },
    );

    test('ConfirmedPassword verifica coincidencia exacta', () {
      const match = ConfirmedPassword.dirty(
        password: 'Zita2026',
        value: 'Zita2026',
      );
      const mismatch = ConfirmedPassword.dirty(
        password: 'Zita2026',
        value: 'Otra2026',
      );
      expect(match.isValid, isTrue);
      expect(mismatch.isValid, isFalse);
    });
  });

  group('Catálogos de reportes y estatus', () {
    test(
      'reportStatusLabel devuelve etiquetas por defecto y personalizadas',
      () {
        expect(reportStatusLabel('received'), 'Recibido');
        expect(reportStatusLabel('inProgress'), 'En atención');
        expect(reportStatusLabel('resolved'), 'Resuelto');
        expect(reportStatusLabel('unknown_key'), 'Sin estatus');
        expect(
          reportStatusLabel('received', {'received': 'Folio recibido'}),
          'Folio recibido',
        );
        expect(reportStatusLabel('received', {'received': '   '}), 'Recibido');
      },
    );

    test('ReportRepository expone las categorías municipales esperadas', () {
      expect(ReportRepository.categories, defaultReportCategories);
      expect(
        defaultReportCategories,
        containsAll([
          'Baches',
          'Alumbrado público',
          'Basura',
          'Fugas de agua',
          'Señalización',
          'Parques y jardines',
        ]),
      );
    });
  });

  group('AppBloc y rutas principales', () {
    late AuthenticationRepository authRepository;

    setUp(() {
      authRepository = MockAuthenticationRepository();
      when(() => authRepository.user).thenAnswer((_) => const Stream.empty());
      when(() => authRepository.currentUser).thenReturn(User.empty);
    });

    test('estado inicial es unauthenticated cuando currentUser es vacío', () {
      final bloc = AppBloc(authenticationRepository: authRepository);
      expect(bloc.state, AppState());
      expect(bloc.state.status, AppStatus.unauthenticated);
      bloc.close();
    });

    blocTest<AppBloc, AppState>(
      'emite authenticated cuando el stream de usuario emite un usuario válido',
      build: () {
        when(
          () => authRepository.user,
        ).thenAnswer((_) => Stream.value(testUser));
        return AppBloc(authenticationRepository: authRepository);
      },
      act: (bloc) => bloc.add(const AppUserSubscriptionRequested()),
      expect: () => [AppState(user: testUser)],
    );

    blocTest<AppBloc, AppState>(
      'invoca logOut en AppLogoutPressed',
      build: () {
        when(() => authRepository.logOut()).thenAnswer((_) async {});
        return AppBloc(authenticationRepository: authRepository);
      },
      act: (bloc) => bloc.add(const AppLogoutPressed()),
      verify: (_) {
        verify(() => authRepository.logOut()).called(1);
      },
    );

    test(
      'onGenerateAppViewPages navega a LoginPage o HomePage según AppStatus',
      () {
        final unauthPages = onGenerateAppViewPages(
          AppStatus.unauthenticated,
          [],
        );
        expect(unauthPages, hasLength(1));
        expect(
          (unauthPages.single as MaterialPage<dynamic>).child,
          isA<LoginPage>(),
        );

        final authPages = onGenerateAppViewPages(AppStatus.authenticated, []);
        expect(authPages, hasLength(1));
        expect(
          (authPages.single as MaterialPage<dynamic>).child,
          isA<HomePage>(),
        );
      },
    );
  });

  group('LoginCubit', () {
    late AuthenticationRepository authRepository;

    setUp(() {
      authRepository = MockAuthenticationRepository();
    });

    blocTest<LoginCubit, LoginState>(
      'inicia sesión con credenciales válidas exitosamente',
      build: () {
        when(
          () => authRepository.logInWithEmailAndPassword(
            email: 'user@zita.mx',
            password: 'Password1',
          ),
        ).thenAnswer((_) async {});
        return LoginCubit(authRepository);
      },
      act: (cubit) async {
        cubit
          ..emailChanged('user@zita.mx')
          ..passwordChanged('Password1');
        await cubit.logInWithCredentials();
      },
      expect: () => [
        isA<LoginState>().having((s) => s.email.value, 'email', 'user@zita.mx'),
        isA<LoginState>().having((s) => s.isValid, 'isValid', isTrue),
        isA<LoginState>().having(
          (s) => s.status,
          'status',
          FormzSubmissionStatus.inProgress,
        ),
        isA<LoginState>().having(
          (s) => s.status,
          'status',
          FormzSubmissionStatus.success,
        ),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'emite failure con mensaje cuando falla logInWithEmailAndPassword',
      build: () {
        when(
          () => authRepository.logInWithEmailAndPassword(
            email: 'user@zita.mx',
            password: 'Password1',
          ),
        ).thenThrow(
          const LogInWithEmailAndPasswordFailure('Credenciales inválidas'),
        );
        return LoginCubit(authRepository);
      },
      act: (cubit) async {
        cubit
          ..emailChanged('user@zita.mx')
          ..passwordChanged('Password1');
        await cubit.logInWithCredentials();
      },
      expect: () => [
        isA<LoginState>(),
        isA<LoginState>(),
        isA<LoginState>().having(
          (s) => s.status,
          'status',
          FormzSubmissionStatus.inProgress,
        ),
        isA<LoginState>()
            .having((s) => s.status, 'status', FormzSubmissionStatus.failure)
            .having(
              (s) => s.errorMessage,
              'errorMessage',
              'Credenciales inválidas',
            ),
      ],
    );
    test('LogInWithEmailAndPasswordFailure.fromCode traduce invalid-credential al español', () {
      final failure = LogInWithEmailAndPasswordFailure.fromCode(
        'invalid-credential',
      );
      expect(
        failure.message,
        'Correo o contraseña incorrectos. Verifica tus datos.',
      );
    });
  });

  group('SignUpCubit', () {
    late AuthenticationRepository authRepository;

    setUp(() {
      authRepository = MockAuthenticationRepository();
    });

    blocTest<SignUpCubit, SignUpState>(
      'registra cuenta cuando email, password y confirmación son válidos',
      build: () {
        when(
          () => authRepository.signUp(
            email: 'nuevo@zita.mx',
            password: 'Password1',
          ),
        ).thenAnswer((_) async {});
        return SignUpCubit(authRepository);
      },
      act: (cubit) async {
        cubit
          ..emailChanged('nuevo@zita.mx')
          ..passwordChanged('Password1')
          ..confirmedPasswordChanged('Password1');
        await cubit.signUpFormSubmitted();
      },
      expect: () => [
        isA<SignUpState>(),
        isA<SignUpState>(),
        isA<SignUpState>().having((s) => s.isValid, 'isValid', isTrue),
        isA<SignUpState>().having(
          (s) => s.status,
          'status',
          FormzSubmissionStatus.inProgress,
        ),
        isA<SignUpState>().having(
          (s) => s.status,
          'status',
          FormzSubmissionStatus.success,
        ),
      ],
    );
  });

  group('UserProfileCubit', () {
    late UserProfileRepository profileRepository;

    setUp(() {
      profileRepository = MockUserProfileRepository();
    });

    blocTest<UserProfileCubit, UserProfileState>(
      'emite ProfileLoading y luego ProfileLoaded al cargar perfil',
      build: () {
        when(
          () => profileRepository.getOrCreateProfile(testUser),
        ).thenAnswer((_) async => const UserProfile(role: UserRole.admin));
        return UserProfileCubit(profileRepository);
      },
      act: (cubit) => cubit.loadProfile(testUser),
      expect: () => [
        isA<ProfileLoading>(),
        isA<ProfileLoaded>().having(
          (s) => s.profile.role,
          'role',
          UserRole.admin,
        ),
      ],
    );

    blocTest<UserProfileCubit, UserProfileState>(
      'emite ProfileError cuando el repositorio lanza excepción',
      build: () {
        when(
          () => profileRepository.getOrCreateProfile(testUser),
        ).thenThrow(StateError('Sin conexión'));
        return UserProfileCubit(profileRepository);
      },
      act: (cubit) => cubit.loadProfile(testUser),
      expect: () => [isA<ProfileLoading>(), isA<ProfileError>()],
      errors: () => [isA<StateError>()],
    );
  });

  group('Widget Tests: LoginPage y RoleDashboard', () {
    late AuthenticationRepository authRepository;

    setUp(() {
      authRepository = MockAuthenticationRepository();
      when(() => authRepository.user).thenAnswer((_) => const Stream.empty());
      when(() => authRepository.currentUser).thenReturn(User.empty);
    });

    testWidgets(
      'LoginPage renderiza formulario, valida entradas y navega a SignUpPage',
      (tester) async {
        await tester.pumpWidget(
          RepositoryProvider.value(
            value: authRepository,
            child: MaterialApp(theme: theme, home: const LoginPage()),
          ),
        );

        expect(find.text('ZitaConecta'), findsOneWidget);
        expect(find.text('Iniciar sesión'), findsOneWidget);

        final loginButtonFinder = find.byKey(
          const Key('loginForm_continue_raisedButton'),
        );
        expect(
          tester.widget<FilledButton>(loginButtonFinder).onPressed,
          isNull,
        );

        await tester.enterText(
          find.byKey(const Key('loginForm_emailInput_textField')),
          'ciudadano@zita.mx',
        );
        await tester.enterText(
          find.byKey(const Key('loginForm_passwordInput_textField')),
          'Password1',
        );
        await tester.pump();

        expect(
          tester.widget<FilledButton>(loginButtonFinder).onPressed,
          isNotNull,
        );

        await tester.tap(
          find.byKey(const Key('loginForm_createAccount_flatButton')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SignUpPage), findsOneWidget);
      },
    );

    testWidgets('RoleDashboard muestra los módulos correctos para cada rol', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final appBloc = MockAppBloc();
      when(() => appBloc.state).thenReturn(AppState(user: testUser));

      Widget buildDashboard(UserRole role, {String? departmentId}) {
        return BlocProvider<AppBloc>.value(
          value: appBloc,
          child: MaterialApp(
            theme: theme,
            home: Scaffold(
              body: RoleDashboard(
                role: role,
                email: testUser.email!,
                departmentId: departmentId,
              ),
            ),
          ),
        );
      }

      // Ciudadano
      await tester.pumpWidget(buildDashboard(UserRole.citizen));
      expect(find.text('Ciudadano'), findsOneWidget);
      expect(find.text('Nuevo reporte'), findsOneWidget);
      expect(find.text('Mis reportes'), findsOneWidget);
      expect(find.text('Mapa de incidencias'), findsOneWidget);

      // Administrador
      await tester.pumpWidget(buildDashboard(UserRole.admin));
      expect(find.text('Administrador'), findsOneWidget);
      expect(find.text('Validar reportes'), findsOneWidget);
      expect(find.text('Gestionar usuarios'), findsOneWidget);
      expect(find.text('Catálogo de categorías'), findsOneWidget);
      expect(find.text('Estadísticas'), findsOneWidget);

      // Responsable de departamento
      await tester.pumpWidget(
        buildDashboard(UserRole.departmentHead, departmentId: 'obras-publicas'),
      );
      expect(find.text('Responsable de departamento'), findsOneWidget);
      expect(find.text('Reportes recibidos'), findsOneWidget);
      expect(find.text('Asignar personal'), findsOneWidget);
      expect(find.text('Verificar reparaciones'), findsOneWidget);

      // Personal municipal
      await tester.pumpWidget(
        buildDashboard(
          UserRole.municipalWorker,
          departmentId: 'obras-publicas',
        ),
      );
      expect(find.text('Personal municipal'), findsOneWidget);
      expect(find.text('Mis tareas'), findsOneWidget);
    });
  });
}
