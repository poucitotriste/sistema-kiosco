"use strict";

// La cuenta del administrador global es una sola cuenta lógica con el mismo usuario y la misma clave en las
// tres bases, para poder entrar por la instalación de cualquier sucursal. Cuando cambia su nombre o su clave,
// el cambio se copia a las otras bases. Si alguna no responde, se informa y esa base conserva la clave anterior
// hasta que se repita el cambio.

const { obtenerConexionSucursal, obtenerSucursal, sucursalActiva } = require("./conexion");

const SUCURSALES = ["071", "072", "073"];

// Copia nombre y clave de la cuenta ADMIN_GLOBAL `usuario` a las demás sucursales y cierra sus sesiones allí.
// Devuelve la lista de sucursales donde no se pudo aplicar.
async function sincronizarClaveGlobal(usuario, nombre, hash) {
  const fallidas = [];
  await Promise.all(SUCURSALES.filter((c) => c !== sucursalActiva).map(async (codigo) => {
    try {
      const { driver: T } = obtenerSucursal(codigo);
      const pool = await obtenerConexionSucursal(codigo);
      const r = await pool.request().input("usuario", T.VarChar(64), usuario).input("nombre", T.NVarChar(255), nombre)
        .input("hash", T.VarChar(255), hash).query(`
          SET XACT_ABORT ON; BEGIN TRANSACTION;
          DECLARE @id uniqueidentifier=(SELECT id FROM kfc.cuenta_personal WHERE usuario=@usuario AND rol='ADMIN_GLOBAL');
          IF @id IS NULL THROW 51724,'Cuenta global inexistente.',1;
          UPDATE kfc.cuenta_personal SET nombre=@nombre,clave_hash=@hash,actualizacion_pendiente=0,intentos=0,bloqueada_hasta=NULL WHERE id=@id;
          DELETE FROM kfc.sesion_personal WHERE cuenta=@id;
          COMMIT;`);
      void r;
    } catch { fallidas.push(codigo); }
  }));
  return fallidas.sort();
}

const avisoSincronizacion = (fallidas) => fallidas.length
  ? ` No se pudo copiar el cambio a la sucursal ${fallidas.join(", ")}: allí sigue la contraseña anterior. Repite el cambio cuando esté disponible.`
  : "";

module.exports = { sincronizarClaveGlobal, avisoSincronizacion };
