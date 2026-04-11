package com.example.app1

import android.os.Bundle
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.StepsRecord
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.Instant
import java.time.temporal.ChronoUnit

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.app1/health"
    private lateinit var healthClient: HealthConnectClient

    // Нужные разрешения
    private val permissions = setOf(
        HealthPermission.getReadPermission(SleepSessionRecord::class),
        HealthPermission.getReadPermission(StepsRecord::class),
        HealthPermission.getReadPermission(HeartRateRecord::class),
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAvailable" -> {
                        val status = HealthConnectClient.getSdkStatus(this)
                        result.success(status == HealthConnectClient.SDK_AVAILABLE)
                    }

                    "requestPermissions" -> {
                        val status = HealthConnectClient.getSdkStatus(this)
                        if (status != HealthConnectClient.SDK_AVAILABLE) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        healthClient = HealthConnectClient.getOrCreate(this)
                        CoroutineScope(Dispatchers.IO).launch {
                            try {
                                val granted = healthClient.permissionController
                                    .getGrantedPermissions()
                                val allGranted = permissions.all { it in granted }
                                withContext(Dispatchers.Main) {
                                    if (allGranted) {
                                        result.success(true)
                                    } else {
                                        // Запрашиваем разрешения через стандартный диалог
                                        val contract =
                                            HealthConnectClient.createRequestPermissionResultContract()
                                        // Для simplicity возвращаем false —
                                        // пользователь должен выдать разрешения вручную
                                        result.success(false)
                                    }
                                }
                            } catch (e: Exception) {
                                withContext(Dispatchers.Main) {
                                    result.error("PERMISSION_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    "getSleepData" -> {
                        val days = call.argument<Int>("days") ?: 7
                        CoroutineScope(Dispatchers.IO).launch {
                            try {
                                val client = HealthConnectClient.getOrCreate(this@MainActivity)
                                val end = Instant.now()
                                val start = end.minus(days.toLong(), ChronoUnit.DAYS)
                                val request = ReadRecordsRequest(
                                    SleepSessionRecord::class,
                                    TimeRangeFilter.between(start, end)
                                )
                                val response = client.readRecords(request)
                                val list = response.records.map { record ->
                                    val durationMinutes = ChronoUnit.MINUTES.between(
                                        record.startTime, record.endTime
                                    ).toInt()
                                    mapOf(
                                        "dateMs" to record.startTime.toEpochMilli(),
                                        "durationMinutes" to durationMinutes,
                                        "source" to "health_connect"
                                    )
                                }
                                withContext(Dispatchers.Main) { result.success(list) }
                            } catch (e: Exception) {
                                withContext(Dispatchers.Main) {
                                    result.error("SLEEP_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    "getActivityData" -> {
                        val days = call.argument<Int>("days") ?: 7
                        CoroutineScope(Dispatchers.IO).launch {
                            try {
                                val client = HealthConnectClient.getOrCreate(this@MainActivity)
                                val end = Instant.now()
                                val start = end.minus(days.toLong(), ChronoUnit.DAYS)

                                // Шаги
                                val stepsRequest = ReadRecordsRequest(
                                    StepsRecord::class,
                                    TimeRangeFilter.between(start, end)
                                )
                                val stepsResponse = client.readRecords(stepsRequest)

                                // Агрегируем шаги по дням
                                val stepsByDay = mutableMapOf<Long, Long>()
                                for (record in stepsResponse.records) {
                                    val dayMs = floorToDay(record.startTime.toEpochMilli())
                                    stepsByDay[dayMs] =
                                        (stepsByDay[dayMs] ?: 0L) + record.count
                                }

                                // Пульс
                                val hrRequest = ReadRecordsRequest(
                                    HeartRateRecord::class,
                                    TimeRangeFilter.between(start, end)
                                )
                                val hrResponse = client.readRecords(hrRequest)
                                val hrByDay = mutableMapOf<Long, MutableList<Double>>()
                                for (record in hrResponse.records) {
                                    val dayMs = floorToDay(record.startTime.toEpochMilli())
                                    val list = hrByDay.getOrPut(dayMs) { mutableListOf() }
                                    record.samples.forEach { list.add(it.beatsPerMinute.toDouble()) }
                                }

                                val allDays = (stepsByDay.keys + hrByDay.keys).toSet()
                                val result_list = allDays.map { dayMs ->
                                    val hrList = hrByDay[dayMs]
                                    val avgHr = if (!hrList.isNullOrEmpty())
                                        hrList.average() else null
                                    mapOf(
                                        "dateMs" to dayMs,
                                        "steps" to (stepsByDay[dayMs] ?: 0L).toInt(),
                                        "heartRate" to avgHr
                                    )
                                }

                                withContext(Dispatchers.Main) { result.success(result_list) }
                            } catch (e: Exception) {
                                withContext(Dispatchers.Main) {
                                    result.error("ACTIVITY_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /** Обнуляет время до начала дня (UTC) */
    private fun floorToDay(epochMs: Long): Long {
        val msPerDay = 86_400_000L
        return (epochMs / msPerDay) * msPerDay
    }
}
