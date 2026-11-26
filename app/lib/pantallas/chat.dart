import 'package:flutter/material.dart';

import '../formato.dart';
import '../main.dart';
import '../modelos.dart';
import '../tema.dart';
import 'catalogo.dart';
import 'reserva.dart';

/// Un renglón del chat: lo que escribió el comprador o lo que contestó el asistente.
class Mensaje {
  final bool delComprador;
  final String texto;
  final RespuestaAsistente? respuesta;
  /// Si falló la red, el texto que se puede volver a enviar.
  final String? reintentar;

  const Mensaje.comprador(this.texto)
      : delComprador = true,
        respuesta = null,
        reintentar = null;
  Mensaje.asistente(RespuestaAsistente r)
      : delComprador = false,
        texto = r.respuesta,
        respuesta = r,
        reintentar = null;
  const Mensaje.error(this.texto, this.reintentar)
      : delComprador = false,
        respuesta = null;
}

const _sugerencias = [
  'Hola',
  '¿Qué pasa si llueve?',
  '¿Hay tours en la noche?',
  '¿Qué tour nos conviene?',
];

class PantallaChat extends StatefulWidget {
  /// La pestaña Recomendar vive en Inicio; el chat solo pide que la abran.
  final VoidCallback? irARecomendar;
  const PantallaChat({super.key, this.irARecomendar});

  @override
  State<PantallaChat> createState() => _PantallaChatState();
}

class _PantallaChatState extends State<PantallaChat> {
  final _texto = TextEditingController();
  final _desplazamiento = ScrollController();
  final _mensajes = <Mensaje>[];
  bool _enviando = false;

  @override
  void dispose() {
    _texto.dispose();
    _desplazamiento.dispose();
    super.dispose();
  }

  Future<void> _enviar([String? texto]) async {
    final mensaje = (texto ?? _texto.text).trim();
    if (mensaje.isEmpty || _enviando) return;
    final api = ProveedorApi.de(context);
    setState(() {
      _mensajes.add(Mensaje.comprador(mensaje));
      _texto.clear();
      _enviando = true;
    });
    _bajar();
    Mensaje nuevo;
    try {
      nuevo = Mensaje.asistente(await api.asistente(mensaje));
    } catch (e) {
      nuevo = Mensaje.error('$e', mensaje);
    }
    if (!mounted) return;
    setState(() {
      _mensajes.add(nuevo);
      _enviando = false;
    });
    _bajar();
  }

  void _bajar() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_desplazamiento.hasClients) {
          _desplazamiento.animateTo(_desplazamiento.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Asistente')),
        body: Centrado(
          child: Column(children: [
          Expanded(
            child: _mensajes.isEmpty
                ? _Bienvenida(alElegir: _enviar)
                : ListView.builder(
                    controller: _desplazamiento,
                    padding: const EdgeInsets.all(12),
                    itemCount: _mensajes.length,
                    itemBuilder: (context, i) => _Burbuja(
                      _mensajes[i],
                      irARecomendar: widget.irARecomendar,
                      reintentar: _enviar,
                    ),
                  ),
          ),
          if (_enviando) const LinearProgressIndicator(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('campo_chat'),
                    controller: _texto,
                    maxLength: 500,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _enviar(),
                    decoration: const InputDecoration(
                      hintText: 'Pregunta por tu folio, un tour o el clima…',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  key: const ValueKey('boton_enviar'),
                  tooltip: 'Enviar',
                  onPressed: _enviando ? null : _enviar,
                  icon: const Icon(Icons.send),
                ),
              ]),
            ),
          ),
        ]),
        ),
      );
}

class _Bienvenida extends StatelessWidget {
  final void Function(String) alElegir;
  const _Bienvenida({required this.alElegir});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.support_agent, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text('¿En qué te ayudo?', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Consulto tu reserva con el folio, te muestro tours y resuelvo dudas '
                'de clima, qué llevar y cancelaciones.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              for (final s in _sugerencias) ActionChip(label: Text(s), onPressed: () => alElegir(s)),
            ]),
          ]),
        ),
      );
}

class _Burbuja extends StatelessWidget {
  final Mensaje mensaje;
  final VoidCallback? irARecomendar;
  final void Function(String) reintentar;
  const _Burbuja(this.mensaje, {this.irARecomendar, required this.reintentar});

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final m = mensaje;
    final r = m.respuesta;
    final esError = !m.delComprador && r == null;
    final fondo = m.delComprador
        ? colores.primaryContainer
        : esError
            ? colores.errorContainer
            : colores.surfaceContainerHighest;
    final color = m.delComprador
        ? colores.onPrimaryContainer
        : esError
            ? colores.onErrorContainer
            : colores.onSurface;

    return Align(
      alignment: m.delComprador ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          color: fondo,
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (r != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('Intención: ${r.intencion} · ${porcentaje(r.confianza)}',
                      style: texto.labelSmall?.copyWith(color: colores.outline)),
                ),
              Text(m.texto, style: TextStyle(color: color)),
              if (r?.fuente != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Fuente: ${r!.fuente}',
                      style: texto.labelSmall?.copyWith(color: colores.outline)),
                ),
              if (r?.reserva != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.confirmation_number_outlined),
                    label: Text('Ver reserva ${r!.reserva!.folio}'),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => PantallaReserva(r.reserva!))),
                  ),
                ),
              if (r != null && r.tours.isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: Column(children: [for (final t in r.tours) FilaTour(t)]),
                ),
              if (r?.accion == 'abrir_recomendar' && irARecomendar != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FilledButton.icon(
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Ir a Recomendar'),
                    onPressed: irARecomendar,
                  ),
                ),
              if (esError && m.reintentar != null)
                TextButton(onPressed: () => reintentar(m.reintentar!), child: const Text('Reintentar')),
            ]),
          ),
        ),
      ),
    );
  }
}
