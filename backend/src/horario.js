"use strict";

// Las tres ubicaciones confirmadas estan en Ecuador continental.
// Para una sucursal futura en otra zona deben revisarse tambien los
// procedimientos y restricciones del contador de tickets en SQL Server.
const zonas = Object.freeze({
  "071": "America/Guayaquil",
  "072": "America/Guayaquil",
  "073": "America/Guayaquil",
});
function zonaDeSucursal(codigo) {
  if (!Object.hasOwn(zonas, codigo)) throw new Error("Sucursal sin zona horaria configurada.");
  return zonas[codigo];
}
module.exports = { zonaDeSucursal };
