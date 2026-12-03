import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';
import 'resultado.dart';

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
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        _rejilla([
                          for (final e in _numericos.entries)
                            TextFormField(
                              key: ValueKey('campo_${e.key}'),
                              controller: _controles[e.key],
                              decoration: InputDecoration(labelText: e.value.$1),
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: e.value.$3),
                              validator: (t) => _validar(e.key, t),
                            ),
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
                        const SizedBox(height: 6),
                        SwitchListTile(
                          title: const Text('Alguien tiene movilidad reducida'),
                          value: _movilidadReducida,
                          onChanged: (v) => setState(() => _movilidadReducida = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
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
                            label: const Text('Recomendar'),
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
