import 'package:flutter/material.dart';
import 'app.dart';
import 'presentation/state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initialize();
  runApp(KaleeCloneApp(controller: controller));
}
