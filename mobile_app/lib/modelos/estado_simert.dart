/// Estados oficiales de fiscalización del SIMERT (`EstadoFiscal`, RF-04).
enum EstadoSimert {
  activo('ACTIVO', 'Sesión vigente'),
  enGracia('EN_GRACIA', 'Dentro de los 15 min de gracia'),
  vencido('VENCIDO', 'Tiempo agotado: infracción'),
  sinSesion('SIN_SESION', 'Sin sesión activa');

  const EstadoSimert(this.etiqueta, this.descripcion);

  /// Código del contrato y etiqueta visible (Ordenanza 050-2022).
  final String etiqueta;

  /// Texto de apoyo para el controlador municipal.
  final String descripcion;

  static EstadoSimert desdeCodigo(String codigo) =>
      EstadoSimert.values.firstWhere((e) => e.etiqueta == codigo);
}
