import 'package:flutter/material.dart';

/// Tema de la app: azul, esquinas redondeadas, campos rellenos y tarjetas planas con borde suave.
const azul = Color(0xFF2563EB);

ThemeData crearTema(Brightness brillo) {
  final colores = ColorScheme.fromSeed(seedColor: azul, brightness: brillo);
  final redondeo = BorderRadius.circular(14);
  return ThemeData(
    useMaterial3: true,
    colorScheme: colores,
    scaffoldBackgroundColor: colores.surfaceContainerLowest,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: colores.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: colores.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colores.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colores.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colores.surfaceContainerHigh.withValues(alpha: 0.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: redondeo,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: redondeo,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: redondeo,
        borderSide: BorderSide(color: colores.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: redondeo,
        borderSide: BorderSide(color: colores.error),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: redondeo),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: redondeo),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(
        colores.surfaceContainerHigh.withValues(alpha: 0.5),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: redondeo),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colores.surface,
      indicatorColor: colores.primaryContainer,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
    ),
  );
}

/// Ancho máximo del contenido: en pantallas grandes los formularios no van de lado a lado.
const anchoContenido = 640.0;

/// Margen para listas desplazables: centra el contenido sin achicar la zona de desplazamiento.
EdgeInsets margenCentrado(BuildContext context, {double vertical = 16}) {
  final ancho = MediaQuery.sizeOf(context).width;
  final lado = ancho > anchoContenido + 32
      ? (ancho - anchoContenido) / 2
      : 16.0;
  return EdgeInsets.symmetric(horizontal: lado, vertical: vertical);
}

/// Para pantallas que no son una sola lista (catálogo, chat): una columna centrada.
class Centrado extends StatelessWidget {
  final Widget child;
  const Centrado({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: anchoContenido),
      child: child,
    ),
  );
}
