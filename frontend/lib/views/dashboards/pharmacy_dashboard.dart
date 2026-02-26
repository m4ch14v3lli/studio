import 'package:flutter/material.dart';

import '../common/notifications_tab.dart';

class PharmacyDashboard extends StatelessWidget {
  const PharmacyDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pharmacy Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Medicines'),
              Tab(text: 'Orders'),
              Tab(text: 'Delivery'),
              Tab(text: 'Notifications'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            Center(child: Text('List & manage medicines')),
            Center(child: Text('Online orders with prescriptions')),
            Center(child: Text('Delivery tracking')),
            NotificationsTab(),
          ],
        ),
      ),
    );
  }
}

