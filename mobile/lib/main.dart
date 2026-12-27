import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app/app.dart';
import 'app/controller.dart';
import 'data/repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Vazirmatn'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final controller = DeskController(DeviceRepository(),
      initiallyPersian:
          WidgetsBinding.instance.platformDispatcher.locale.languageCode ==
              'fa');
  runApp(DaftarApp(controller));
  controller.load();
}
