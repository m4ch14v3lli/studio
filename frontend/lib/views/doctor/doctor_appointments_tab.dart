import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_client.dart';

class DoctorAppointmentsTab extends StatefulWidget {
  const DoctorAppointmentsTab({super.key});

  @override
  State<DoctorAppointmentsTab> createState() => _DoctorAppointmentsTabState();
}

class _DoctorAppointmentsTabState extends State<DoctorAppointmentsTab> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _appointments = [];

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<ApiClient>();
      final result = await api.get('/appointments/schedule');
      if (result is List) {
        _appointments = result.cast<Map<String, dynamic>>();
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
                onPressed: _loadSchedule,
                child: const Text('Retry'),
              )
            ],
          ),
        ),
      );
    }

    if (_appointments.isEmpty) {
      return const Center(child: Text('No upcoming appointments.'));
    }

    return RefreshIndicator(
      onRefresh: _loadSchedule,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _appointments.length,
        itemBuilder: (context, index) {
          final appt = _appointments[index];
          final id = appt['id'] as String?;
          final patientName = appt['patient_name'] as String? ?? 'Patient';
          final hospitalName = appt['hospital_name'] as String? ?? 'N/A';
          final date = appt['date']?.toString() ?? '';
          final time = appt['time']?.toString() ?? '';
          final status = appt['status']?.toString() ?? '';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    patientName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text('Hospital: $hospitalName'),
                  Text('Date: $date  Time: $time'),
                  const SizedBox(height: 4),
                  Chip(
                    label: Text(status.toUpperCase()),
                    backgroundColor: _statusColor(context, status),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (status == 'pending') ...[
                        FilledButton(
                          onPressed: () => _updateStatus(appt, 'accepted'),
                          child: const Text('Accept'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => _updateStatus(appt, 'rejected'),
                          child: const Text('Reject'),
                        ),
                      ] else if (status == 'accepted' && id != null) ...[
                        FilledButton(
                          onPressed: () => _createTelemedicineSession(id),
                          child: const Text('Create Telemedicine Session'),
                        ),
                      ]
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _statusColor(BuildContext context, String status) {
    switch (status) {
      case 'accepted':
        return Colors.green.withOpacity(0.15);
      case 'rejected':
      case 'cancelled':
        return Colors.red.withOpacity(0.15);
      default:
        return Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5);
    }
  }

  Future<void> _updateStatus(Map<String, dynamic> appt, String status) async {
    final id = appt['id'] as String?;
    if (id == null) return;
    try {
      final api = context.read<ApiClient>();
      final updated = await api.patch('/appointments/$id/status', {'status': status});
      if (!mounted) return;
      setState(() {
        final index = _appointments.indexWhere((a) => a['id'] == id);
        if (index != -1) {
          _appointments[index] = updated;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Appointment $status')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update: $e')),
      );
    }
  }

  Future<void> _createTelemedicineSession(String appointmentId) async {
    try {
      final api = context.read<ApiClient>();
      await api.post('/telemedicine/sessions', {
        'appointmentId': appointmentId,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Telemedicine session created')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create session: $e')),
      );
    }
  }
}

