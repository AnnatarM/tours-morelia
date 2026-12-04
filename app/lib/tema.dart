import 'package:flutter/material.dart';

/// Tema de la app: estilo de mercado de actividades. Fondo blanco, texto azul marino,
/// acento naranja en botones tipo píldora, filtros lavanda y tarjetas con borde suave.
/// Naranja de acción: texto blanco encima cumple 4.5:1 (WCAG AA).
const acento = Color(0xFFD63B1A);
/// Naranja vivo de la marca: solo para el logotipo (texto grande, 3:1).
const naranjaMarca = Color(0xFFFA4F2D);

/// Fuente de toda la app (declarada en pubspec.yaml).
const fuente = 'Atkinson Hyperlegible';

/// Escala de espaciado (ritmo de 8 dp).
const espacioS = 8.0;
const espacioM = 16.0;
const espacioL = 24.0;
const espacioXL = 32.0;
const acentoOscuro = Color(0xFFB22217);
const marino = Color(0xFF020226);
const lavanda = Color(0xFFF1EEFB);
const lavandaFuerte = Color(0xFFDAD2F4);
const verde = Color(0xFF00825B);
const gris = Color(0xFF585871);
const borde = Color(0xFFDCDCE5);
const fondoSuave = Color(0xFFF7F7FA);

