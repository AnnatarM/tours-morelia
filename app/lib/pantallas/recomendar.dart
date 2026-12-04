import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';
import 'resultado.dart';

/// Ayudas bajo cada campo: qué escribir y en qué formato.
const _ayudas = {
  'num_personas': 'Cuántas personas van en total',
  'edad_minima': 'La de la persona más joven',
  'edad_maxima': 'La de la persona mayor',
  'presupuesto_mxn': 'Lo que puede gastar cada persona',
  'horas_disponibles': 'Se aceptan medias horas, p. ej. 2.5',
  'hora_inicio': 'Formato de 24 horas, p. ej. 16 = 4 p. m.',
};

/// Campos numéricos del formulario: etiqueta, valor inicial y si admite decimales.
const _numericos = {
  'num_personas': ('Personas', '4', false),
  'edad_minima': ('Edad mínima', '18', false),
  'edad_maxima': ('Edad máxima', '40', false),
  'presupuesto_mxn': ('Presupuesto por persona (MXN)', '800', false),
  'horas_disponibles': ('Horas disponibles', '5', true),
  'hora_inicio': ('Hora de inicio (0-23)', '9', false),
};

class PantallaRecomendar extends StatefulWidget {
  const PantallaRecomendar({super.key});

  @override
  State<PantallaRecomendar> createState() => _PantallaRecomendarState();
}

