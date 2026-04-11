import '../../domain/entities/health_data.dart';
import '../../domain/repositories/health_repository.dart';
import '../datasources/local/health_local_datasource.dart';
import '../datasources/remote/health_connect_datasource.dart';

class HealthRepositoryImpl implements HealthRepository {
  final HealthLocalDatasource _local;
  final HealthConnectDatasource _remote;

  HealthRepositoryImpl(this._local, this._remote);

  @override
  Future<void> syncFromHealthConnect({int days = 7}) async {
    final available = await _remote.isAvailable();
    if (!available) return;

    final hasPermission = await _remote.requestPermissions();
    if (!hasPermission) return;

    final sleep = await _remote.fetchSleep(days: days);
    final activity = await _remote.fetchActivity(days: days);

    // Очищаем старые данные за этот период и перезаписываем
    await _local.clearSleepData();
    await _local.clearActivityData();
    await _local.saveSleepData(sleep);
    await _local.saveActivityData(activity);
  }

  @override
  Future<List<SleepData>> getSleepData({int days = 30}) =>
      _local.getSleepData(days: days);

  @override
  Future<List<ActivityData>> getActivityData({int days = 30}) =>
      _local.getActivityData(days: days);

  @override
  Future<void> saveDailySummary(DailyHealthSummary summary) =>
      _local.saveSummary(summary);

  @override
  Future<List<DailyHealthSummary>> getDailySummaries({int days = 30}) =>
      _local.getSummaries(days: days);
}
