// Prueba de interfaz: inicio de sesión, agenda y navegación entre pestañas.
// Ejecutar: flutter test

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_dental/main.dart';

void main() {
  testWidgets('login de demostración → agenda → pacientes → ficha', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: GestionDentalApp()));
    await tester.pumpAndSettle();
    expect(find.text('Gestión Dental'), findsOneWidget);

    await tester.tap(find.text('Titular (Dra. López)'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Agenda de hoy'), findsOneWidget);
    expect(find.text('Mariana Torres Vega'), findsWidgets);

    await tester.tap(find.text('Pacientes').last);
    await tester.pumpAndSettle();
    expect(find.text('Pacientes'), findsWidgets);

    await tester.tap(find.text('Mariana Torres Vega').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Alergia a penicilina'), findsWidgets);
    expect(find.text('Odontograma'), findsOneWidget);
  });
}
