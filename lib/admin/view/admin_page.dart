import 'package:flutter/material.dart';
import 'package:zita_conecta/admin/admin_repository.dart';
import 'package:zita_conecta/users/user_profile_repository.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({
    super.key,
    required this.currentUserId,
    this.initialTab = 0,
  });

  final String currentUserId;
  final int initialTab;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final repository = AdminRepository();

  late final Stream<List<Department>> departmentsStream;
  late final Stream<List<ManagedUser>> usersStream;

  @override
  void initState() {
    super.initState();

    departmentsStream = repository.watchDepartments();
    usersStream = repository.watchUsers();
  }

  String roleName(UserRole role) {
    return switch (role) {
      UserRole.citizen => 'Ciudadano',
      UserRole.admin => 'Administrador',
      UserRole.departmentHead => 'Responsable de departamento',
      UserRole.municipalWorker => 'Personal municipal',
    };
  }

  Future<void> departmentForm({Department? department}) async {
    String name = department?.name ?? '';

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            department == null ? 'Nuevo departamento' : 'Editar departamento',
          ),
          content: TextFormField(
            initialValue: name,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Nombre'),
            onChanged: (value) => name = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (name.trim().isNotEmpty) {
                  Navigator.pop(dialogContext, name.trim());
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (result == null || !mounted) return;

    try {
      await repository.saveDepartment(result, id: department?.id);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Departamento guardado')));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar el departamento')),
      );
    }
  }

  Future<void> roleForm(ManagedUser user, List<Department> departments) async {
    UserRole role = user.role;

    String? departmentId =
        departments.any((department) => department.id == user.departmentId)
        ? user.departmentId
        : null;

    final result = await showDialog<({UserRole role, String? departmentId})>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final requiresDepartment =
                role == UserRole.departmentHead ||
                role == UserRole.municipalWorker;

            return AlertDialog(
              title: const Text('Asignar rol'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.email),

                  const SizedBox(height: 16),

                  DropdownButton<UserRole>(
                    value: role,
                    isExpanded: true,
                    items: UserRole.values.map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(
                          roleName(value),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setDialogState(() {
                        role = value;
                        departmentId = null;
                      });
                    },
                  ),

                  if (requiresDepartment) ...[
                    const SizedBox(height: 12),

                    DropdownButton<String>(
                      value: departmentId,
                      isExpanded: true,
                      hint: const Text('Departamento'),
                      items: departments.map((department) {
                        return DropdownMenuItem(
                          value: department.id,
                          child: Text(
                            department.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          departmentId = value;
                        });
                      },
                    ),
                  ],
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancelar'),
                ),

                TextButton(
                  onPressed: requiresDepartment && departmentId == null
                      ? null
                      : () {
                          Navigator.pop(dialogContext, (
                            role: role,
                            departmentId: requiresDepartment
                                ? departmentId
                                : null,
                          ));
                        },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    try {
      await repository.assignRole(user.uid, result.role, result.departmentId);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Usuario actualizado')));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo actualizar el usuario')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,

      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administración'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFF35D3AD),
            tabs: [
              Tab(text: 'Departamentos'),
              Tab(text: 'Usuarios'),
            ],
          ),
        ),

        body: StreamBuilder<List<Department>>(
          stream: departmentsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Error al consultar departamentos'),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final departments = snapshot.data!;

            return TabBarView(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => departmentForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Nuevo departamento'),
                        ),
                      ),
                    ),

                    Expanded(
                      child: departments.isEmpty
                          ? const Center(
                              child: Text('Todavía no hay departamentos'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: departments.length,
                              itemBuilder: (context, index) {
                                final department = departments[index];

                                return Card(
                                  child: ListTile(
                                    leading: const Icon(Icons.business),
                                    title: Text(department.name),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => departmentForm(
                                        department: department,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),

                StreamBuilder<List<ManagedUser>>(
                  stream: usersStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Error al consultar usuarios'),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final users = snapshot.data!;

                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];

                        final departmentNames = departments
                            .where(
                              (department) =>
                                  department.id == user.departmentId,
                            )
                            .map((department) => department.name);

                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.person),
                            title: Text(
                              user.name.isEmpty ? user.email : user.name,
                            ),
                            subtitle: Text(
                              [
                                user.email,
                                roleName(user.role),
                                ...departmentNames,
                              ].join('\n'),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.manage_accounts),
                              onPressed: user.uid == widget.currentUserId
                                  ? null
                                  : () => roleForm(user, departments),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
