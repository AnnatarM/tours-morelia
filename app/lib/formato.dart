import 'package:flutter/material.dart';

/// Cómo se ve cada tipo de tour en pantalla.
class EstiloTipo {
  final String nombre;
  final IconData icono;
  final Color color;
  const EstiloTipo(this.nombre, this.icono, this.color);
}

const estilosTipo = {
  'cultural': EstiloTipo('Cultural', Icons.account_balance, Color(0xFF7C3AED)),
  'gastronomico': EstiloTipo('Gastronómico', Icons.restaurant, Color(0xFFE11D48)),
  'naturaleza': EstiloTipo('Naturaleza', Icons.forest, Color(0xFF059669)),
  'aventura': EstiloTipo('Aventura', Icons.terrain, Color(0xFFEA580C)),
  'nocturno': EstiloTipo('Nocturno', Icons.nightlight_round, Color(0xFF1E40AF)),
};

EstiloTipo estiloDe(String tipo) =>
    estilosTipo[tipo] ?? EstiloTipo(tipo, Icons.tour, Colors.blueGrey);

String pesos(num valor) {
  final entero = valor.round().toString();
  final conComas = entero.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '\$$conComas';
}

String hora(int h) => '${h.toString().padLeft(2, '0')}:00';

String horas(double h) => h == h.roundToDouble() ? '${h.round()} h' : '$h h';

String porcentaje(double p) => '${(p * 100).round()}%';

/// Etiquetas legibles para los valores que manda /tours/opciones/.
const etiquetas = {
  'nivel_actividad': 'Nivel de actividad',
  'interes': 'Interés principal',
  'clima': 'Clima esperado',
  'tipo_grupo': 'Tipo de grupo',
  'bajo': 'Bajo',
  'medio': 'Medio',
  'alto': 'Alto',
  'historia': 'Historia',
  'comida': 'Comida',
  'naturaleza': 'Naturaleza',
  'adrenalina': 'Adrenalina',
  'fotografia': 'Fotografía',
  'despejado': 'Despejado',
  'frio': 'Frío',
  'lluvia': 'Lluvia',
  'familia': 'Familia',
  'pareja': 'Pareja',
  'amigos': 'Amigos',
  'solo': 'Solo',
  'escolar': 'Escolar',
};

String etiqueta(String clave) => etiquetas[clave] ?? clave;

/// Etiqueta azul marino con el icono y nombre del tipo (va sobre la imagen del tour).
class ChipTipo extends StatelessWidget {
  final String tipo;
  const ChipTipo(this.tipo, {super.key});

  @override
  Widget build(BuildContext context) {
    final e = estiloDe(tipo);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF020226),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(e.icono, size: 13, color: Colors.white),
        const SizedBox(width: 5),
        Text(e.nombre,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Imagen de portada de un tour: degradado del color de su tipo con el icono grande
/// (el catálogo no trae fotos).
class ImagenTipo extends StatelessWidget {
  final String tipo;
  final double? alto;
  final double radio;
  final double icono;
  final Widget? encima;
  const ImagenTipo(this.tipo,
      {super.key, this.alto, this.radio = 0, this.icono = 56, this.encima});

  @override
  Widget build(BuildContext context) {
    final e = estiloDe(tipo);
    final oscuro = Color.lerp(e.color, Colors.black, 0.45)!;
    // La imagen es decorativa: el lector de pantalla ya lee el nombre y el tipo en texto.
    return ExcludeSemantics(
      excluding: encima == null,
      child: ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: Container(
        height: alto,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(e.color, Colors.white, 0.15)!, oscuro],
          ),
        ),
        child: Stack(fit: StackFit.expand, children: [
          Positioned(
            right: -icono * 0.25,
            bottom: -icono * 0.3,
            child: Icon(e.icono, size: icono * 2.2, color: Colors.white.withValues(alpha: 0.12)),
          ),
          Center(child: Icon(e.icono, size: icono, color: Colors.white)),
          ?encima,
        ]),
      ),
    ),
    );
  }
}

/// Mensaje de error con botón de reintento.
class VistaError extends StatelessWidget {
  final Object error;
  final VoidCallback? reintentar;
  const VistaError(this.error, {super.key, this.reintentar});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text('$error', textAlign: TextAlign.center),
            if (reintentar != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: reintentar, child: const Text('Reintentar')),
            ],
          ]),
        ),
      );
}
