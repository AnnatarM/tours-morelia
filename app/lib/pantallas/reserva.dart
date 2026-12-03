import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../formato.dart';
import '../modelos.dart';
import '../tema.dart';

class PantallaReserva extends StatelessWidget {
  final Reserva reserva;
  final bool recienCreada;
  const PantallaReserva(this.reserva, {super.key, this.recienCreada = false});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(recienCreada ? 'Reserva registrada' : 'Reserva')),
        body: ListView(padding: margenCentrado(context), children: [VistaReserva(reserva)]),
      );
}

/// Ficha de la reserva; la usan la confirmación y la consulta por folio.
class VistaReserva extends StatelessWidget {
  final Reserva reserva;
  const VistaReserva(this.reserva, {super.key});

  @override
  Widget build(BuildContext context) {
    final r = reserva;
    final texto = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;
    final rec = r.recomendacion;
    final f = r.creada.toLocal();
    final fecha = '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/'
        '${f.year} ${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        color: colores.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(children: [
            const Icon(Icons.check_circle, color: verde, size: 34),
            const SizedBox(height: 6),
            Text('FOLIO',
                style: texto.labelLarge?.copyWith(
                    color: colores.onPrimaryContainer,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700)),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SelectableText(r.folio,
                  style: texto.displaySmall?.copyWith(
                      color: magenta, letterSpacing: 4, fontWeight: FontWeight.w800)),
              IconButton(
                tooltip: 'Copiar folio',
                icon: const Icon(Icons.copy, color: magenta),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: r.folio));
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Folio copiado')));
                },
              ),
            ]),
            const Text('Guárdalo para consultar tu reserva', style: TextStyle(color: tinta)),
          ]),
        ),
      ),
      const TituloSeccion('Detalle de la reserva'),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          ListTile(leading: const Icon(Icons.person_outline), title: Text(r.cliente),
              subtitle: Text('Registrada el $fecha · ${r.estado}')),
          const Divider(indent: 16, endIndent: 16),
          ListTile(
              leading: SizedBox.square(
                  dimension: 40, child: ImagenTipo(r.tour.tipo, radio: 8, icono: 20)),
              title: Text(r.tour.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Sale ${hora(r.tour.horaSalida)} · ${horas(r.tour.duracionHoras)}')),
          const Divider(indent: 16, endIndent: 16),
          ListTile(leading: const Icon(Icons.payments_outlined),
              title: Text('Total ${pesos(r.totalMxn)}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${r.solicitud['num_personas']} persona(s) × '
                  '${pesos(r.tour.precioMxn)}')),
        ]),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.auto_awesome),
          title: Text('Recomendación del servidor: ${estiloDe(rec.tipo).nombre}'
              ' (${porcentaje(rec.confianza)})'),
          subtitle: Text(rec.motivo),
        ),
      ),
    ]);
  }
}
