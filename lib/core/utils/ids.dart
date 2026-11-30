int _contador = 0;

/// Identificador local temporal. Con la API real, el servidor devuelve UUID.
String nuevoId([String prefijo = 'id']) {
  _contador++;
  return '$prefijo-${DateTime.now().microsecondsSinceEpoch}-$_contador';
}
