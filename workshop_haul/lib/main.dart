import 'package:flutter/material.dart';
import 'services/account_service.dart';
import 'screens/home_screen.dart';
import 'utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AccountService().init();
  runApp(const WorkshopHaulApp());
}

class WorkshopHaulApp extends StatelessWidget {
  const WorkshopHaulApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WorkshopHaul',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
