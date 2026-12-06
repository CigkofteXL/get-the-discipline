import 'package:flutter/material.dart';

import 'core/state/gtd_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GtdApp());
}

class GtdApp extends StatefulWidget {
  const GtdApp({super.key, this.controller});

  final GtdController? controller;

  @override
  State<GtdApp> createState() => _GtdAppState();
}

class _GtdAppState extends State<GtdApp> {
  late final GtdController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? GtdController();
    _controller.init();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Get The Discipline',
      debugShowCheckedModeBanner: false,
      theme: buildGtdTheme(),
      home: MainShell(controller: _controller),
    );
  }
}
