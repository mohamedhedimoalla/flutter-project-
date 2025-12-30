// lib/main.dart
//
// Restored full app main.dart based on your document.
// All features restored (Firebase auth, CRUD, timer, stats, shelves, challenges, achievements, upload, seeding).
// The only thing NOT restored: the UI/dialog that allowed entering arbitrary URLs to fetch/import books.
// PDFs still supported (asset://, uploaded Firebase URLs, local files), but users cannot manually paste a URL anymore.
//
// Required packages (pubspec.yaml):
// firebase_core, firebase_auth, cloud_firestore, firebase_storage,
// provider, shared_preferences, intl, fl_chart, image_picker,
// file_picker, pdfx, http, permission_handler
//
// Ensure assets/pdfs/book1.pdf, book2.pdf, book3.pdf are included if you rely on seeded assets.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'controllers/library_controller.dart';
import 'controllers/theme_controller.dart';
import 'views/screens/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => LibraryController()),
      ChangeNotifierProvider(create: (_) => ThemeController()),
    ],
    child: const MyLibraryApp(),
  ));
}

class MyLibraryApp extends StatelessWidget {
  const MyLibraryApp({super.key});
  @override
  Widget build(BuildContext context) {
    
    final theme = Provider.of<ThemeController>(context);
    return MaterialApp(
      title: 'Cloud Library',
      debugShowCheckedModeBanner: false,
      themeMode: theme.isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1), // Modern indigo
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).copyWith(
          headlineLarge: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 32),
          headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 28),
          titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 22),
          bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 16),
        ),
        cardTheme: const CardThemeData(
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 4,
            shadowColor: Colors.black.withOpacity(0.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.dark,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
          headlineLarge: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 32),
          headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 28),
          titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 22),
          bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 16),
        ),
        cardTheme: const CardThemeData(
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 4,
            shadowColor: Colors.black.withOpacity(0.4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade800,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade600),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}