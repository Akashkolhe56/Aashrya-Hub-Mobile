import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

final electricityMetersProvider = FutureProvider.autoDispose<List<ElectricityMeterModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/bills/meters');
  final raw = (res['meters'] as List<dynamic>?) ?? const [];
  return raw.map((e) => ElectricityMeterModel.fromJson(e as Map<String, dynamic>)).toList();
});

class ElectricityMetersScreen extends ConsumerStatefulWidget {
  const ElectricityMetersScreen({super.key});

  @override
  ConsumerState<ElectricityMetersScreen> createState() => _ElectricityMetersScreenState();
}

class _ElectricityMetersScreenState extends ConsumerState<ElectricityMetersScreen> {
  Future<void> _openCreateMeterSheet() async {
    final unitsRes = await ref.read(apiClientProvider).get('/units');
    final rawUnits = (unitsRes['items'] as List<dynamic>?) ?? (unitsRes['units'] as List<dynamic>?) ?? const [];
    final units = rawUnits
        .map((e) => UnitModel.fromJson(e as Map<String, dynamic>))
        .where((u) => u.occupancyStatus != 'ARCHIVED')
        .toList();
    if (!mounted) return;
    if (units.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a rental unit first before adding an electricity meter.')),
      );
      return;
    }

    String unitId = units.first.id;
    final meterNoCtrl = TextEditingController();
    final labelCtrl = TextEditingController(text: 'Main Meter');
    final rateCtrl = TextEditingController(text: '8');
    bool saving = false;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add Electricity Meter', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: unitId,
                  decoration: const InputDecoration(labelText: 'Unit / Room / Shop'),
                  items: units
                      .map((u) => DropdownMenuItem(value: u.id, child: Text(u.unitNumber)))
                      .toList(),
                  onChanged: (v) => setSheetState(() => unitId = v ?? unitId),
                ),
                const SizedBox(height: 10),
                TextField(controller: meterNoCtrl, decoration: const InputDecoration(labelText: 'Meter Number')),
                const SizedBox(height: 10),
                TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label')),
                const SizedBox(height: 10),
                TextField(
                  controller: rateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Rate per Unit (₹)'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (meterNoCtrl.text.trim().isEmpty) return;
                          setSheetState(() => saving = true);
                          try {
                            await ref.read(apiClientProvider).post('/bills/meters', data: {
                              'unitId': unitId,
                              'meterNumber': meterNoCtrl.text.trim(),
                              'label': labelCtrl.text.trim(),
                              'ratePerUnitPaise': (num.tryParse(rateCtrl.text) ?? 0).round() * 100,
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Saving…' : 'Create Meter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (created == true) ref.invalidate(electricityMetersProvider);
  }

  Future<void> _openMeterReadingsSheet(ElectricityMeterModel meter) async {
    final prevCtrl = TextEditingController(text: '0');
    final currCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    List<MeterReadingModel> readings = const [];

    try {
      final res = await ref.read(apiClientProvider).get('/bills/meters/${meter.id}/readings');
      final raw = (res['readings'] as List<dynamic>?) ?? const [];
      readings = raw.map((e) => MeterReadingModel.fromJson(e as Map<String, dynamic>)).toList();
      if (readings.isNotEmpty) {
        prevCtrl.text = readings.first.currentReading.toString();
      }
    } catch (_) {}

    if (!mounted) return;
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${meter.meterNumber} (${meter.label})',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                Text(
                  'Rate: ${formatInrFromPaise(meter.ratePerUnitPaise)} / unit',
                  style: const TextStyle(color: AppColors.slate, fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Reading Date (YYYY-MM-DD)')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: prevCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Previous Reading'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: currCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Current Reading'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final prev = num.tryParse(prevCtrl.text) ?? 0;
                          final curr = num.tryParse(currCtrl.text) ?? -1;
                          if (curr < prev) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('Current reading must be >= previous reading.')),
                            );
                            return;
                          }
                          setSheetState(() => busy = true);
                          try {
                            await ref.read(apiClientProvider).post('/bills/meters/${meter.id}/readings', data: {
                              'readingDate': dateCtrl.text.trim(),
                              'previousReading': prev,
                              'currentReading': curr,
                            });
                            final nextRes =
                                await ref.read(apiClientProvider).get('/bills/meters/${meter.id}/readings');
                            final rawNext = (nextRes['readings'] as List<dynamic>?) ?? const [];
                            setSheetState(() {
                              readings = rawNext
                                  .map((e) => MeterReadingModel.fromJson(e as Map<String, dynamic>))
                                  .toList();
                              prevCtrl.text = curr.toString();
                              currCtrl.clear();
                            });
                          } on ApiException catch (e) {
                            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          } finally {
                            if (ctx.mounted) setSheetState(() => busy = false);
                          }
                        },
                  child: Text(busy ? 'Recording…' : 'Record Meter Reading'),
                ),
                const SizedBox(height: 14),
                const Text('Reading History', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                if (readings.isEmpty)
                  const Text('No meter readings recorded yet.', style: TextStyle(color: AppColors.slate))
                else
                  ...readings.take(6).map(
                        (r) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${r.previousReading} → ${r.currentReading} (${r.unitsConsumed} units)'),
                          subtitle: Text(formatDateShort(r.readingDate)),
                          trailing: Text(
                            formatInrFromPaise(r.totalChargePaise),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncMeters = ref.watch(electricityMetersProvider);
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Electricity Meters & Readings')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateMeterSheet,
        icon: const Icon(Icons.electric_meter_outlined),
        label: const Text('Add Meter'),
      ),
      body: Column(
        children: [
          if (isOffline) OfflineBanner(onRetry: () => ref.invalidate(electricityMetersProvider)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(electricityMetersProvider.future),
              child: asyncMeters.when(
                loading: () => const LoadingStateView(label: 'Loading electricity meters…'),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [ErrorStateCard(error: err, onRetry: () => ref.invalidate(electricityMetersProvider))],
                ),
                data: (meters) {
                  if (meters.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        EmptyStateCard(
                          title: 'No electricity meters registered',
                          description: 'Add meters per unit to calculate electricity charges from meter readings.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    itemCount: meters.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final m = meters[idx];
                      return Card(
                        child: ListTile(
                          title: Text('${m.meterNumber} · ${m.label}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${m.propertyName ?? ''} ${m.unitCode ?? ''} · Rate ${formatInrFromPaise(m.ratePerUnitPaise)}/unit',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _openMeterReadingsSheet(m),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
