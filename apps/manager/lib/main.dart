import 'package:flutter/material.dart';
import 'package:odontobit/screens/main_screen.dart'; // Make sure this path is correct

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {const MyApp({super.key});

@override
Widget build(BuildContext context) {
  return MaterialApp(
    title: 'Odontobit',
    theme: ThemeData(
      primarySwatch: Colors.blue,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    ),
    debugShowCheckedModeBanner: false,
    home: const MainScreen(),
  );
}
}