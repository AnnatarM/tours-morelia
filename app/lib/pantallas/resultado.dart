import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';
import 'catalogo.dart';
import 'detalle_tour.dart';
import 'reserva.dart';

class PantallaResultado extends StatelessWidget {
  final Recomendacion recomendacion;
  final Map<String, dynamic> solicitud;
  const PantallaResultado({super.key, required this.recomendacion, required this.solicitud});

  @override
  Widget build(BuildContext context) {
    final r = recomendacion;
    final e = estiloDe(r.tipo);
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Recomendación')),
      body: ListView(children: [
        Centrado(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: lavanda,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                SizedBox.square(
                    dimension: 84, child: ImagenTipo(r.tipo, radio: 12, icono: 38)),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Les recomendamos',
                        style: TextStyle(color: gris, fontSize: 13.5)),
                    const SizedBox(height: 2),
                    Text('Tour ${e.nombre.toLowerCase()}',
                        style: const TextStyle(
                            color: marino,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4)),
                    const SizedBox(height: 4),
                    Text(
                        r.respaldo
                            ? 'Recomendación de respaldo (sin modelo)'
                            : 'Confianza del modelo: ${porcentaje(r.confianza)}',
                        style: const TextStyle(color: marino, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        Centrado(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (r.respaldo)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.cloud_off_outlined),
                    title: Text('El modelo no está disponible',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('Te recomendamos con el interés del grupo y las reglas de la '
                        'agencia. Puedes reservar normalmente.'),
                  ),
                ),
              if (r.corregido)
                Card(
                  color: colores.tertiaryContainer,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: Icon(Icons.rule, color: colores.onTertiaryContainer),
                    title: Text('Ajustado por las reglas de la agencia',
                        style: TextStyle(
                            color: colores.onTertiaryContainer, fontWeight: FontWeight.w700)),
                    subtitle: Text(r.motivo, style: const TextStyle(color: marino)),
                  ),
                ),
              if (r.plan != null) ...[
                const TituloSeccion('Plan del recorrido'),
                Card(
                  child: Column(children: [
                    ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: Text('${r.plan!.guias} guía${r.plan!.guias == 1 ? '' : 's'}'),
                        subtitle: Text(r.plan!.indicacion)),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                        leading: const Icon(Icons.backpack_outlined),
                        title: const Text('Qué llevar'),
                        subtitle: Text(r.plan!.llevar.join(' · '))),
                  ]),
                ),
              ],
              const TituloSeccion('Cómo decidió el modelo'),
              Card(child: Column(children: [for (final f in r.ranking) _FilaRanking(f, r.tipo)])),
              const TituloSeccion('Tours sugeridos'),
              if (r.toursSugeridos.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No hay tours de este tipo en el catálogo')),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (final t in r.toursSugeridos)
                    FilaTour(t,
                        alTocar: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => PantallaDetalleTour(t.id,
                                alReservar: (tour) => reservar(context, tour, solicitud))))),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _FilaRanking extends StatelessWidget {
  final FilaRanking fila;
  final String elegido;
  const _FilaRanking(this.fila, this.elegido);

  @override
  Widget build(BuildContext context) {
    final e = estiloDe(fila.tipo);
    final apagado = Theme.of(context).disabledColor;
    return ListTile(
      leading: Icon(fila.posible ? e.icono : Icons.block, color: fila.posible ? e.color : apagado),
      title: Row(children: [
        Expanded(child: Text(e.nombre, style: const TextStyle(fontWeight: FontWeight.w600))),
        if (fila.tipo == elegido) const Icon(Icons.check_circle, size: 18, color: verde),
        const SizedBox(width: 8),
        Text(porcentaje(fila.probabilidad), style: const TextStyle(fontWeight: FontWeight.w700)),
      ]),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: fila.probabilidad,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
          color: fila.posible ? e.color : apagado,
          backgroundColor: e.color.withValues(alpha: 0.1),
        ),
        if (fila.rechazo != null)
          Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Descartado: ${fila.rechazo}')),
      ]),
    );
  }
}

/// Pide el nombre, registra la reserva y muestra el folio.
Future<void> reservar(BuildContext context, Tour tour, Map<String, dynamic> solicitud) async {
  final api = ProveedorApi.de(context);
  final cliente = await showDialog<String>(
    context: context,
    builder: (_) => _DialogoCliente(tour: tour, personas: solicitud['num_personas'] as num),
  );
  if (cliente == null || !context.mounted) return;
  try {
    final reserva = await api.reservar(cliente: cliente, tourId: tour.id, solicitud: solicitud);
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => PantallaReserva(reserva, recienCreada: true)),
      (ruta) => ruta.isFirst,
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}

class _DialogoCliente extends StatefulWidget {
  final Tour tour;
  final num personas;
  const _DialogoCliente({required this.tour, required this.personas});

  @override
  State<_DialogoCliente> createState() => _DialogoClienteState();
}

class _DialogoClienteState extends State<_DialogoCliente> {
  final _nombre = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _aceptar() {
    final n = _nombre.text.trim();
    if (n.isNotEmpty) Navigator.of(context).pop(n);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Confirmar reserva'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${widget.tour.nombre}\n${widget.personas} persona(s) · '
              'total ${pesos(widget.tour.precioMxn * widget.personas)}'),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('campo_cliente'),
            controller: _nombre,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nombre de quien reserva'),
            onSubmitted: (_) => _aceptar(),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          FilledButton(onPressed: _aceptar, child: const Text('Reservar')),
        ],
      );
}
