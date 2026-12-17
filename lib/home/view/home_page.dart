import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zita_conecta/admin/view/admin_page.dart';
import 'package:zita_conecta/admin/view/admin_report_categories_page.dart';
import 'package:zita_conecta/admin/view/admin_reports_page.dart';
import 'package:zita_conecta/admin/view/admin_report_statuses_page.dart';
import 'package:zita_conecta/admin/view/admin_statistics_page.dart';
import 'package:zita_conecta/app/app.dart';
import 'package:zita_conecta/reports/view/citizen_push_registration.dart';
import 'package:zita_conecta/reports/view/department_inbox_page.dart';
import 'package:zita_conecta/reports/view/incidents_map_page.dart';
import 'package:zita_conecta/reports/view/my_reports_page.dart';
import 'package:zita_conecta/reports/view/my_tasks_page.dart';
import 'package:zita_conecta/reports/view/new_report_page.dart';
import 'package:zita_conecta/reports/view/offline_status_banner.dart';
import 'package:zita_conecta/reports/view/repair_reviews_page.dart';
import 'package:zita_conecta/reports/view/report_comments_page.dart';
import 'package:zita_conecta/reports/view/report_notifications_page.dart';
import 'package:zita_conecta/users/cubit/user_profile_cubit.dart';
import 'package:zita_conecta/users/user_profile_repository.dart';
import 'package:zita_conecta/users/view/account_profile_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static Page<void> page() => const MaterialPage<void>(child: HomePage());

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppBloc>().state.user;

    return BlocProvider(
      key: ValueKey(user.id),
      create: (_) =>
          UserProfileCubit(UserProfileRepository())..loadProfile(user),
      child: BlocBuilder<UserProfileCubit, UserProfileState>(
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Mi perfil',
                icon: const Icon(Icons.account_circle_outlined),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const AccountProfilePage(),
                  ),
                ),
              ),
              title: const Text('ZitaConecta'),
              actions: [
                IconButton(
                  tooltip: 'Cerrar sesión',
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    final appBloc = context.read<AppBloc>();
                    if (state case ProfileLoaded(
                      :final profile,
                    ) when profile.role == UserRole.citizen) {
                      await CitizenPushRegistration.unregister(user.id);
                    }
                    if (!appBloc.isClosed) {
                      appBloc.add(const AppLogoutPressed());
                    }
                  },
                ),
              ],
            ),
            body: Column(
              children: [
                OfflineStatusBanner(
                  key: ValueKey('offline-${user.id}'),
                  citizenId: switch (state) {
                    ProfileLoaded(:final profile)
                        when profile.role == UserRole.citizen =>
                      user.id,
                    _ => null,
                  },
                ),
                Expanded(
                  child: switch (state) {
                    ProfileLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    ProfileError() => Center(
                      child: FilledButton(
                        onPressed: () =>
                            context.read<UserProfileCubit>().loadProfile(user),
                        child: const Text('Reintentar cargar perfil'),
                      ),
                    ),
                    ProfileLoaded(:final profile) => _dashboard(
                      userId: user.id,
                      email: user.email ?? '',
                      profile: profile,
                    ),
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _dashboard({
    required String userId,
    required String email,
    required UserProfile profile,
  }) {
    final dashboard = RoleDashboard(
      role: profile.role,
      email: email,
      departmentId: profile.departmentId,
    );
    if (profile.role == UserRole.citizen) {
      return CitizenPushRegistration(
        key: ValueKey(userId),
        userId: userId,
        child: dashboard,
      );
    }
    return dashboard;
  }
}

class RoleDashboard extends StatelessWidget {
  const RoleDashboard({
    super.key,
    required this.role,
    required this.email,
    this.departmentId,
  });

  final UserRole role;
  final String email;
  final String? departmentId;

  @override
  Widget build(BuildContext context) {
    final userId = context.select((AppBloc bloc) => bloc.state.user.id);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final title = switch (role) {
      UserRole.citizen => 'Ciudadano',
      UserRole.admin => 'Administrador',
      UserRole.departmentHead => 'Responsable de departamento',
      UserRole.municipalWorker => 'Personal municipal',
    };

    final modules = switch (role) {
      UserRole.citizen => [
        (
          title: 'Nuevo reporte',
          detail: 'Registra una incidencia con foto y ubicación',
          icon: Icons.add_location_alt_outlined,
          page: NewReportPage(userId: userId),
        ),
        (
          title: 'Mis reportes',
          detail: 'Consulta tus folios y su seguimiento',
          icon: Icons.assignment_outlined,
          page: MyReportsPage(userId: userId),
        ),
        (
          title: 'Comentarios de mis reportes',
          detail: 'Conversa con el personal sobre tus folios',
          icon: Icons.forum_outlined,
          page: MyReportCommentsPage(userId: userId),
        ),
        (
          title: 'Mapa de incidencias',
          detail: 'Explora los reportes publicados',
          icon: Icons.map_outlined,
          page: const IncidentsMapPage(),
        ),
        (
          title: 'Notificaciones',
          detail: 'Revisa las actualizaciones de tus folios',
          icon: Icons.notifications_outlined,
          page: ReportNotificationsPage(userId: userId),
        ),
      ],
      UserRole.admin => [
        (
          title: 'Validar reportes',
          detail: 'Revisa y canaliza los reportes recibidos',
          icon: Icons.fact_check_outlined,
          page: AdminReportsPage(adminId: userId),
        ),
        (
          title: 'Gestionar usuarios',
          detail: 'Asigna roles y departamentos',
          icon: Icons.manage_accounts_outlined,
          page: AdminPage(currentUserId: userId, initialTab: 1),
        ),
        (
          title: 'Departamentos',
          detail: 'Consulta y administra las áreas municipales',
          icon: Icons.account_tree_outlined,
          page: AdminPage(currentUserId: userId, initialTab: 0),
        ),
        (
          title: 'Catálogo de categorías',
          detail: 'Agrega, renombra o desactiva categorías de reporte',
          icon: Icons.category_outlined,
          page: const AdminReportCategoriesPage(),
        ),
        (
          title: 'Catálogo de estatus',
          detail: 'Configura los nombres de los estados del reporte',
          icon: Icons.rule_outlined,
          page: const AdminReportStatusesPage(),
        ),
        (
          title: 'Estadísticas',
          detail: 'Consulta el total y la distribución de reportes',
          icon: Icons.insights_outlined,
          page: const AdminStatisticsPage(),
        ),
      ],
      UserRole.departmentHead => [
        (
          title: 'Reportes recibidos',
          detail: 'Consulta los folios canalizados a tu área',
          icon: Icons.inbox_outlined,
          page: DepartmentInboxPage(
            departmentId: departmentId,
            headId: userId,
            assignmentMode: false,
          ),
        ),
        (
          title: 'Asignar personal',
          detail: 'Asigna los folios que siguen pendientes',
          icon: Icons.group_add_outlined,
          page: DepartmentInboxPage(
            departmentId: departmentId,
            headId: userId,
            assignmentMode: true,
          ),
        ),
        (
          title: 'Verificar reparaciones',
          detail: 'Aprueba o devuelve la evidencia de reparación',
          icon: Icons.verified_outlined,
          page: departmentId == null
              ? null
              : RepairReviewsPage(departmentId: departmentId!, headId: userId),
        ),
      ],
      UserRole.municipalWorker => [
        (
          title: 'Mis tareas',
          detail: 'Inicia la atención y envía fotos de la reparación',
          icon: Icons.construction_outlined,
          page: MyTasksPage(workerId: userId, departmentId: departmentId),
        ),
      ],
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.verified_user_outlined,
                      color: colors.secondary,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleLarge),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            for (final module in modules)
              _ModuleCard(
                title: module.title,
                detail: module.detail,
                icon: module.icon,
                page: module.page,
              ),
          ],
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.title,
    required this.detail,
    required this.icon,
    required this.page,
  });

  final String title;
  final String detail;
  final IconData icon;
  final Widget? page;

  @override
  Widget build(BuildContext context) {
    final destination = page;
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(detail),
        ),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: colors.primary, size: 20),
        ),
        trailing: destination == null
            ? null
            : Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurfaceVariant,
                size: 20,
              ),
        enabled: destination != null,
        onTap: destination == null
            ? null
            : () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => destination)),
      ),
    );
  }
}
