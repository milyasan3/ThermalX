import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/print_queue_service.dart';
import 'services/bluetooth_service.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BluetoothService()),
        ChangeNotifierProvider(create: (_) => PrintQueueService()),
      ],
      child: const ThermalPdfApp(),
    ),
  );
}

class ThermalPdfApp extends StatelessWidget {
  const ThermalPdfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thermal PDF 80mm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
