import 'dart:async';

import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';
import 'detalle_tour.dart';

class PantallaCatalogo extends StatefulWidget {
  const PantallaCatalogo({super.key});

  @override
  State<PantallaCatalogo> createState() => _PantallaCatalogoState();
}

class _PantallaCatalogoState extends State<PantallaCatalogo> {
  final _busqueda = TextEditingController();
  Timer? _espera;
  String? _tipo;
  Future<List<Tour>>? _tours;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tours ??= _cargar();
  }

  Future<List<Tour>> _cargar() =>
      ProveedorApi.de(context).catalogo(q: _busqueda.text, tipo: _tipo)..ignore();

  void _recargar() => setState(() {
        _tours = _cargar();
      });

  void _alEscribir(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 350), _recargar);
  }

  @override
  void dispose() {
    _espera?.cancel();
    _busqueda.dispose();
    super.dispose();
  }

  Widget _filtros() => SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [
            for (final e in estilosTipo.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  avatar: Icon(e.value.icono,
                      size: 18, color: _tipo == e.key ? Colors.white : e.value.color),
                  label: Text(e.value.nombre),
                  selected: _tipo == e.key,
                  showCheckmark: false,
                  onSelected: (s) {
                    _tipo = s ? e.key : null;
                    _recargar();
                  },
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: barraMarca(),
        body: FutureBuilder<List<Tour>>(
          future: _tours,
          builder: (context, snap) {
            final cargando = snap.connectionState != ConnectionState.done;
            final tours = cargando || snap.hasError ? null : snap.data!;
            return RefreshIndicator(
              onRefresh: () async {
                _recargar();
                await _tours;
              },
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: BannerPortada(
                    rotulo: 'Catálogo de tours',
                    titulo: 'Visitas guiadas y excursiones por Morelia',
                    icono: Icons.map,
                    ancho: anchoAmplio,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SearchBar(
                        controller: _busqueda,
                        hintText: 'Buscar por nombre o descripción',
                        onChanged: _alEscribir,
                        trailing: [
                          IconButton.filled(
                            tooltip: 'Buscar',
                            onPressed: _recargar,
                            icon: const Icon(Icons.search),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Centrado(
                    ancho: anchoAmplio,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 6),
                      _filtros(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TituloSeccion(
                          _tipo == null
                              ? 'Las actividades más destacadas'
                              : 'Tours de tipo ${estiloDe(_tipo!).nombre.toLowerCase()}',
                        ),
                      ),
                    ]),
                  ),
                ),
                if (cargando)
                  const SliverFillRemaining(
                      hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
                else if (snap.hasError)
                  SliverFillRemaining(
                      hasScrollBody: false,
                      child: VistaError(snap.error!, reintentar: _recargar))
                else if (tours!.isEmpty)
                  const SliverFillRemaining(
                      hasScrollBody: false, child: Center(child: Text('Sin resultados')))
                else
                  SliverPadding(
                    padding: margenCentrado(context, vertical: 0, ancho: anchoAmplio)
                        .copyWith(bottom: 28),
                    sliver: SliverGrid.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 290,
                        mainAxisExtent: 350,
                        crossAxisSpacing: 18,
                        mainAxisSpacing: 18,
                      ),
                      itemCount: tours.length,
                      itemBuilder: (context, i) => TarjetaTour(tours[i]),
                    ),
                  ),
              ]),
            );
          },
        ),
      );
}

void _abrirDetalle(BuildContext context, Tour tour) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => PantallaDetalleTour(tour.id)));

/// Tarjeta del catálogo: imagen arriba, nombre, datos y precio "Desde".
class TarjetaTour extends StatelessWidget {
  final Tour tour;
  const TarjetaTour(this.tour, {super.key});

  @override
  Widget build(BuildContext context) {
    final e = estiloDe(tour.tipo);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirDetalle(context, tour),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ImagenTipo(tour.tipo,
              alto: 150,
              icono: 46,
              encima: Positioned(left: 10, top: 10, child: ChipTipo(tour.tipo))),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Morelia · ${e.nombre}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: gris, fontSize: 12.5)),
                const SizedBox(height: 3),
                Text(tour.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15.5, height: 1.25)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.schedule, size: 15, color: magenta),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('${horas(tour.duracionHoras)} · sale ${hora(tour.horaSalida)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: tinta)),
                  ),
                ]),
                const Spacer(),
                const Text('Desde', style: TextStyle(color: gris, fontSize: 12.5)),
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: pesos(tour.precioMxn),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const TextSpan(
                      text: ' MXN', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                ])),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Renglón reutilizable: tours sugeridos y respuestas del asistente.
class FilaTour extends StatelessWidget {
  final Tour tour;
  final VoidCallback? alTocar;
  final Widget? accion;
  const FilaTour(this.tour, {super.key, this.alTocar, this.accion});

  @override
  Widget build(BuildContext context) {
    final e = estiloDe(tour.tipo);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: SizedBox.square(
          dimension: 52, child: ImagenTipo(tour.tipo, radio: 8, icono: 22)),
      title: Text(tour.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${e.nombre} · ${horas(tour.duracionHoras)} · sale ${hora(tour.horaSalida)}',
          style: const TextStyle(color: gris)),
      trailing: accion ??
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Desde', style: TextStyle(color: gris, fontSize: 11)),
              Text(pesos(tour.precioMxn),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ],
          ),
      onTap: alTocar ?? () => _abrirDetalle(context, tour),
    );
  }
}