class _PantallaRecomendarState extends State<PantallaRecomendar> {
  final _form = GlobalKey<FormState>();
  final _controles = {
    for (final e in _numericos.entries) e.key: TextEditingController(text: e.value.$2)
  };
  final _elegidos = <String, String>{};
  bool _movilidadReducida = false;
  bool _enviando = false;
  Future<OpcionesFormulario>? _opciones;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _opciones ??= _cargarOpciones()..ignore();
  }

  Future<OpcionesFormulario> _cargarOpciones() async {
    final o = await ProveedorApi.de(context).opciones();
    for (final e in o.opciones.entries) {
      _elegidos.putIfAbsent(e.key, () => e.value.first);
    }
    return o;
  }

  @override
  void dispose() {
    for (final c in _controles.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _solicitud() => {
        for (final e in _controles.entries) e.key: num.parse(e.value.text.trim()),
        'movilidad_reducida': _movilidadReducida ? 1 : 0,
        ..._elegidos,
      };

  String? _validar(String campo, String? texto) {
    final v = num.tryParse(texto?.trim() ?? '');
    if (v == null) return 'Escribe un número';
    switch (campo) {
      case 'num_personas':
        if (v < 1) return 'Al menos 1 persona';
      case 'hora_inicio':
        if (v < 0 || v > 23) return 'Entre 0 y 23';
      case 'edad_maxima':
        final min = num.tryParse(_controles['edad_minima']!.text.trim());
        if (min != null && v < min) return 'Menor que la edad mínima';
      default:
        if (v < 0) return 'No puede ser negativo';
    }
    return null;
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    final api = ProveedorApi.de(context);
    final solicitud = _solicitud();
    setState(() => _enviando = true);
    try {
      final r = await api.recomendar(solicitud);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PantallaResultado(recomendacion: r, solicitud: solicitud)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: barraMarca(),
        body: FutureBuilder<OpcionesFormulario>(
          future: _opciones,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return VistaError(snap.error!,
                  reintentar: () => setState(() {
                    _opciones = _cargarOpciones()..ignore();
                  }));
            }
            return _formulario(snap.data!);
          },
        ),
      );

  /// Acomoda los campos en dos columnas cuando hay espacio.
  Widget _rejilla(List<Widget> campos) => LayoutBuilder(builder: (context, c) {
        final columnas = c.maxWidth > 520 ? 2 : 1;
        final ancho = (c.maxWidth - 14 * (columnas - 1)) / columnas;
        return Wrap(spacing: 14, runSpacing: 14, children: [
          for (final campo in campos) SizedBox(width: ancho, child: campo),
        ]);
      });

  Widget _formulario(OpcionesFormulario o) => Form(
        key: _form,
        child: ListView(
          children: [
            const BannerPortada(
              rotulo: 'Tours en Morelia',
              titulo: '¿Qué tour les conviene?',
              subtitulo: 'Cuéntanos cómo es su grupo y te decimos qué tipo de recorrido '
                  'disfrutarán más: cultural, gastronómico, naturaleza, aventura o nocturno.',
              icono: Icons.account_balance,
            ),
            Centrado(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const FilaVentajas([
                    Ventaja(Icons.auto_awesome_outlined, 'Recomendación a la medida',
                        'Un modelo entrenado con miles de solicitudes de grupos.'),
                    Ventaja(Icons.verified_user_outlined, 'Reglas de la agencia',
                        'Clima, horario y movilidad se revisan siempre.'),
                    Ventaja(Icons.confirmation_number_outlined, 'Reserva con folio',
                        'Consulta tu reserva cuando quieras.'),
                  ]),
                  const TituloSeccion('Cuéntanos sobre el grupo'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(espacioM + 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const _Paso(1, 'El grupo', 'Quiénes van y si alguien necesita apoyo.'),
                        _rejilla([
                          _numero('num_personas'),
                          _numero('edad_minima'),
                          _numero('edad_maxima'),
                        ]),
                        const SizedBox(height: espacioS),
                        SwitchListTile(
                          title: const Text('Alguien tiene movilidad reducida'),
                          subtitle: const Text('Solo se sugieren recorridos accesibles'),
                          value: _movilidadReducida,
                          onChanged: (v) => setState(() => _movilidadReducida = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        const _Separador(),
                        const _Paso(2, 'Presupuesto y horario', 'Cuánto gastar y cuándo pueden salir.'),
                        _rejilla([
                          _numero('presupuesto_mxn', prefijo: r'$ '),
                          _numero('horas_disponibles', sufijo: 'h'),
                          _numero('hora_inicio'),
                        ]),
                        const _Separador(),
                        const _Paso(3, 'Preferencias', 'Lo que más disfrutan y el clima esperado.'),
                        _rejilla([
                          for (final e in o.opciones.entries)
                            DropdownButtonFormField<String>(
                              key: ValueKey('opcion_${e.key}'),
                              initialValue: _elegidos[e.key],
                              decoration: InputDecoration(labelText: etiqueta(e.key)),
                              items: [
                                for (final v in e.value)
                                  DropdownMenuItem(value: v, child: Text(etiqueta(v)))
                              ],
                              onChanged: (v) => _elegidos[e.key] = v!,
                            ),
                        ]),
                        const SizedBox(height: espacioL),
                        LayoutBuilder(
                          builder: (context, c) => Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              // En teléfono el botón ocupa todo el ancho (más fácil de tocar).
                              width: c.maxWidth < 520 ? double.infinity : null,
                              child: FilledButton.icon(
                                key: const ValueKey('boton_recomendar'),
                                onPressed: _enviando ? null : _enviar,
                                iconAlignment: IconAlignment.end,
                                icon: _enviando
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: Colors.white))
                                    : const Icon(Icons.arrow_forward),
                                label: Text(_enviando ? 'Calculando…' : 'Recomendar'),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      );
}

extension on _PantallaRecomendarState {
  Widget _numero(String campo, {String? prefijo, String? sufijo}) {
    final datos = _numericos[campo]!;
    return TextFormField(
      key: ValueKey('campo_$campo'),
      controller: _controles[campo],
      decoration: InputDecoration(
        labelText: datos.$1,
        helperText: _ayudas[campo],
        helperMaxLines: 2,
        prefixText: prefijo,
        suffixText: sufijo,
      ),
      keyboardType: TextInputType.numberWithOptions(decimal: datos.$3),
      validator: (t) => _validar(campo, t),
    );
  }
}

/// Encabezado numerado de cada grupo del formulario.
class _Paso extends StatelessWidget {
  final int numero;
  final String titulo;
  final String descripcion;
  const _Paso(this.numero, this.titulo, this.descripcion);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: espacioM),
        child: Row(children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: marino, shape: BoxShape.circle),
            child: Text('$numero',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              Text(descripcion, style: const TextStyle(color: gris, fontSize: 13.5)),
            ]),
          ),
        ]),
      );
}

class _Separador extends StatelessWidget {
  const _Separador();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: espacioL),
        child: Divider(),
      );
}
