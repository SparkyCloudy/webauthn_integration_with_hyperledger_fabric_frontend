import 'package:auto_injector/auto_injector.dart' show AutoInjector;
import 'package:siakad_web/core/di/base_module.dart' show BaseModule;
import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;

import 'data/datasources/admin_user_management_remote_data_source.dart'
    show
        AdminUserManagementRemoteDataSource,
        AdminUserManagementRemoteDataSourceImpl;
import 'data/repositories/admin_user_management_repository_impl.dart'
    show AdminUserManagementRepositoryImpl;
import 'domain/repositories/admin_user_management_repository.dart'
    show AdminUserManagementRepository;
import 'domain/usecases/admin_user_management_usecases.dart'
    show RegisterUserUseCase;

class AdminUserManagementModule implements BaseModule {
  AdminUserManagementModule() {
    _i.addInjector(ServiceProvider.injector);

    _i.add<AdminUserManagementRemoteDataSource>(
      AdminUserManagementRemoteDataSourceImpl.new,
    );
    _i.add<AdminUserManagementRepository>(AdminUserManagementRepositoryImpl.new);
    _i.commit();

    _export.add<RegisterUserUseCase>(
      () => RegisterUserUseCase(_i.get()),
    );
    _export.commit();
  }

  final AutoInjector _export = AutoInjector(tag: 'AdminUserManagementModule');
  final AutoInjector _i = AutoInjector(
    tag: '_internal_AdminUserManagementModule',
  );

  @override
  T get<T>() => _export.get<T>();

  @override
  void dispose() {
    _i.dispose();
    _export.disposeRecursive();
    _export.dispose();
  }
}
