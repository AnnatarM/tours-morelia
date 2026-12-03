import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';
import 'reserva.dart';

class PantallaConsultaFolio extends StatefulWidget {
  const PantallaConsultaFolio({super.key});

  @override
  State<PantallaConsultaFolio> createState() => _PantallaConsultaFolioState();
}

class _PantallaConsultaFolioState extends State<PantallaConsultaFolio> {
  final _folio = TextEditingController();
  Future<Reserva>? _consulta;

  @override
  void dispose() {
    _folio.dispose();
    super.dispose();
  }

  void _buscar() {
    final folio = _folio.text.trim();
    if (folio.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _consulta = ProveedorApi.de(context).reserva(folio)..ignore();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: barraMarca(),
        body: ListView(children: [
          BannerPortada(
            rotulo: 'Reservas con folio',
            titulo: 'Consulta tu reserva',
            subtitulo: 'Escribe el folio que recibiste al reservar.',
            icono: Icons.confirmation_number,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
              decoration: const ShapeDecoration(
                  color: Colors.white,
                  shape: StadiumBorder(side: BorderSide(color: borde, width: 1.5))),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('campo_folio'),
                    controller: _folio,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Folio, p. ej. 3FA9C21B',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      prefixIcon: Icon(Icons.confirmation_number_outlined, color: gris),
                    ),
                    onSubmitted: (_) => _buscar(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _buscar,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Buscar'),
                ),
              ]),
            ),
          ),
          if (_consulta != null)
            Centrado(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                child: FutureBuilder<Reserva>(
                  future: _consulta,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) return VistaError(snap.error!);
                    return VistaReserva(snap.data!);
                  },
                ),
              ),
            ),
        ]),
      );
}
