/// Único lugar de la app que sabe de URLs y de HTTP. Las pantallas piden objetos.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'modelos.dart';

/// URL del backend. Se cambia sin tocar código:
///   flutter run --dart-define=API_URL=http://192.168.1.50:8000
/// En el emulador de Android, 127.0.0.1 es el propio emulador; la PC es 10.0.2.2.
String urlPorDefecto() {
  const definida = String.fromEnvironment('API_URL');
  if (definida.isNotEmpty) return definida;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000';
  return 'http://127.0.0.1:8000';
}

/// Error que la pantalla puede mostrar tal cual.
class ErrorApi implements Exception {
  final String mensaje;
  final int? status;
  const ErrorApi(this.mensaje, [this.status]);

  @override
  String toString() => mensaje;
}

class ApiTours {
  final String base;
  final http.Client _cliente;

  ApiTours({String? base, http.Client? cliente})
      : base = base ?? urlPorDefecto(),
        _cliente = cliente ?? http.Client();

  Future<List<Tour>> catalogo({String q = '', String? tipo}) async {
    final params = {if (q.trim().isNotEmpty) 'q': q.trim(), 'tipo': ?tipo};
    final datos = await _get('/tours/catalogo/', params);
    return [for (final t in datos['tours'] as List) Tour.desdeJson(t)];
  }

  Future<Tour> tour(int id) async => Tour.desdeJson(await _get('/tours/catalogo/$id/'));

  Future<OpcionesFormulario> opciones() async =>
      OpcionesFormulario.desdeJson(await _get('/tours/opciones/'));

  Future<Recomendacion> recomendar(Map<String, dynamic> solicitud) async =>
      Recomendacion.desdeJson(await _post('/tours/recomendar/', solicitud));

  Future<Reserva> reservar({
    required String cliente,
    required int tourId,
    required Map<String, dynamic> solicitud,
  }) async =>
      Reserva.desdeJson(await _post('/tours/reservas/',
          {'cliente': cliente, 'tour_id': tourId, 'solicitud': solicitud}));

  Future<Reserva> reserva(String folio) async =>
      Reserva.desdeJson(await _get('/tours/reservas/${Uri.encodeComponent(folio.trim())}/'));

  Future<RespuestaAsistente> asistente(String mensaje) async =>
      RespuestaAsistente.desdeJson(await _post('/tours/asistente/', {'mensaje': mensaje}));

  /// Libera las conexiones abiertas.
  void cerrar() => _cliente.close();

  // --- HTTP ---

  Future<Map<String, dynamic>> _get(String ruta, [Map<String, String>? params]) =>
      _enviar(() => _cliente.get(Uri.parse('$base$ruta')
          .replace(queryParameters: (params?.isEmpty ?? true) ? null : params)));

  Future<Map<String, dynamic>> _post(String ruta, Map<String, dynamic> cuerpo) =>
      _enviar(() => _cliente.post(Uri.parse('$base$ruta'),
          headers: {'Content-Type': 'application/json'}, body: jsonEncode(cuerpo)));

  Future<Map<String, dynamic>> _enviar(Future<http.Response> Function() peticion) async {
    final http.Response r;
    try {
      r = await peticion().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw ErrorApi('No hay conexión con el servidor ($base)');
    }
    final Object? datos;
    try {
      datos = jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      throw ErrorApi('Respuesta inesperada del servidor (${r.statusCode})', r.statusCode);
    }
    if (datos is! Map<String, dynamic>) {
      throw ErrorApi('Respuesta inesperada del servidor', r.statusCode);
    }
    if (r.statusCode >= 400) throw ErrorApi(_mensajeDeError(datos), r.statusCode);
    return datos;
  }

  /// El backend responde {"error": ..., "campos"|"opciones": [...]}.
  static String _mensajeDeError(Map<String, dynamic> datos) {
    final error = datos['error']?.toString() ?? 'Error del servidor';
    final extra = datos['campos'] ?? datos['opciones'];
    return extra is List ? '$error: ${extra.join(', ')}' : error;
  }
}
