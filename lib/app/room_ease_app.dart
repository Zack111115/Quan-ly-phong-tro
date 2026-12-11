import 'package:material_ui/material_ui.dart';

import 'package:roomease/core/theme/app_theme.dart';
import 'package:roomease/core/localization/generated/app_localizations.dart';
import 'package:roomease/features/auth/views/auth_gate.dart';

class RoomEaseApp extends StatefulWidget {
  final Widget Function(
    String currentLanguage,
    ValueChanged<String> onChangeLanguage,
  )?
  homeBuilder;

  const RoomEaseApp({super.key, this.homeBuilder});

  @override
  State<RoomEaseApp> createState() => _RoomEaseAppState();
}

class _RoomEaseAppState extends State<RoomEaseApp> {
  Locale _locale = const Locale('vi');

  void _changeLanguage(String languageCode) {
    setState(() {
      _locale = Locale(languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RoomEase',
      theme: AppTheme.lightTheme,
      locale: _locale,

      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],

      supportedLocales: AppLocalizations.supportedLocales,

      home:
          widget.homeBuilder?.call(_locale.languageCode, _changeLanguage) ??
          AuthGate(
            currentLanguage: _locale.languageCode,
            onChangeLanguage: _changeLanguage,
          ),
    );
  }
}
