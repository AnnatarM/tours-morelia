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
            final e = estiloDe(t.tipo);
            final texto = Theme.of(context).textTheme;
            return ListView(children: [
              Centrado(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Morelia, Michoacán · ${e.nombre}', style: const TextStyle(color: gris)),
                    const SizedBox(height: 4),
                    Text(t.nombre, style: texto.headlineMedium?.copyWith(letterSpacing: -0.5)),
                    const SizedBox(height: 16),
                    ImagenTipo(t.tipo,
                        alto: 280,
                        radio: 12,
                        icono: 84,
                        encima: Positioned(left: 14, top: 14, child: ChipTipo(t.tipo))),
                    const SizedBox(height: 16),
                    Wrap(spacing: 20, runSpacing: 6, children: [
                      _resumen(Icons.schedule, horas(t.duracionHoras)),
                      _resumen(Icons.departure_board, 'Sale ${hora(t.horaSalida)}'),
                      if (t.cupo != null) _resumen(Icons.groups_outlined, 'Hasta ${t.cupo}'),
                    ]),
                    const SizedBox(height: 16),
                    Text(t.descripcion ?? '', style: texto.bodyLarge?.copyWith(height: 1.5)),
                    const SizedBox(height: 20),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: borde),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runSpacing: 12,
                          children: [
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('Desde', style: TextStyle(color: gris)),
                              Text.rich(TextSpan(children: [
                                TextSpan(
                                    text: pesos(t.precioMxn),
                                    style: const TextStyle(
                                        fontSize: 24, fontWeight: FontWeight.w800)),
                                const TextSpan(
                                    text: ' MXN por persona',
                                    style: TextStyle(fontWeight: FontWeight.w600)),
                              ])),
                            ]),
                            if (widget.alReservar != null)
                              FilledButton.icon(
                                onPressed: () => widget.alReservar!(t),
                                icon: const Icon(Icons.event_available),
                                label: const Text('Reservar este tour'),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const TituloSeccion('Información práctica'),
                    Card(
                      child: Column(children: [
                        _dato(Icons.payments_outlined, 'Precio', '${pesos(t.precioMxn)} por persona'),
                        _dato(Icons.schedule, 'Duración', horas(t.duracionHoras)),
                        _dato(Icons.departure_board, 'Salida', hora(t.horaSalida)),
                        _dato(Icons.place_outlined, 'Punto de encuentro', t.puntoEncuentro ?? '—'),
                        _dato(Icons.groups_outlined, 'Cupo', '${t.cupo ?? '—'} personas'),
                      ]),
                    ),
                  ]),
                ),
              ),
            ]);
          },
        ),
      );

  Widget _resumen(IconData icono, String texto) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 18, color: marino),
        const SizedBox(width: 4),
        Text(texto, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]);

  Widget _dato(IconData icono, String titulo, String valor) => ListTile(
        leading: Icon(icono),
        title: Text(titulo),
        trailing: Text(valor),
        dense: true,
      );
}
