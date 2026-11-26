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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Catálogo de tours')),
        body: Centrado(
          child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SearchBar(
              controller: _busqueda,
              hintText: 'Buscar por nombre o descripción',
              leading: const Icon(Icons.search),
              onChanged: _alEscribir,
              elevation: const WidgetStatePropertyAll(0),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final e in estilosTipo.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      avatar: Icon(e.value.icono, size: 18),
                      label: Text(e.value.nombre),
                      selected: _tipo == e.key,
                      onSelected: (s) {
                        _tipo = s ? e.key : null;
                        _recargar();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Tour>>(
              future: _tours,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) return VistaError(snap.error!, reintentar: _recargar);
                final tours = snap.data!;
                if (tours.isEmpty) return const Center(child: Text('Sin resultados'));
                return RefreshIndicator(
                  onRefresh: () async {
                    _recargar();
                    await _tours;
                  },
                  child: ListView.separated(
                    itemCount: tours.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) => FilaTour(tours[i]),
                  ),
                );
              },
            ),
          ),
        ]),
        ),
      );
}

/// Renglón reutilizable: catálogo y tours sugeridos.
class FilaTour extends StatelessWidget {
  final Tour tour;
  final VoidCallback? alTocar;
  final Widget? accion;
  const FilaTour(this.tour, {super.key, this.alTocar, this.accion});

  @override
  Widget build(BuildContext context) {
    final e = estiloDe(tour.tipo);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: e.color.withValues(alpha: 0.12),
        child: Icon(e.icono, color: e.color),
      ),
      title: Text(tour.nombre),
      subtitle: Text('${e.nombre} · ${horas(tour.duracionHoras)} · sale ${hora(tour.horaSalida)}'),
      trailing: accion ??
          Text(pesos(tour.precioMxn), style: Theme.of(context).textTheme.titleSmall),
      onTap: alTocar ??
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => PantallaDetalleTour(tour.id))),
    );
  }
}
