# Gestión Dental · App Flutter (Android e iOS)

App para doctores y personal del consultorio. Todas las pantallas funcionan con **datos de demostración en memoria**, que son los mismos de los mockups y de `db/demo/datos_demo.sql`. Las acciones aplican las mismas reglas que la base de datos: traslapes, transiciones de estado, sesiones con cargo y consumo de materiales, ventana de 24 h de WhatsApp y permisos por rol. Así puedes probar los flujos completos antes de conectar la API.

## Ejecutarla

Requisitos: Flutter 3.38.1 o superior (lo exige `flutter_local_notifications`). El código se validó con el análisis estático de Flutter 3.47.9 y Dart 3.13.7.

```bash
cd app

# 1. Genera las carpetas android/ e ios/ (no modifica lib/ ni test/)
flutter create --org com.gestiondental --project-name gestion_dental --platforms android,ios .

# 2. Dependencias
flutter pub get

# 3. Ejecutar y probar
flutter run
flutter test
```

### Ícono de la app

```bash
dart run flutter_launcher_icons
```
Genera los íconos de Android e iOS a partir de `assets/icon/`. Si el teléfono sigue mostrando el ícono anterior, desinstala la app y vuelve a correr `flutter run`.

### Notificaciones (Android)

1. Copia el contenido de `android_recursos/res/` dentro de `android/app/src/main/res/` (son las carpetas `drawable-*` con `ic_notificacion.png`, la silueta blanca que Android muestra en la barra de estado).
2. En `android/app/build.gradle.kts` agrega lo siguiente; `flutter_local_notifications` lo requiere:

```kotlin
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true   // agrega esta línea a compileOptions
        // (deja las líneas que ya existen)
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

3. En el `AndroidManifest.xml` agrega el permiso (Android 13 o superior lo pide al iniciar sesión):

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

### Permisos de plataforma (después del paso 1)

**Android** · `android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>` y antes de `<application>`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<queries>
    <intent><action android:name="android.intent.action.DIAL" /><data android:scheme="tel" /></intent>
    <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="https" /></intent>
</queries>
```

**iOS** · `ios/Runner/Info.plist`, dentro de `<dict>`:

```xml
<key>NSCameraUsageDescription</key>
<string>Para tomar fotografías y radiografías del expediente clínico.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Para adjuntar radiografías y fotografías al expediente clínico.</string>
<key>LSApplicationQueriesSchemes</key>
<array><string>tel</string><string>https</string><string>whatsapp</string></array>
```

## Usuarios de demostración

Contraseña de todos: `Demo2026!`. En la pantalla de acceso también hay botones para entrar directo.

| Usuario | Rol | Qué ve |
|---|---|---|
| `laura.lopez@sonrie.demo` | Titular (Dra. López) | Todo |
| `andres.rios@sonrie.demo` | Doctor (Dr. Ríos) | Su agenda por defecto, expediente, planes. No registra pagos. |
| `recepcion@sonrie.demo` | Recepción | Agenda, pacientes, cobros y WhatsApp. **No ve** odontograma, notas ni archivos. |

## Pantallas

