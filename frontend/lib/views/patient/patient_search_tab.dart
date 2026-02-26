import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_client.dart';

class PatientSearchTab extends StatefulWidget {
  const PatientSearchTab({super.key});

  @override
  State<PatientSearchTab> createState() => _PatientSearchTabState();
}

class _PatientSearchTabState extends State<PatientSearchTab> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _doctors = [];

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  Future<void> _loadDoctors() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<ApiClient>();
      final result = await api.get('/users/search?role=doctor');
      if (result is List) {
        _doctors = result.cast<Map<String, dynamic>>();
      } else {
        _error = 'Unexpected response format from server';
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _loadDoctors,
                child: const Text('Retry'),
              )
            ],
          ),
        ),
      );
    }

    if (_doctors.isEmpty) {
      return const Center(child: Text('No doctors found.'));
    }

    return RefreshIndicator(
      onRefresh: _loadDoctors,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _doctors.length,
        itemBuilder: (context, index) {
          final doctor = _doctors[index];
          final profile = (doctor['profile_info'] as Map<String, dynamic>?) ?? {};
          final specialty = profile['specialty'] as String? ?? 'General';
          final location = profile['location'] as String? ?? 'Unknown location';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: ListTile(
              title: Text(doctor['name'] as String? ?? 'Doctor'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(specialty),
                  Text(
                    location,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              trailing: FilledButton(
                onPressed: () => _bookAppointment(doctor),
                child: const Text('Book'),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _bookAppointment(Map<String, dynamic> doctor) async {
    final now = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (selectedDate == null) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (selectedTime == null) return;

    final dateStr =
        '${selectedDate.year.toString().padLeft(4, '0')}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}:00';

    try {
      final api = context.read<ApiClient>();
      await api.post('/appointments', {
        'doctorId': doctor['id'],
        'hospitalId': null,
        'date': dateStr,
        'time': timeStr,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment requested')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to book: $e')),
      );
    }
  }
}

