/// Recorrido completo contra el backend real. Solo corre si se indica la URL:
///   flutter test test/integracion_test.dart --dart-define=API_URL=http://127.0.0.1:8000
/// (con el servidor de Django encendido y el catálogo sembrado).
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tours_morelia/api.dart';
import 'package:tours_morelia/main.dart';

const _url = String.fromEnvironment('API_URL');

/// Las peticiones reales tardan: se deja correr el reloj real y luego se redibuja.
Future<void> esperar(WidgetTester tester, Finder hasta) async {
  for (var i = 0; i < 50 && hasta.evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(hasta, findsWidgets);
}

void main() {
  // flutter_test bloquea la red por defecto; aquí se quiere la red de verdad.
  setUpAll(() => HttpOverrides.global = null);

  testWidgets('recomendar con lluvia, reservar y consultar el folio', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final api = ApiTours(base: _url);
    await tester.pumpWidget(AppTours(api: api));
    await esperar(tester, find.byKey(const ValueKey('opcion_clima')));

    // Grupo de amigos con ganas de aventura... pero va a llover.
    await tester.enterText(find.byKey(const ValueKey('campo_edad_minima')), '22');
    await tester.enterText(find.byKey(const ValueKey('campo_edad_maxima')), '30');
    await tester.enterText(find.byKey(const ValueKey('campo_presupuesto_mxn')), '900');
    await tester.tap(find.byKey(const ValueKey('opcion_nivel_actividad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alto').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('opcion_interes')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adrenalina').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('opcion_clima')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lluvia').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('opcion_tipo_grupo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amigos').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('boton_recomendar')));
    await esperar(tester, find.text('Recomendación'));
    expect(find.text('Ajustado por las reglas de la agencia'), findsOneWidget);
    expect(find.textContaining('Descartado: no se opera con lluvia'), findsWidgets);

    // Abrir el primer tour sugerido y reservarlo.
    final primero = find.descendant(of: find.byType(Card).last, matching: find.byType(ListTile)).first;
    await tester.scrollUntilVisible(primero, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(primero);
    await esperar(tester, find.text('Reservar este tour'));
    await tester.tap(find.text('Reservar este tour'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('campo_cliente')), 'Prueba integración');
    await tester.tap(find.widgetWithText(FilledButton, 'Reservar'));
    await esperar(tester, find.text('Reserva registrada'));

    final folio = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(folio, matches(RegExp(r'^[0-9A-F]{8}$')));

    // Volver al inicio y consultar el folio en minúsculas.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await abrirSeccion(tester, 'Mi reserva');
    await tester.enterText(find.byKey(const ValueKey('campo_folio')), folio.toLowerCase());
    await tester.tap(find.text('Buscar'));
    await esperar(tester, find.text('Prueba integración'));
    expect(find.text(folio), findsOneWidget);

    // El asistente consulta la misma reserva y explica la recomendación guardada en el servidor.
    await abrirSeccion(tester, 'Asistente');
    await tester.enterText(find.byKey(const ValueKey('campo_chat')), '¿dónde está mi reserva $folio?');
    await tester.tap(find.byKey(const ValueKey('boton_enviar')));
    await esperar(tester, find.textContaining('a nombre de Prueba integración'));
    expect(find.textContaining('Intención: consultar_folio'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('campo_chat')), '¿por qué me salió ese tour? folio $folio');
    await tester.tap(find.byKey(const ValueKey('boton_enviar')));
    await esperar(tester, find.textContaining('no se opera con lluvia'));
    expect(find.textContaining('Intención: por_que_tipo'), findsOneWidget);

    api.cerrar(); // si no, quedan temporizadores de conexiones keep-alive
    await tester.pumpWidget(const SizedBox());
  }, skip: _url.isEmpty);
}

/// Abre el menú lateral y elige una sección.
Future<void> abrirSeccion(WidgetTester tester, String nombre) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre).last);
  await tester.pumpAndSettle();
}
