import 'package:flutter/material.dart';

/// Tema de la app: estilo de agencia de viajes, magenta sobre blanco, botones tipo píldora,
/// tarjetas blancas con borde suave y encabezados en negritas.
const magenta = Color(0xFFEA0558);
const magentaOscuro = Color(0xFFB80045);
const rosaClaro = Color(0xFFFFEAF1);
const verde = Color(0xFF00825B);
const tinta = Color(0xFF333333);
const gris = Color(0xFF68737D);
const borde = Color(0xFFE4E6E8);
const fondoGris = Color(0xFFF7F7F8);

ThemeData crearTema() {
  final colores = ColorScheme.fromSeed(seedColor: magenta).copyWith(
    primary: magenta,
    onPrimary: Colors.white,
    primaryContainer: rosaClaro,
    onPrimaryContainer: magentaOscuro,
    secondary: magenta,
    tertiaryContainer: rosaClaro,
    onTertiaryContainer: magentaOscuro,
    surface: Colors.white,
    onSurface: tinta,
    onSurfaceVariant: gris,
    outline: gris,
    outlineVariant: borde,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: fondoGris,
    surfaceContainer: fondoGris,
    surfaceContainerHigh: const Color(0xFFF1F2F3),
    surfaceContainerHighest: const Color(0xFFF1F2F3),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colores);
  final texto = base.textTheme.apply(bodyColor: tinta, displayColor: tinta).copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        headlineSmall: base.textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w700, color: tinta),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: tinta),
        titleMedium:
            base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: tinta),
        titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: tinta),
      );
  final redondeo = BorderRadius.circular(8);
  final pildora = const StadiumBorder();

  return base.copyWith(
    textTheme: texto,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: magenta,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: redondeo,
        side: const BorderSide(color: borde),
      ),
    ),
    dividerTheme: const DividerThemeData(color: borde, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: gris),
      floatingLabelStyle: const TextStyle(color: magenta, fontWeight: FontWeight.w600),
      hintStyle: const TextStyle(color: gris),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: redondeo, borderSide: const BorderSide(color: borde)),
      enabledBorder:
          OutlineInputBorder(borderRadius: redondeo, borderSide: const BorderSide(color: borde)),
      focusedBorder: OutlineInputBorder(
          borderRadius: redondeo, borderSide: const BorderSide(color: magenta, width: 2)),
      errorBorder:
          OutlineInputBorder(borderRadius: redondeo, borderSide: BorderSide(color: colores.error)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: magenta,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 26),
        shape: pildora,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: magenta,
        side: const BorderSide(color: magenta),
        shape: pildora,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: magenta,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        // Solo afecta a IconButton.filled; los normales ignoran el fondo.
        backgroundColor: magenta,
        foregroundColor: Colors.white,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: BorderSide(color: borde)),
      side: const BorderSide(color: borde),
      backgroundColor: Colors.white,
      selectedColor: magenta,
      checkmarkColor: Colors.white,
      labelStyle: WidgetStateTextStyle.resolveWith((estados) => TextStyle(
            fontWeight: FontWeight.w600,
            color: estados.contains(WidgetState.selected) ? Colors.white : tinta,
          )),
      iconTheme: const IconThemeData(color: magenta, size: 18),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: const WidgetStatePropertyAll(Colors.white),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
      hintStyle: const WidgetStatePropertyAll(TextStyle(color: gris)),
      constraints: const BoxConstraints(minHeight: 52),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? Colors.white : gris),
      trackColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? magenta : const Color(0xFFE9EBED)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: magenta),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: rosaClaro,
      iconTheme: WidgetStateProperty.resolveWith((e) => IconThemeData(
            color: e.contains(WidgetState.selected) ? magenta : gris,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((e) => TextStyle(
            fontSize: 12,
            fontWeight: e.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: e.contains(WidgetState.selected) ? magenta : gris,
          )),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: tinta,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      iconColor: magenta,
    ),
  );
}

/// Ancho máximo de formularios y fichas.
const anchoContenido = 720.0;

/// Ancho máximo de las cuadrículas (catálogo).
const anchoAmplio = 1140.0;

/// Margen para listas desplazables: centra el contenido sin achicar la zona de desplazamiento.
EdgeInsets margenCentrado(BuildContext context, {double vertical = 16, double ancho = anchoContenido}) {
  final pantalla = MediaQuery.sizeOf(context).width;
  final lado = pantalla > ancho + 32 ? (pantalla - ancho) / 2 : 16.0;
  return EdgeInsets.symmetric(horizontal: lado, vertical: vertical);
}

/// Una columna centrada con ancho máximo.
class Centrado extends StatelessWidget {
  final Widget child;
  final double ancho;
  const Centrado({super.key, required this.child, this.ancho = anchoContenido});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: ancho),
          child: child,
        ),
      );
}

/// Barra superior magenta con la marca, para las secciones principales.
AppBar barraMarca() => AppBar(
      toolbarHeight: 60,
      titleSpacing: 20,
      title: const Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.travel_explore, size: 26),
        SizedBox(width: 8),
        Text('toursmorelia',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
      ]),
    );

/// Portada oscura con degradado, como la foto de cabecera de una agencia: rótulo, título,
/// subtítulo y un contenido opcional (por ejemplo, el buscador).
class BannerPortada extends StatelessWidget {
  final String rotulo;
  final String titulo;
  final String? subtitulo;
  final IconData icono;
  final Widget? child;
  final double ancho;
  const BannerPortada({
    super.key,
    required this.rotulo,
    required this.titulo,
    this.subtitulo,
    this.icono = Icons.location_city,
    this.child,
    this.ancho = anchoContenido,
  });

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B1530), Color(0xFF3A1838), Color(0xFF7A0E45)],
          ),
        ),
        child: Stack(children: [
          Positioned(
            right: -30,
            bottom: -40,
            child: Icon(icono, size: 220, color: Colors.white.withValues(alpha: 0.07)),
          ),
          Centrado(
            ancho: ancho,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 30),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(rotulo.toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Text(titulo,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w800)),
                if (subtitulo != null) ...[
                  const SizedBox(height: 8),
                  Text(subtitulo!,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15)),
                ],
                if (child != null) ...[const SizedBox(height: 20), child!],
              ]),
            ),
          ),
        ]),
      );
}

/// Título de sección en negritas, como "Principales destinos".
class TituloSeccion extends StatelessWidget {
  final String texto;
  final String? rotulo;
  const TituloSeccion(this.texto, {super.key, this.rotulo});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (rotulo != null)
            Text(rotulo!.toUpperCase(),
                style: const TextStyle(
                    color: magenta, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1)),
          Text(texto,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: tinta)),
        ]),
      );
}

/// Una ventaja con icono magenta, título y descripción (fila de beneficios bajo la portada).
class Ventaja extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  const Ventaja(this.icono, this.titulo, this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icono, color: magenta, size: 30),
        const SizedBox(height: 8),
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        const SizedBox(height: 4),
        Text(texto, style: const TextStyle(color: gris, fontSize: 13)),
      ]);
}

/// Fila de ventajas que pasa a columna en pantallas angostas.
class FilaVentajas extends StatelessWidget {
  final List<Ventaja> ventajas;
  const FilaVentajas(this.ventajas, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final columnas = c.maxWidth > 560 ? ventajas.length : 1;
        final ancho = (c.maxWidth - 20 * (columnas - 1)) / columnas;
        return Wrap(spacing: 20, runSpacing: 16, children: [
          for (final v in ventajas) SizedBox(width: ancho, child: v),
        ]);
      });
}
