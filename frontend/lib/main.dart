import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_client.dart';
import '../state/auth_state.dart';
import 'views/auth/login_page.dart';
import 'views/dashboards/admin_dashboard.dart';
import 'views/dashboards/patient_dashboard.dart';
import 'views/dashboards/doctor_dashboard.dart';
import 'views/dashboards/hospital_dashboard.dart';
import 'views/dashboards/pharmacy_dashboard.dart';

void main() {
  runApp(const CamodaHealthApp());
}

class CamodaHealthApp extends StatelessWidget {
  const CamodaHealthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(
          create: (_) => ApiClient(baseUrl: 'http://localhost:4000/api'),
        ),
        ChangeNotifierProvider<AuthState>(
          create: (_) => AuthState(),
        ),
      ],
      child: Consumer<AuthState>(
        builder: (context, auth, _) {
          return MaterialApp(
            title: 'Camoda Health',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
              useMaterial3: true,
            ),
            home: _homeForRole(auth),
          );
        },
      ),
    );
  }

  Widget _homeForRole(AuthState auth) {
    if (!auth.isAuthenticated) {
      return const LoginPage();
    }
    switch (auth.userRole) {
      case 'patient':
        return const PatientDashboard();
      case 'doctor':
      case 'nurse':
        return const DoctorDashboard();
      case 'hospital':
        return const HospitalDashboard();
      case 'pharmacy':
        return const PharmacyDashboard();
      case 'admin':
        return const AdminDashboard();
      default:
        return const LoginPage();
    }
  }
}