ThemeData crearTema() {
  final colores = ColorScheme.fromSeed(seedColor: acento).copyWith(
    primary: acento,
    onPrimary: Colors.white,
    primaryContainer: lavanda,
    onPrimaryContainer: marino,
    secondary: marino,
    tertiaryContainer: const Color(0xFFFFF1EC),
    onTertiaryContainer: acentoOscuro,
    surface: Colors.white,
    onSurface: marino,
    onSurfaceVariant: gris,
    outline: gris,
    outlineVariant: borde,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: fondoSuave,
    surfaceContainer: fondoSuave,
    surfaceContainerHigh: lavanda,
    surfaceContainerHighest: lavanda,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colores,
    fontFamily: fuente,
  );
  TextStyle? negritas(TextStyle? s) => s?.copyWith(fontWeight: FontWeight.w800, color: marino);
  final texto = base.textTheme.apply(bodyColor: marino, displayColor: marino).copyWith(
        headlineMedium: negritas(base.textTheme.headlineMedium),
        headlineSmall: negritas(base.textTheme.headlineSmall),
        titleLarge: negritas(base.textTheme.titleLarge),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      );
  final redondeo = BorderRadius.circular(12);
  const pildora = StadiumBorder();

  return base.copyWith(
    textTheme: texto,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: Colors.white,
      foregroundColor: marino,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: borde)),
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: marino),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: redondeo, side: const BorderSide(color: borde)),
    ),
    dividerTheme: const DividerThemeData(color: borde, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: gris),
      floatingLabelStyle: const TextStyle(color: marino, fontWeight: FontWeight.w700),
      hintStyle: const TextStyle(color: gris),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: redondeo, borderSide: const BorderSide(color: borde)),
      enabledBorder:
          OutlineInputBorder(borderRadius: redondeo, borderSide: const BorderSide(color: borde)),
      focusedBorder: OutlineInputBorder(
          borderRadius: redondeo, borderSide: const BorderSide(color: marino, width: 2)),
      errorBorder:
          OutlineInputBorder(borderRadius: redondeo, borderSide: BorderSide(color: colores.error)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: acento,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: pildora,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: marino,
        side: const BorderSide(color: borde),
        shape: pildora,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: acento,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: lavanda,
      selectedColor: marino,
      checkmarkColor: Colors.white,
      labelStyle: WidgetStateTextStyle.resolveWith((estados) => TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: estados.contains(WidgetState.selected) ? Colors.white : marino,
          )),
      iconTheme: const IconThemeData(color: marino, size: 18),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: const WidgetStatePropertyAll(Colors.white),
      shape: const WidgetStatePropertyAll(
          StadiumBorder(side: BorderSide(color: borde, width: 1.5))),
      padding: const WidgetStatePropertyAll(EdgeInsets.only(left: 18, right: 6)),
      hintStyle: const WidgetStatePropertyAll(TextStyle(color: gris)),
      constraints: const BoxConstraints(minHeight: 54),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? Colors.white : gris),
      trackColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? acento : lavanda),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: acento),
    drawerTheme: const DrawerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      width: 320,
    ),
    navigationDrawerTheme: NavigationDrawerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: lavanda,
      tileHeight: 52,
      iconTheme: WidgetStateProperty.resolveWith((e) => IconThemeData(
            color: e.contains(WidgetState.selected) ? acento : marino,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((e) => TextStyle(
            fontSize: 15,
            fontWeight: e.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: marino,
          )),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: lavanda,
      iconTheme: WidgetStateProperty.resolveWith((e) => IconThemeData(
            color: e.contains(WidgetState.selected) ? marino : gris,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((e) => TextStyle(
            fontSize: 12,
            fontWeight: e.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: e.contains(WidgetState.selected) ? marino : gris,
          )),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: marino,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      iconColor: marino,
    ),
  );
}

/// Ancho máximo de formularios y fichas.
const anchoContenido = 760.0;

/// Ancho máximo de las cuadrículas (catálogo).
const anchoAmplio = 1200.0;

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

/// Barra superior blanca con la marca en naranja, para las secciones principales.
/// Llave del Scaffold principal: la barra de cada sección abre con ella el menú lateral.
final llaveMenu = GlobalKey<ScaffoldState>();

AppBar barraMarca() => AppBar(
      toolbarHeight: 64,
      titleSpacing: 4,
      leading: IconButton(
        tooltip: 'Menú',
        icon: const Icon(Icons.menu, color: marino),
        onPressed: () => llaveMenu.currentState?.openDrawer(),
      ),
      title: const Text('TOURS MORELIA',
          style: TextStyle(
              color: naranjaMarca, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -0.4)),
    );

/// Encabezado de sección principal sobre fondo blanco: rótulo, título grande, subtítulo
/// y un contenido opcional (por ejemplo, el buscador).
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
  Widget build(BuildContext context) => Centrado(
        ancho: ancho,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 26, 16, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icono, size: 16, color: gris),
              const SizedBox(width: 6),
              Flexible(child: Text(rotulo, style: const TextStyle(color: gris, fontSize: 13.5))),
            ]),
            const SizedBox(height: 8),
            Text(titulo,
                style: const TextStyle(
                    color: marino,
                    fontSize: 30,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5)),
            if (subtitulo != null) ...[
              const SizedBox(height: 8),
              Text(subtitulo!, style: const TextStyle(color: gris, fontSize: 15.5, height: 1.4)),
            ],
            if (child != null) ...[const SizedBox(height: 18), child!],
          ]),
        ),
      );
}

/// Título de sección en negritas.
class TituloSeccion extends StatelessWidget {
  final String texto;
  final String? rotulo;
  const TituloSeccion(this.texto, {super.key, this.rotulo});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (rotulo != null)
            Text(rotulo!, style: const TextStyle(color: gris, fontSize: 13)),
          Text(texto,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: marino, letterSpacing: -0.3)),
        ]),
      );
}

/// Una ventaja con icono en círculo lavanda, título y descripción.
class Ventaja extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  const Ventaja(this.icono, this.titulo, this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(color: lavanda, shape: BoxShape.circle),
          child: Icon(icono, color: marino, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 2),
            Text(texto, style: const TextStyle(color: gris, fontSize: 13)),
          ]),
        ),
      ]);
}

/// Fila de ventajas que pasa a columna en pantallas angostas.
class FilaVentajas extends StatelessWidget {
  final List<Ventaja> ventajas;
  const FilaVentajas(this.ventajas, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final columnas = c.maxWidth > 600 ? ventajas.length : 1;
        final ancho = (c.maxWidth - 20 * (columnas - 1)) / columnas;
        return Wrap(spacing: 20, runSpacing: 16, children: [
          for (final v in ventajas) SizedBox(width: ancho, child: v),
        ]);
      });
}
