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
                  // El color va en el propio texto: el tema no siempre lo cambia al seleccionar.
                  label: Text(e.value.nombre,
                      style: TextStyle(
                        color: _tipo == e.key ? Colors.white : marino,
                        fontWeight: _tipo == e.key ? FontWeight.w700 : FontWeight.w600,
                      )),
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
                    rotulo: 'Catálogo de tours · Morelia, Michoacán',
                    titulo: 'Tours y actividades en Morelia',
                    icono: Icons.map,
                    ancho: anchoAmplio,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SearchBar(
                        controller: _busqueda,
                        hintText: 'Buscar por nombre o descripción',
                        onChanged: _alEscribir,
                        leading: const Icon(Icons.search, color: marino),
                        trailing: [
                          FilledButton(
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                            onPressed: _recargar,
                            child: const Text('Buscar'),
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
                      if (tours != null && tours.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                          child: Text.rich(TextSpan(
                            style: const TextStyle(color: gris, fontSize: 13.5),
                            children: [
                              TextSpan(text: '${tours.length} resultados: '),
                              TextSpan(
                                  text: _tipo == null
                                      ? 'Morelia, Michoacán'
                                      : 'Morelia · ${estiloDe(_tipo!).nombre}',
                                  style: const TextStyle(
                                      color: marino, fontWeight: FontWeight.w700)),
                            ],
                          )),
                        ),
                    ]),
                  ),
                ),
                if (cargando)
                  SliverPadding(
                    padding: margenCentrado(context, vertical: 0, ancho: anchoAmplio)
                        .copyWith(bottom: 28),
                    sliver: SliverGrid.builder(
                      gridDelegate: _rejilla(context),
                      itemCount: 8,
                      itemBuilder: (_, _) => const TarjetaCargando(),
                    ),
                  )
                else if (snap.hasError)
                  SliverFillRemaining(
                      hasScrollBody: false,
                      child: VistaError(snap.error!, reintentar: _recargar))
                else if (tours!.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(espacioL),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.travel_explore, size: 48, color: gris),
                          const SizedBox(height: espacioS),
                          const Text('Sin resultados',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          const Text('Prueba con otra palabra o quita el filtro de tipo.',
                              textAlign: TextAlign.center, style: TextStyle(color: gris)),
                          const SizedBox(height: espacioM),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.filter_alt_off_outlined),
                            label: const Text('Ver todos los tours'),
                            onPressed: () {
                              _busqueda.clear();
                              _tipo = null;
                              _recargar();
                            },
                          ),
                        ]),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: margenCentrado(context, vertical: 0, ancho: anchoAmplio)
                        .copyWith(bottom: 28),
                    sliver: SliverGrid.builder(
                      gridDelegate: _rejilla(context),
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

/// Cuadrícula del catálogo. El alto de la tarjeta crece con el tamaño de letra del sistema
/// para que el texto no se corte con letra grande.
SliverGridDelegate _rejilla(BuildContext context) => SliverGridDelegateWithMaxCrossAxisExtent(
      // En teléfono, una tarjeta por renglón: dos columnas de 160 px cortan el precio.
      maxCrossAxisExtent: MediaQuery.sizeOf(context).width < 600 ? 600 : 300,
      mainAxisExtent: 170 + MediaQuery.textScalerOf(context).scale(170),
      crossAxisSpacing: 20,
      mainAxisSpacing: 22,
    );

/// Tarjeta de espera con la misma forma que la real, para que la página no salte al cargar.
class TarjetaCargando extends StatelessWidget {
  const TarjetaCargando({super.key});

  @override
  Widget build(BuildContext context) {
    Widget barra(double ancho, double alto) => Container(
          width: ancho,
          height: alto,
          decoration: BoxDecoration(color: lavanda, borderRadius: BorderRadius.circular(4)),
        );
    return Semantics(
      label: 'Cargando tour',
      child: ExcludeSemantics(
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 170, color: const Color(0xFFE9E6F5)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                barra(double.infinity, 16),
                const SizedBox(height: 8),
                barra(140, 16),
                const SizedBox(height: 12),
                barra(110, 12),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

void _abrirDetalle(BuildContext context, Tour tour) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => PantallaDetalleTour(tour.id)));

/// Tarjeta del catálogo: imagen arriba, nombre, datos y precio "Desde".
class TarjetaTour extends StatelessWidget {
  final Tour tour;
  const TarjetaTour(this.tour, {super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirDetalle(context, tour),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ImagenTipo(tour.tipo,
              alto: 170,
              icono: 48,
              encima: Positioned(left: 10, top: 10, child: ChipTipo(tour.tipo))),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tour.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16.5, height: 1.25)),
                const SizedBox(height: 6),
                Text('${horas(tour.duracionHoras)} • Sale a las ${hora(tour.horaSalida)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, color: gris)),
                const Spacer(),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text.rich(maxLines: 1, overflow: TextOverflow.ellipsis, TextSpan(children: [
                    const TextSpan(
                        text: 'Desde ', style: TextStyle(color: gris, fontSize: 13.5)),
                    TextSpan(
                        text: '${pesos(tour.precioMxn)} MXN',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  ])),
                ),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('por persona', style: TextStyle(color: gris, fontSize: 12)),
                ),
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
      title: Text(tour.nombre, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text('${e.nombre} • ${horas(tour.duracionHoras)} • sale ${hora(tour.horaSalida)}',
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
