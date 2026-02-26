import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_client.dart';

class PatientAppointmentsTab extends StatefulWidget {
  const PatientAppointmentsTab({super.key});

  @override
  State<PatientAppointmentsTab> createState() => _PatientAppointmentsTabState();
}

class _PatientAppointmentsTabState extends State<PatientAppointmentsTab> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _appointments = [];
  final Map<String, Map<String, dynamic>> _sessionsByAppointmentId = {};

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() {
      _loading = true;
      _error = null;
      _sessionsByAppointmentId.clear();
    });
    try {
      final api = context.read<ApiClient>();
      final result = await api.get('/appointments/me');
      if (result is List) {
        _appointments = result.cast<Map<String, dynamic>>();

        // Optionally load telemedicine sessions for accepted appointments
        for (final appt in _appointments) {
          final id = appt['id'] as String?;
          if (id == null) continue;
          try {
            final session = await api.get('/telemedicine/sessions/$id');
            if (session is Map<String, dynamic>) {
              _sessionsByAppointmentId[id] = session;
            }
          } catch (_) {
            // 404 means no session; ignore other errors for now
          }
        }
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
                onPressed: _loadAppointments,
                child: const Text('Retry'),
              )
            ],
          ),
        ),
      );
    }

    if (_appointments.isEmpty) {
      return const Center(child: Text('No appointments yet.'));
    }

    return RefreshIndicator(
      onRefresh: _loadAppointments,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _appointments.length,
        itemBuilder: (context, index) {
          final appt = _appointments[index];
          final id = appt['id'] as String?;
          final doctorName = appt['doctor_name'] as String? ?? 'Doctor';
          final hospitalName = appt['hospital_name'] as String? ?? 'N/A';
          final date = appt['date']?.toString() ?? '';
          final time = appt['time']?.toString() ?? '';
          final status = appt['status']?.toString() ?? '';
          final session = id != null ? _sessionsByAppointmentId[id] : null;

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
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
                      if (status == 'accepted')
                        FilledButton(
                          onPressed: () => _payWithMpesa(appt),
                          child: const Text('Pay with Mpesa'),
                        ),
                      if (session != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => _showTelemedicineDialog(session),
                          child: const Text('Join Telemedicine'),
                        ),
                      ],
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

  Future<void> _payWithMpesa(Map<String, dynamic> appt) async {
    final amountController = TextEditingController(text: '1000');
    final phoneController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Pay with Mpesa'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mpesa phone number'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Pay'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;

    final amount = double.tryParse(amountController.text.trim());
    final phone = phoneController.text.trim();
    if (amount == null || amount <= 0 || phone.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid amount and phone number')),
      );
      return;
    }

    try {
      final api = context.read<ApiClient>();
      await api.post('/payments', {
        'appointmentId': appt['id'],
        'amount': amount,
        'method': 'mpesa',
        'metadata': {'phoneNumber': phone},
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment processed')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: $e')),
      );
    }
  }

  Future<void> _showTelemedicineDialog(Map<String, dynamic> session) async {
    final url = (session['join_url_patient'] ??
            session['joinUrlPatient'] ??
            session['join_url'] ??
            '') as String;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Telemedicine Session'),
          content: SelectableText(
            url.isEmpty
                ? 'Join URL not available. Please contact support.'
                : 'Use this link to join:\n$url',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}

