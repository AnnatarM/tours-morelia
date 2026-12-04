import 'package:flutter/material.dart';

import 'api.dart';
import 'pantallas/catalogo.dart';
import 'pantallas/chat.dart';
import 'pantallas/consulta_folio.dart';
import 'pantallas/recomendar.dart';
import 'tema.dart';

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
          theme: crearTema(),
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

  void _elegir(int i) {
    setState(() => _seccion = i);
    llaveMenu.currentState?.closeDrawer();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        key: llaveMenu,
        body: IndexedStack(index: _seccion, children: _paginas),
        drawer: NavigationDrawer(
          selectedIndex: _seccion,
          onDestinationSelected: _elegir,
          children: const [
            Padding(
              padding: EdgeInsets.fromLTRB(28, 24, 16, 4),
              child: Text('TOURS MORELIA',
                  style: TextStyle(
                      color: naranjaMarca,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4)),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(28, 0, 16, 16),
              child: Text('Tours y actividades en Morelia',
                  style: TextStyle(color: gris, fontSize: 13)),
            ),
            Divider(indent: 28, endIndent: 28),
            SizedBox(height: 10),
            NavigationDrawerDestination(icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome), label: Text('Recomendar')),
            NavigationDrawerDestination(icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map), label: Text('Catálogo')),
            NavigationDrawerDestination(icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble), label: Text('Asistente')),
            NavigationDrawerDestination(icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number), label: Text('Mi reserva')),
          ],
        ),
      );
}
