import 'package:flutter/widgets.dart';
import 'package:zita_conecta/app/app.dart';
import 'package:zita_conecta/home/home.dart';
import 'package:zita_conecta/login/login.dart';

List<Page<dynamic>> onGenerateAppViewPages(
  AppStatus state,
  List<Page<dynamic>> pages,
) {
  switch (state) {
    case AppStatus.authenticated:
      return [HomePage.page()];
    case AppStatus.unauthenticated:
      return [LoginPage.page()];
  }
}
