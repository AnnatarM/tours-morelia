import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tours_morelia/main.dart';
import 'widget_test.dart' show apiFalsa, abrirSeccion;

void main() {
  for (final ancho in [375.0, 1280.0]) {
    // Accesibilidad: con letra al 160 % ninguna sección debe desbordarse.
    testWidgets('letra grande a $ancho', (tester) async {
      tester.view.physicalSize = Size(ancho, 812);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(AppTours(api: apiFalsa()));
      await tester.pumpAndSettle();
      await abrirSeccion(tester, 'Catálogo');
      expect(find.text('Leyendas de Morelia'), findsOneWidget);
      await abrirSeccion(tester, 'Asistente');
      await abrirSeccion(tester, 'Mi reserva');
    });
  }
}
