import 'package:flutter/material.dart';

import 'api.dart';
import 'pantallas/catalogo.dart';
import 'pantallas/chat.dart';
import 'pantallas/consulta_folio.dart';
import 'pantallas/recomendar.dart';

void main() => runApp(AppTours(api: ApiTours()));

/// Hace llegar la misma ApiTours a todas las pantallas (y permite cambiarla en pruebas).
class ProveedorApi extends InheritedWidget {
  final ApiTours api;
  const ProveedorApi({super.key, required this.api, required super.child});

  static ApiTours de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProveedorApi>()!.api;

  @override
  bool updateShouldNotify(ProveedorApi oldWidget) => api != oldWidget.api;
}

class AppTours extends StatelessWidget {
  final ApiTours api;
  const AppTours({super.key, required this.api});

  @override
  Widget build(BuildContext context) => ProveedorApi(
        api: api,
        child: MaterialApp(
          title: 'Tours Morelia',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: const Color(0xFF8D5524), useMaterial3: true),
          darkTheme: ThemeData(
              colorSchemeSeed: const Color(0xFF8D5524),
              brightness: Brightness.dark,
              useMaterial3: true),
          home: const Inicio(),
        ),
      );
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  int _seccion = 0;

  // Se construyen una vez: IndexedStack las mantiene vivas (no se pierde el formulario ni el chat).
  late final _paginas = [
    const PantallaRecomendar(),
    const PantallaCatalogo(),
    PantallaChat(irARecomendar: () => setState(() => _seccion = 0)),
    const PantallaConsultaFolio(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _seccion, children: _paginas),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _seccion,
          onDestinationSelected: (i) => setState(() => _seccion = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome), label: 'Recomendar'),
            NavigationDestination(icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map), label: 'Catálogo'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble), label: 'Asistente'),
            NavigationDestination(icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number), label: 'Mi reserva'),
          ],
        ),
      );
}