| Sección | Pantallas y funciones |
|---|---|
| Acceso | Inicio de sesión con validación y accesos de demostración |
| Agenda | Agenda del día con tira de fechas, filtro por doctor o sillón, resumen de confirmaciones, tarjetas por estado. Hoja de detalle con confirmar, marcar llegada, iniciar y terminar consulta, reenviar recordatorio, reagendar, cancelar con motivo, no asistió, llamar, WhatsApp e historial |
| Nueva cita | Paciente (buscar o dar de alta), tratamiento, doctor, sillón, duración, fecha y **horarios disponibles calculados en vivo**; confirmación por WhatsApp; modo reagendar |
| Pacientes | Búsqueda por nombre, teléfono o expediente (sin acentos), filtros (con saldo, alertas, prospectos, sin WhatsApp), alta y edición con alertas médicas, responsable para menores, aviso de teléfono duplicado y consentimientos |
| Ficha del paciente | Pestañas **Resumen**, **Odontograma**, **Notas**, **Plan**, **Pagos** y **Archivos**, con alerta médica siempre visible |
| Odontograma | Editor FDI (permanente y temporal) con cinco superficies tocables por pieza; mesial y distal se calculan según el cuadrante. Incluye 12 hallazgos, estados existente/planificado/realizado y "Agregar tratamiento al plan" |
| Notas de evolución | Formato SOAP con plantillas, borrador o firma (inmutable al firmar) y adendas |
| Plan de tratamiento | Fases y partidas. "Registrar sesión" genera el cargo, descuenta materiales (FEFO), calcula la comisión, avanza el plan y envía indicaciones por WhatsApp. También: aceptar, enviar presupuesto y agregar tratamientos |
| Pagos | Estado de cuenta; registro de pago con métodos, cambio en efectivo, referencia y recibo por WhatsApp |
| Archivos | Cámara y galería, cuadrícula y visor con zoom |
| Inventario | Alertas (bajo mínimo y caducidad), filtros por categoría, nivel de existencia. **Nuevo material** con código de barras, existencia inicial, lote y caducidad. Detalle con lotes, kárdex, entrada (con lote nuevo), consumo, merma, ajuste y edición |
| Código de barras | **Escáner con la cámara** (EAN-13, EAN-8, UPC, Code 128, Code 39, QR, DataMatrix) desde el inventario o el formulario. Si el material existe, muestra acciones rápidas (entrada o consumo); si no, ofrece darlo de alta con el código ya capturado. Funciona también con **lectores USB o Bluetooth**: el código se "teclea" en el buscador y se resuelve al presionar Enter |
| Más | Perfil, indicadores del día, canal de avisos del doctor, permisos del rol, notificaciones y cierre de sesión |
| Notificaciones | Avisos en la barra del teléfono: cita nueva, **confirmación por WhatsApp**, cancelación e inventario bajo. Al tocarlos se abre la pantalla correspondiente. En **Más** hay un botón de prueba y el interruptor **Simular respuestas de pacientes**: en modo demostración, 8 s después de agendar o reenviar un recordatorio, el paciente "confirma" por WhatsApp y llega la notificación |
| WhatsApp | Bandeja de conversaciones con indicador de ventana de 24 h y modo bot o recepción. Conversación con burbujas, botones de plantilla, tomar o devolver al bot y responder (solo con la ventana abierta) |

El escáner con cámara funciona en Android e iOS; en Windows muestra la opción de escribir el código o usar un lector USB.

En tabletas de 900 px o más, la barra inferior se convierte en un riel lateral y el odontograma se muestra en dos filas de 16 piezas.

## Estructura

```
lib/
├── main.dart                     App, tema y localización es-MX
├── core/
│   ├── router/app_router.dart    go_router: login, 4 pestañas con pila propia, pantallas completas
│   ├── theme/app_theme.dart      Colores y estilos de los mockups
│   ├── utils/                    Formatos (fechas, moneda, teléfono), ids, llamar/WhatsApp
│   └── widgets/comunes.dart      Tarjeta, etiquetas de estado, selector, banners, diálogos
├── data/
│   ├── models/                   Catálogo, paciente, cita, expediente, cobros, inventario, mensajes
│   └── demo/datos_demo.dart      Datos de demostración relativos a hoy
├── state/                        Riverpod: sesión, catálogos, pacientes, citas, expediente,
│                                 cobros, inventario, mensajes y TratamientosService
└── features/                     auth · shell · agenda · pacientes (+ tabs) · expediente
                                  · cobros · inventario · mas
test/
├── logica_test.dart              Reglas de negocio (disponibilidad, traslapes, sesiones, FEFO…)
└── app_test.dart                 Login → agenda → pacientes → ficha
```

## Conectar la API

Cada provider de `lib/state/` indica en su comentario el endpoint de la API que lo reemplaza. El cambio recomendado:

1. Agregar `dio` y crear `lib/data/api/` con un cliente que agregue el JWT y renueve el token.
2. Cambiar cada `Notifier` por un `AsyncNotifier` cuyo `build()` llame a la API (por ejemplo `GET /citas?desde&hasta`). Las acciones (`crear`, `cambiarEstado`…) harían `POST` y luego actualizarían el estado.
3. Quitar `datosDemoProvider` y `lib/data/demo/`.
4. Escuchar `WS /ws/agenda` para que las confirmaciones de WhatsApp aparezcan en vivo.

La validación definitiva (traslapes, transiciones, aislamiento por consultorio) vive en la base de datos y la API. La de la app es para dar respuesta inmediata al usuario.

## Verificación realizada

- **Análisis estático:** `dart analyze` sobre `lib/` y `test/` contra Flutter 3.47.9 y estas versiones de paquetes: flutter_riverpod 2.6.1, go_router 14.8.1, url_launcher 6.3.2, image_picker 1.1.2, mobile_scanner 7.5.0 y flutter_local_notifications 22.3.3. Con las reglas de `flutter_lints` da **0 problemas**.
- **Lógica de negocio ejecutada:** 58 verificaciones de la capa de estado corrieron en la VM de Dart y todas pasaron. El mismo conjunto, reducido, está en `test/logica_test.dart`.
- **No se ha ejecutado en un emulador ni en un dispositivo.** El paso 3 (`flutter run` y `flutter test`) es la primera prueba visual.
