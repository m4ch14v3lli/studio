import 'package:flutter/material.dart';

import '../common/notifications_tab.dart';
import '../doctor/doctor_appointments_tab.dart';

class DoctorDashboard extends StatelessWidget {
  const DoctorDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Doctor/Nurse Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Schedule'),
              Tab(text: 'Appointments'),
              Tab(text: 'Telemedicine'),
              Tab(text: 'Notifications'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            Center(child: Text('Your schedule')),
            DoctorAppointmentsTab(),
            Center(child: Text('Telemedicine sessions')),
            NotificationsTab(),
          ],
        ),
      ),
    );
  }
}

