import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/portal_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BegiNingApp());
}

class BegiNingApp extends StatefulWidget {
  const BegiNingApp({super.key, this.controller});

  final PortalController? controller;

  @override
  State<BegiNingApp> createState() => _BegiNingAppState();
}

class _BegiNingAppState extends State<BegiNingApp> {
  late final PortalController _ctrl = widget.controller ?? PortalController();
  late final bool _ownsController = widget.controller == null;

  @override
  void initState() {
    super.initState();
    unawaited(_ctrl.init());
  }

  @override
  void dispose() {
    if (_ownsController) {
      _ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        return MaterialApp(
          title: '欢迎宁来 · BegiNing',
          debugShowCheckedModeBanner: false,
          theme: BegiNingTheme.light(),
          darkTheme: BegiNingTheme.dark(),
          themeMode: _ctrl.themeMode,
          home: switch (_ctrl.bootState) {
            AuthBootState.loading => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/icon.png',
                        width: 64,
                        height: 64,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                  ],
                ),
              ),
            ),
            AuthBootState.loggedOut => LoginScreen(ctrl: _ctrl),
            AuthBootState.authenticated => HomeShell(ctrl: _ctrl),
          },
        );
      },
    );
  }
}
