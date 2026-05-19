import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'app/theme.dart';
import 'presentation/bloc/plagiarism_bloc.dart';
import 'presentation/bloc/rewrite_bloc.dart';
import 'presentation/pages/dashboard_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PlagiarismBloc>(
          create: (context) => PlagiarismBloc(),
        ),
        BlocProvider<RewriteBloc>(
          create: (context) => RewriteBloc(),
        ),
      ],
      child: MaterialApp(
        title: 'Aetheria Plagiarism Workspace',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeData,
        home: const DashboardPage(),
      ),
    );
  }
}
