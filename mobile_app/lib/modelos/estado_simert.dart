/// Estados oficiales de fiscalización del SIMERT (RF-04).
enum EstadoSimert {
  activo('ACTIVO', 'Sesión vigente'),
  enGracia('EN_GRACIA', 'Dentro de los 15 min de gracia'),
  vencido('VENCIDO', 'Tiempo agotado: infracción'),
  sinSesion('SIN_SESION', 'Sin sesión activa');

  const EstadoSimert(this.etiqueta, this.descripcion);

  /// Etiqueta visible tal como la usa la Ordenanza 050-2022.
  final String etiqueta;

  /// Texto de apoyo para el controlador municipal.
  final String descripcion;
}
