import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../features/auth/access.dart';
import '../shared/layout.dart';
import 'controller.dart';
import 'context.dart';
import 'navigation.dart';
import 'shell.dart';
import 'theme.dart';

class DaftarApp extends StatelessWidget {
  final DeskController controller;
  const DaftarApp(this.controller, {super.key});
  @override
  Widget build(BuildContext context) => DeskScope(
      desk: controller,
      child: ListenableBuilder(
          listenable: controller,
          builder: (c, _) => MaterialApp(
              key: ValueKey(!controller.ready || controller.active.isEmpty
                  ? 'entry'
                  : '${controller.active}/${controller.book.actor.id}/${controller.book.actor.role.name}'),
              debugShowCheckedModeBanner: false,
              title: 'Daftar',
              locale: Locale(controller.fa ? 'fa' : 'en'),
              supportedLocales: const [Locale('en'), Locale('fa')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: InkTokens.theme(false),
              darkTheme: InkTokens.theme(true),
              themeMode: switch (controller.theme) {
                'dark' => ThemeMode.dark,
                'system' => ThemeMode.system,
                _ => ThemeMode.light
              },
              onGenerateRoute: (s) => resolveRoute(s, controller),
              home: !controller.ready
                  ? Scaffold(
                      body: Center(
                          child: controller.loadError == null
                              ? const CircularProgressIndicator()
                              : Empty(
                                  controller.fa
                                      ? 'فضای کاری خوانده نشد'
                                      : 'Workspace could not be read',
                                  controller.fa
                                      ? 'داده‌های قبلی حفظ شده‌اند.'
                                      : 'Existing files have not been replaced.',
                                  action: TextButton(
                                      onPressed: controller.load,
                                      child: Text(controller.fa
                                          ? 'تلاش دوباره'
                                          : 'Retry')))))
                  : controller.active.isEmpty
                      ? const AccessPage()
                      : const WorkspaceShell())));
}
