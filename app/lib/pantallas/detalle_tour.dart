import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';

class PantallaDetalleTour extends StatefulWidget {
  final int tourId;
  /// Si viene de una recomendación, permite reservar con esa solicitud.
  final Future<void> Function(Tour tour)? alReservar;
  const PantallaDetalleTour(this.tourId, {super.key, this.alReservar});

  @override
  State<PantallaDetalleTour> createState() => _PantallaDetalleTourState();
}

class _PantallaDetalleTourState extends State<PantallaDetalleTour> {
  Future<Tour>? _tour;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tour ??= ProveedorApi.de(context).tour(widget.tourId)..ignore();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detalle del tour')),
        body: FutureBuilder<Tour>(
          future: _tour,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return VistaError(snap.error!,
                  reintentar: () => setState(() {
                        _tour = ProveedorApi.de(context).tour(widget.tourId)..ignore();
                      }));
            }
            final t = snap.data!;
            final texto = Theme.of(context).textTheme;
            return ListView(padding: margenCentrado(context), children: [
              Text(t.nombre, style: texto.headlineSmall),
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: ChipTipo(t.tipo)),
              const SizedBox(height: 12),
              Text(t.descripcion ?? '', style: texto.bodyLarge),
              const SizedBox(height: 16),
              Card(
                child: Column(children: [
                  _dato(Icons.payments_outlined, 'Precio', '${pesos(t.precioMxn)} por persona'),
                  _dato(Icons.schedule, 'Duración', horas(t.duracionHoras)),
                  _dato(Icons.departure_board, 'Salida', hora(t.horaSalida)),
                  _dato(Icons.place_outlined, 'Punto de encuentro', t.puntoEncuentro ?? '—'),
                  _dato(Icons.groups_outlined, 'Cupo', '${t.cupo ?? '—'} personas'),
                ]),
              ),
              if (widget.alReservar != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => widget.alReservar!(t),
                  icon: const Icon(Icons.event_available),
                  label: const Text('Reservar este tour'),
                ),
              ],
            ]);
          },
        ),
      );

  Widget _dato(IconData icono, String titulo, String valor) => ListTile(
        leading: Icon(icono),
        title: Text(titulo),
        trailing: Text(valor),
        dense: true,
      );
}
