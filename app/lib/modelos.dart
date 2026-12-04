/// Objetos que la app recibe de la API. Cada uno sabe leerse de JSON y nada más.
library;

double _num(Object? v) => (v as num).toDouble();

class Tour {
  final int id;
  final String nombre;
  final String tipo;
  final int precioMxn;
  final double duracionHoras;
  final int horaSalida;
  // Solo vienen en el detalle.
  final String? descripcion;
  final String? puntoEncuentro;
  final int? cupo;

  const Tour({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.precioMxn,
    required this.duracionHoras,
    required this.horaSalida,
    this.descripcion,
    this.puntoEncuentro,
    this.cupo,
  });

  factory Tour.desdeJson(Map<String, dynamic> j) => Tour(
        id: j['id'] as int,
        nombre: j['nombre'] as String,
        tipo: j['tipo'] as String,
        precioMxn: j['precio_mxn'] as int,
        duracionHoras: _num(j['duracion_horas']),
        horaSalida: j['hora_salida'] as int,
        descripcion: j['descripcion'] as String?,
        puntoEncuentro: j['punto_encuentro'] as String?,
        cupo: j['cupo'] as int?,
      );
}

class FilaRanking {
  final String tipo;
  final double probabilidad;
  final bool posible;
  final String? rechazo;

  const FilaRanking(this.tipo, this.probabilidad, this.posible, this.rechazo);

  factory FilaRanking.desdeJson(Map<String, dynamic> j) => FilaRanking(
      j['tipo'] as String, _num(j['probabilidad']), j['posible'] as bool, j['rechazo'] as String?);
}

class Plan {
  final int guias;
  final List<String> llevar;
  final String indicacion;

  const Plan(this.guias, this.llevar, this.indicacion);

  factory Plan.desdeJson(Map<String, dynamic> j) => Plan(
      j['guias'] as int, List<String>.from(j['llevar'] as List), j['indicacion'] as String);
}

/// Respuesta de POST /tours/recomendar/
class Recomendacion {
  final String tipo;
  final double confianza;
  final bool corregido;
  final String preferidoModelo;
  final String motivo;
  final List<FilaRanking> ranking;
  final Plan? plan;
  final List<Tour> toursSugeridos;
  /// true si el modelo no respondió y el servidor usó el respaldo por interés y reglas.
  final bool respaldo;

  const Recomendacion({
    required this.tipo,
    required this.confianza,
    required this.corregido,
    required this.preferidoModelo,
    required this.motivo,
    required this.ranking,
    this.plan,
    this.toursSugeridos = const [],
    this.respaldo = false,
  });

  factory Recomendacion.desdeJson(Map<String, dynamic> j) => Recomendacion(
        tipo: j['tipo'] as String,
        confianza: _num(j['confianza']),
        corregido: j['corregido'] as bool,
        preferidoModelo: (j['preferido_modelo'] ?? j['tipo']) as String,
        motivo: j['motivo'] as String,
        ranking: [for (final f in j['ranking'] as List) FilaRanking.desdeJson(f)],
        plan: j['plan'] == null ? null : Plan.desdeJson(j['plan']),
        toursSugeridos: [for (final t in (j['tours_sugeridos'] ?? []) as List) Tour.desdeJson(t)],
        respaldo: (j['respaldo'] ?? false) as bool,
      );
}

class Reserva {
  final String folio;
  final String cliente;
  final String estado;
  final DateTime creada;
  final Tour tour;
  final int totalMxn;
  final Map<String, dynamic> solicitud;
  final Recomendacion recomendacion;

  const Reserva({
    required this.folio,
    required this.cliente,
    required this.estado,
    required this.creada,
    required this.tour,
    required this.totalMxn,
    required this.solicitud,
    required this.recomendacion,
  });

  factory Reserva.desdeJson(Map<String, dynamic> j) => Reserva(
        folio: j['folio'] as String,
        cliente: j['cliente'] as String,
        estado: j['estado'] as String,
        creada: DateTime.parse(j['creada'] as String),
        tour: Tour.desdeJson(j['tour']),
        totalMxn: j['total_mxn'] as int,
        solicitud: Map<String, dynamic>.from(j['solicitud'] as Map),
        recomendacion: Recomendacion.desdeJson(j['recomendacion']),
      );
}

/// Respuesta de GET /tours/opciones/: con esto se arma el formulario.
class OpcionesFormulario {
  final List<String> camposNumericos;
  final Map<String, List<String>> opciones;

  const OpcionesFormulario(this.camposNumericos, this.opciones);

  factory OpcionesFormulario.desdeJson(Map<String, dynamic> j) => OpcionesFormulario(
        List<String>.from(j['campos_numericos'] as List),
        {
          for (final e in (j['opciones'] as Map<String, dynamic>).entries)
            e.key: List<String>.from(e.value as List)
        },
      );
}

/// Respuesta de POST /tours/asistente/
class RespuestaAsistente {
  final String intencion;
  final double confianza;
  final String respuesta;
  final String? folio;
  final Reserva? reserva;
  final List<Tour> tours;
  final String? fuente;
  /// "abrir_recomendar": el asistente no decide el tour; ofrece ir a la pantalla del recomendador.
  final String? accion;

  const RespuestaAsistente({
    required this.intencion,
    required this.confianza,
    required this.respuesta,
    this.folio,
    this.reserva,
    this.tours = const [],
    this.fuente,
    this.accion,
  });

  factory RespuestaAsistente.desdeJson(Map<String, dynamic> j) => RespuestaAsistente(
        intencion: j['intencion'] as String,
        confianza: _num(j['confianza']),
        respuesta: j['respuesta'] as String,
        folio: j['folio'] as String?,
        reserva: j['reserva'] == null ? null : Reserva.desdeJson(j['reserva']),
        tours: [for (final t in (j['tours'] ?? []) as List) Tour.desdeJson(t)],
        fuente: j['fuente'] as String?,
        accion: j['accion'] as String?,
      );
}
