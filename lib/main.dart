import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/notes_home_screen.dart';
import 'screens/upload_note_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ders Notu',
      theme: ThemeData(useMaterial3: true),
      initialRoute: "/login",
      routes: {
        "/login": (_) => const LoginScreen(),
        "/register": (_) => const RegisterScreen(),
        "/home": (_) => const NotesHomeScreen(),
        "/upload": (_) => const UploadNoteScreen(),
      },
    );
  }
}