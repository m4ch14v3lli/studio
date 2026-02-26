import 'package:flutter/material.dart';

import '../common/notifications_tab.dart';

class HospitalDashboard extends StatelessWidget {
  const HospitalDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Hospital Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Services'),
              Tab(text: 'Staff & Schedules'),
              Tab(text: 'Appointments'),
              Tab(text: 'Notifications'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            Center(child: Text('Manage services & departments')),
            Center(child: Text('Manage doctors & staff schedules')),
            Center(child: Text('Hospital appointments & billing')),
            NotificationsTab(),
          ],
        ),
      ),
    );
  }
}

