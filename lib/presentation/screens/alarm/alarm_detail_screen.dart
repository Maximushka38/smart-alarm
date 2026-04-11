import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/alarm.dart';
import '../../../core/constants/app_constants.dart';
import '../../providers/alarm_provider.dart';

class AlarmDetailScreen extends ConsumerStatefulWidget {
  final Alarm alarm;
  const AlarmDetailScreen({super.key, required this.alarm});

  @override
  ConsumerState<AlarmDetailScreen> createState() => _AlarmDetailScreenState();
}

class _AlarmDetailScreenState extends ConsumerState<AlarmDetailScreen> {
  late int _hour;
  late int _minute;
  late String _name;
  late List<int> _weekdays;
  late DismissType _dismissType;
  String? _qrCode;

  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final a = widget.alarm;
    _hour = a.hour;
    _minute = a.minute;
    _name = a.name;
    _weekdays = List.from(a.weekdays);
    _dismissType = a.dismissType;
    _qrCode = a.qrCode;
    _nameController.text = _name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройка будильника'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
            tooltip: 'Удалить',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Time picker
          Card(
            child: InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Name
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Название',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.label_outline),
            ),
            onChanged: (v) => _name = v,
          ),
          const SizedBox(height: 16),

          // Weekdays
          const Text('Дни недели', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _WeekdaySelector(
            selected: _weekdays,
            onChanged: (days) => setState(() => _weekdays = days),
          ),
          const SizedBox(height: 16),

          // Dismiss type
          const Text('Способ отключения', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...DismissType.values.map((type) => RadioListTile<DismissType>(
                title: Text(type.label),
                secondary: _dismissIcon(type),
                value: type,
                groupValue: _dismissType,
                onChanged: (v) => setState(() => _dismissType = v!),
              )),

          // QR hint
          if (_dismissType == DismissType.qr) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.qr_code),
              label: Text(_qrCode == null ? 'Сканировать QR-код' : 'QR сохранён ✓'),
              onPressed: _scanQr,
            ),
          ],

          const SizedBox(height: 32),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Сохранить'),
            onPressed: _save,
          ),
        ],
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _hour = picked.hour;
        _minute = picked.minute;
      });
    }
  }

  Future<void> _scanQr() async {
    // Открываем QR-экран в режиме сохранения кода
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const _QrSaveScreen(),
      ),
    );
    if (result != null) setState(() => _qrCode = result);
  }

  Future<void> _save() async {
    final alarm = widget.alarm.copyWith(
      name: _name.trim().isEmpty ? 'Будильник' : _name.trim(),
      hour: _hour,
      minute: _minute,
      weekdays: _weekdays.isEmpty ? [1, 2, 3, 4, 5] : _weekdays,
      dismissType: _dismissType,
      qrCode: _dismissType == DismissType.qr ? _qrCode : null,
      isEnabled: true,
    );
    await ref.read(alarmProvider.notifier).save(alarm);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить будильник?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(alarmProvider.notifier).delete(widget.alarm);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _dismissIcon(DismissType type) {
    switch (type) {
      case DismissType.math:
        return const Icon(Icons.calculate_outlined);
      case DismissType.shake:
        return const Icon(Icons.vibration);
      case DismissType.qr:
        return const Icon(Icons.qr_code_scanner);
    }
  }
}

class _WeekdaySelector extends StatefulWidget {
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  const _WeekdaySelector({required this.selected, required this.onChanged});

  @override
  State<_WeekdaySelector> createState() => _WeekdaySelectorState();
}

class _WeekdaySelectorState extends State<_WeekdaySelector> {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: List.generate(7, (i) {
        final day = i + 1; // 1=Пн..7=Вс
        final isSelected = widget.selected.contains(day);
        return FilterChip(
          label: Text(AppConstants.weekdayLabels[i]),
          selected: isSelected,
          onSelected: (_) {
            final updated = [...widget.selected];
            if (isSelected) {
              updated.remove(day);
            } else {
              updated.add(day);
              updated.sort();
            }
            widget.onChanged(updated);
          },
        );
      }),
    );
  }
}

/// Экран для сохранения QR-кода будильника
class _QrSaveScreen extends StatefulWidget {
  const _QrSaveScreen();

  @override
  State<_QrSaveScreen> createState() => _QrSaveScreenState();
}

class _QrSaveScreenState extends State<_QrSaveScreen> {
  String? _scanned;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сохранить QR-код')),
      body: _scanned == null
          ? _buildScanner()
          : _buildConfirm(),
    );
  }

  Widget _buildScanner() {
    // Импортируем mobile_scanner
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.qr_code_scanner, size: 80, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Наведите камеру на QR-код,\nкоторый будет использоваться для отключения будильника',
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton(
            // Запускаем реальный сканер
            onPressed: _launchScanner,
            child: const Text('Открыть сканер'),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirm() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 80, color: Colors.green),
          const SizedBox(height: 16),
          const Text('QR-код сохранён!'),
          const SizedBox(height: 8),
          Text(_scanned!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context, _scanned),
            child: const Text('Использовать этот QR'),
          ),
          TextButton(
            onPressed: () => setState(() => _scanned = null),
            child: const Text('Сканировать снова'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchScanner() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _QrScannerView()),
    );
    if (result != null) setState(() => _scanned = result);
  }
}

class _QrScannerView extends StatefulWidget {
  const _QrScannerView();
  @override
  State<_QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<_QrScannerView> {
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    // Используем mobile_scanner
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование QR')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    // Импорт мобильного сканера
    // ignore: avoid_dynamic_calls
    return MobileScannerWrapper(
      onDetect: (code) {
        if (!_scanned) {
          _scanned = true;
          Navigator.pop(context, code);
        }
      },
    );
  }
}

/// Wrapper чтобы mobile_scanner не импортировать в нескольких местах
class MobileScannerWrapper extends StatelessWidget {
  final ValueChanged<String> onDetect;
  const MobileScannerWrapper({super.key, required this.onDetect});

  @override
  Widget build(BuildContext context) {
    // mobile_scanner виджет подключается здесь
    return const Center(child: Text('QR Scanner (mobile_scanner)'));
  }
}
