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
        if (!_desplazamiento.hasClients) return;
        final fin = _desplazamiento.position.maxScrollExtent;
        // Si el sistema pide reducir el movimiento, se salta sin animar.
        if (MediaQuery.of(context).disableAnimations) {
          _desplazamiento.jumpTo(fin);
        } else {
          _desplazamiento.animateTo(fin,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: barraMarca(),
        backgroundColor: fondoSuave,
        body: Column(children: [
          Expanded(
            child: _mensajes.isEmpty
                ? _Bienvenida(alElegir: _enviar)
                : Centrado(
                    child: ListView.builder(
                      controller: _desplazamiento,
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                      itemCount: _mensajes.length + (_enviando ? 1 : 0),
                      itemBuilder: (context, i) => i == _mensajes.length
                          ? const _Escribiendo()
                          : _Burbuja(
                              _mensajes[i],
                              irARecomendar: widget.irARecomendar,
                              reintentar: _enviar,
                            ),
                    ),
                  ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: borde)),
            ),
            child: SafeArea(
              top: false,
              child: Centrado(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('campo_chat'),
                        controller: _texto,
                        maxLength: 500,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _enviar(),
                        decoration: InputDecoration(
                          hintText: 'Pregunta por tu folio, un tour o el clima…',
                          counterText: '',
                          filled: true,
                          fillColor: fondoSuave,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          border: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(30)),
                              borderSide: BorderSide(color: borde)),
                          enabledBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(30)),
                              borderSide: BorderSide(color: borde)),
                          focusedBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(30)),
                              borderSide: BorderSide(color: marino, width: 2)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      key: const ValueKey('boton_enviar'),
                      tooltip: 'Enviar',
                      iconSize: 22,
                      style: IconButton.styleFrom(
                          minimumSize: const Size(50, 50),
                          backgroundColor: acento,
                          foregroundColor: Colors.white),
                      onPressed: _enviando ? null : _enviar,
                      icon: const Icon(Icons.send),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      );
}

class _Bienvenida extends StatelessWidget {
  final void Function(String) alElegir;
  const _Bienvenida({required this.alElegir});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            color: lavanda,
            child: Centrado(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 36, 20, 36),
                child: Column(children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.support_agent, size: 42, color: acento),
                  ),
                  const SizedBox(height: 14),
                  const Text('Asistente 24/7',
                      style: TextStyle(color: gris, fontSize: 13.5)),
                  const SizedBox(height: 4),
                  const Text('¿En qué te ayudo?',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                  const SizedBox(height: 6),
                  const Text(
                      'Consulto tu reserva con el folio, te muestro tours y resuelvo dudas '
                      'de clima, qué llevar y cancelaciones.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: gris, fontSize: 15)),
                ]),
              ),
            ),
          ),
          Centrado(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                const Text('Preguntas frecuentes',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  for (final s in _sugerencias)
                    ActionChip(
                      avatar: const Icon(Icons.chat_bubble_outline, size: 16),
                      label: Text(s),
                      onPressed: () => alElegir(s),
                    ),
                ]),
              ]),
            ),
          ),
        ]),
      );
}

/// Aviso de que la respuesta viene en camino (se anuncia también al lector de pantalla).
class _Escribiendo extends StatelessWidget {
  const _Escribiendo();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          liveRegion: true,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: borde),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 10),
              Text('El asistente está escribiendo…', style: TextStyle(color: gris)),
            ]),
          ),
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
        ? marino
        : esError
            ? colores.errorContainer
            : Colors.white;
    final color = m.delComprador
        ? Colors.white
        : esError
            ? colores.onErrorContainer
            : colores.onSurface;

    return Align(
      alignment: m.delComprador ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          color: fondo,
          margin: const EdgeInsets.symmetric(vertical: 5),
          shape: RoundedRectangleBorder(
            side: m.delComprador ? BorderSide.none : const BorderSide(color: borde),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(m.delComprador ? 18 : 4),
              bottomRight: Radius.circular(m.delComprador ? 4 : 18),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (r != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('Intención: ${r.intencion} · ${porcentaje(r.confianza)}',
                      style: texto.labelSmall?.copyWith(color: gris, fontWeight: FontWeight.w700)),
                ),
              Text(m.texto, style: TextStyle(color: color, fontSize: 15, height: 1.4)),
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
                  margin: const EdgeInsets.only(top: 10),
                  clipBehavior: Clip.antiAlias,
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
