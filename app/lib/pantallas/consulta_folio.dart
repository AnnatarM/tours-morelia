import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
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
        appBar: AppBar(title: const Text('Consultar reserva')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            Expanded(
              child: TextField(
                key: const ValueKey('campo_folio'),
                controller: _folio,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                    labelText: 'Folio', hintText: 'p. ej. 3FA9C21B', border: OutlineInputBorder()),
                onSubmitted: (_) => _buscar(),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _buscar, child: const Text('Buscar')),
          ]),
          const SizedBox(height: 16),
          if (_consulta != null)
            FutureBuilder<Reserva>(
              future: _consulta,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) return VistaError(snap.error!);
                return VistaReserva(snap.data!);
              },
            ),
        ]),
      );
}
