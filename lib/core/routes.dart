import 'package:flutter/material.dart';

import '../screens/analysis_history_screen.dart';
import '../screens/analysis_selection_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/example_library_screen.dart';
import '../screens/home_screen.dart';
import '../screens/how_it_works_screen.dart';
import '../screens/login_screen.dart';
import '../screens/new_analysis_screen.dart';
import '../screens/processing_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/results_screen.dart';
import '../screens/saved_proteins_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/signup_screen.dart';

/// Route names mirror the app map exactly.
class Routes {
  static const home = '/';
  static const howItWorks = '/how-it-works';
  static const login = '/login';
  static const signUp = '/sign-up';
  static const dashboard = '/dashboard';
  static const newAnalysis = '/new-analysis';
  static const exampleLibrary = '/example-library';
  static const analysisSelection = '/analysis-selection';
  static const processing = '/processing';
  static const results = '/results';
  static const reports = '/reports';
  static const analysisHistory = '/analysis-history';
  static const savedProteins = '/saved-proteins';
  static const profile = '/profile';
  static const settings = '/settings';
}

/// Routes reachable without an account. Everything else — the whole
/// User Dashboard subtree — requires login; see main.dart's onGenerateRoute.
const publicRoutes = <String>{
  Routes.home,
  Routes.howItWorks,
  Routes.login,
  Routes.signUp,
};

final appRoutes = <String, WidgetBuilder>{
  Routes.home: (_) => const HomeScreen(),
  Routes.howItWorks: (_) => const HowItWorksScreen(),
  Routes.login: (_) => const LoginScreen(),
  Routes.signUp: (_) => const SignUpScreen(),
  Routes.dashboard: (_) => const DashboardScreen(),
  Routes.newAnalysis: (_) => const NewAnalysisScreen(),
  Routes.exampleLibrary: (_) => const ExampleLibraryScreen(),
  Routes.analysisSelection: (_) => const AnalysisSelectionScreen(),
  Routes.processing: (_) => const ProcessingScreen(),
  Routes.results: (_) => const ResultsScreen(),
  Routes.reports: (_) => const ReportsScreen(),
  Routes.analysisHistory: (_) => const AnalysisHistoryScreen(),
  Routes.savedProteins: (_) => const SavedProteinsScreen(),
  Routes.profile: (_) => const ProfileScreen(),
  Routes.settings: (_) => const SettingsScreen(),
};
