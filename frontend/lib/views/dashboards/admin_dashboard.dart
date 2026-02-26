import 'package:flutter/material.dart';

import '../common/notifications_tab.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Providers'),
              Tab(text: 'Analytics'),
              Tab(text: 'Notifications'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            Center(child: Text('Manage all users & roles')),
            Center(child: Text('Hospitals, pharmacies, doctors, nurses')),
            Center(child: Text('Revenue & usage analytics')),
            NotificationsTab(),
          ],
        ),
      ),
    );
  }
}

