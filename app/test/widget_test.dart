import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tours_morelia/api.dart';
import 'package:tours_morelia/main.dart';
import 'package:tours_morelia/modelos.dart';
import 'package:tours_morelia/pantallas/resultado.dart';

const _tour = {
  'id': 7, 'nombre': 'Leyendas de Morelia', 'tipo': 'nocturno', 'precio_mxn': 220,
  'duracion_horas': 2.0, 'hora_salida': 20,
};

final _recomendacion = {
  'tipo': 'cultural', 'confianza': 0.41, 'corregido': true, 'preferido_modelo': 'aventura',
  'motivo': 'el modelo prefería aventura, pero las reglas lo descartaron: no se opera con lluvia',
  'ranking': [
    {'tipo': 'aventura', 'probabilidad': 0.52, 'posible': false, 'rechazo': 'no se opera con lluvia'},
    {'tipo': 'cultural', 'probabilidad': 0.41, 'posible': true, 'rechazo': null},
  ],
  'plan': {'guias': 1, 'llevar': ['calzado cómodo'], 'indicacion': 'recorrido a pie'},
  'tours_sugeridos': [_tour],
};

/// Simula el backend; guarda la última solicitud POST recibida.
Map<String, dynamic>? ultimoPost;

ApiTours apiFalsa() => ApiTours(
      base: 'http://api',
      cliente: MockClient((req) async {
        http.Response json(Object datos, [int status = 200]) => http.Response.bytes(
            utf8.encode(jsonEncode(datos)), status,
            headers: {'content-type': 'application/json'});
        final ruta = req.url.path;
        if (req.method == 'POST') ultimoPost = jsonDecode(req.body);
        if (ruta == '/tours/opciones/') {
          return json({
            'campos_numericos': ['num_personas'],
            'opciones': {
              'nivel_actividad': ['bajo', 'medio', 'alto'],
              'interes': ['historia', 'adrenalina'],
              'clima': ['despejado', 'lluvia'],
              'tipo_grupo': ['amigos'],
            },
          });
        }
        if (ruta == '/tours/catalogo/') {
          final tipo = req.url.queryParameters['tipo'];
          final tours = tipo == null || tipo == 'nocturno' ? [_tour] : [];
          return json({'total': tours.length, 'tours': tours});
        }
        if (ruta == '/tours/recomendar/') return json(_recomendacion);
        if (ruta == '/tours/asistente/') {
          final mensaje = (ultimoPost!['mensaje'] as String).toLowerCase();
          if (mensaje.contains('caido')) throw http.ClientException('sin red');
          if (mensaje.contains('conviene')) {
            return json({
              'intencion': 'pedir_recomendacion', 'confianza': 0.97,
              'respuesta': 'Esa decisión la toma el recomendador.', 'folio': null, 'reserva': null,
              'tours': [], 'fuente': null, 'accion': 'abrir_recomendar',
            });
          }
          if (mensaje.contains('noche')) {
            return json({
              'intencion': 'buscar_tour', 'confianza': 0.93, 'respuesta': 'Estas son algunas opciones.',
              'folio': null, 'reserva': null, 'tours': [_tour], 'fuente': null, 'accion': null,
            });
          }
          return json({
            'intencion': 'saludo', 'confianza': 0.99, 'respuesta': '¡Hola! Soy el asistente.',
            'folio': null, 'reserva': null, 'tours': [], 'fuente': null, 'accion': null,
          });
        }
        if (ruta.toUpperCase() == '/TOURS/RESERVAS/NOEXISTE/') {
          return json({'error': 'no existe el folio NOEXISTE'}, 404);
        }
        return json({'error': 'ruta no simulada $ruta'}, 500);
      }),
    );

