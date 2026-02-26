import 'package:flutter/material.dart';

import '../common/notifications_tab.dart';
import '../patient/patient_appointments_tab.dart';
import '../patient/patient_search_tab.dart';

class PatientDashboard extends StatelessWidget {
  const PatientDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Patient Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Search'),
              Tab(text: 'Appointments'),
              Tab(text: 'Prescriptions'),
              Tab(text: 'Payments'),
              Tab(text: 'Notifications'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            PatientSearchTab(),
            PatientAppointmentsTab(),
            Center(child: Text('Your prescriptions')),
            Center(child: Text('Your payments & insurance')),
            NotificationsTab(),
          ],
        ),
      ),
    );
  }
}