/// El botón queda abajo del formulario: hay que desplazarse antes de tocarlo.
Future<void> tocarRecomendar(WidgetTester tester) async {
  // Como el usuario al cerrar el teclado: el campo enfocado ya no regresa el scroll hacia él.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  final boton = find.byKey(const ValueKey('boton_recomendar'));
  await tester.scrollUntilVisible(boton, 200,
      scrollable: find.descendant(of: find.byType(Form), matching: find.byType(Scrollable)).first);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el formulario envía la solicitud y muestra la corrección', (tester) async {
    await tester.pumpWidget(AppTours(api: apiFalsa()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('campo_num_personas')), '3');
    await tocarRecomendar(tester);

    expect(ultimoPost!['num_personas'], 3);
    expect(ultimoPost!['clima'], 'despejado');
    expect(ultimoPost!['movilidad_reducida'], 0);
    expect(find.text('Tour cultural'), findsOneWidget);
    expect(find.text('Ajustado por las reglas de la agencia'), findsOneWidget);
    expect(find.text('Descartado: no se opera con lluvia'), findsOneWidget);
  });

  testWidgets('el formulario no se envía con datos inválidos', (tester) async {
    ultimoPost = null;
    await tester.pumpWidget(AppTours(api: apiFalsa()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('campo_hora_inicio')), '30');
    await tocarRecomendar(tester);

    expect(find.text('Entre 0 y 23'), findsOneWidget);
    expect(ultimoPost, isNull);
  });

  testWidgets('si el modelo no respondió, el resultado lo avisa', (tester) async {
    final r = Recomendacion.desdeJson({..._recomendacion, 'confianza': 0.0, 'respaldo': true});
    await tester.pumpWidget(ProveedorApi(
      api: apiFalsa(),
      child: MaterialApp(home: PantallaResultado(recomendacion: r, solicitud: const {})),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Recomendación de respaldo (sin modelo)'), findsOneWidget);
    expect(find.text('El modelo no está disponible'), findsOneWidget);
    expect(find.textContaining('Confianza del modelo'), findsNothing);
  });

  testWidgets('el catálogo lista y filtra por tipo', (tester) async {
    await tester.pumpWidget(AppTours(api: apiFalsa()));
    await tester.pumpAndSettle();
    await abrirSeccion(tester, 'Catálogo');
    expect(find.text('Leyendas de Morelia'), findsOneWidget);

    final aventura = find.widgetWithText(FilterChip, 'Aventura');
    await tester.ensureVisible(aventura); // la fila de filtros se desplaza a los lados
    await tester.pumpAndSettle();
    await tester.tap(aventura);
    await tester.pumpAndSettle();
    expect(find.text('Sin resultados'), findsOneWidget);
  });

  testWidgets('un folio inexistente muestra el error del servidor', (tester) async {
    await tester.pumpWidget(AppTours(api: apiFalsa()));
    await tester.pumpAndSettle();
    await abrirSeccion(tester, 'Mi reserva');

    await tester.enterText(find.byKey(const ValueKey('campo_folio')), 'noexiste');
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.text('no existe el folio NOEXISTE'), findsOneWidget);
  });

  testWidgets('el chat envía el mensaje y muestra la intención', (tester) async {
    await abrirChat(tester);
    await tester.tap(find.widgetWithText(ActionChip, 'Hola'));
    await tester.pumpAndSettle();
    expect(ultimoPost!['mensaje'], 'Hola');
    expect(find.text('¡Hola! Soy el asistente.'), findsOneWidget);
    expect(find.text('Intención: saludo · 99%'), findsOneWidget);

    await escribir(tester, '¿Hay tours en la noche?');
    expect(find.text('Leyendas de Morelia'), findsWidgets);
  });

  testWidgets('pedir recomendación lleva a la pantalla del recomendador', (tester) async {
    await abrirChat(tester);
    await escribir(tester, '¿Qué tour nos conviene?');
    await tester.tap(find.text('Ir a Recomendar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué tour les conviene?'), findsOneWidget);
  });

  testWidgets('sin red el chat avisa y permite reintentar', (tester) async {
    await abrirChat(tester);
    await escribir(tester, 'servidor caido');
    expect(find.textContaining('No hay conexión con el servidor'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}

Future<void> abrirChat(WidgetTester tester) async {
  await tester.pumpWidget(AppTours(api: apiFalsa()));
  await tester.pumpAndSettle();
  await abrirSeccion(tester, 'Asistente');
}

Future<void> escribir(WidgetTester tester, String texto) async {
  await tester.enterText(find.byKey(const ValueKey('campo_chat')), texto);
  await tester.tap(find.byKey(const ValueKey('boton_enviar')));
  await tester.pumpAndSettle();
}

/// Abre el menú lateral y elige una sección.
Future<void> abrirSeccion(WidgetTester tester, String nombre) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre).last);
  await tester.pumpAndSettle();
}
