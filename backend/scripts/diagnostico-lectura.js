"use strict";

// Solo consultas de lectura; no imprime servidores, usuarios ni mensajes del controlador.
const { obtenerConexionSucursal, obtenerSucursal, sql } = require("../src/conexion");
const bases = { "071": "KFC_Local", "072": "KFC_Azure", "073": "KFC_AWS" };

Promise.all(Object.keys(bases).map(async (codigo) => {
  let pool;
  try {
    pool = await obtenerConexionSucursal(codigo);
    const r = await pool.request()
      .input("sucursal", sql.VarChar(3), codigo)
      .input("kiosco", sql.VarChar(64), obtenerSucursal(codigo).kiosco)
      .query(`SELECT DB_NAME() AS base,
        (SELECT COUNT(*) FROM kfc.kiosco WHERE sucursal=@sucursal AND codigo=@kiosco AND activo=1) AS kioscos,
        (SELECT COUNT(*) FROM kfc.v_menu WHERE sucursal=@sucursal) AS filas_menu,
        (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('kfc')) AS tablas,
        (SELECT COUNT(*) FROM sys.views WHERE schema_id=SCHEMA_ID('kfc')) AS vistas,
        (SELECT COUNT(*) FROM sys.procedures WHERE schema_id=SCHEMA_ID('kfc')) AS procedimientos`);
    const fila = r.recordset[0];
    if (fila.base !== bases[codigo]) {
      console.log(`${codigo}: conexion realizada, pero el nombre de base no coincide con el esperado.`);
    } else {
      console.log(`${codigo}: lectura realizada; kioscos activos=${fila.kioscos}; filas de menu=${fila.filas_menu}; objetos visibles: ${fila.tablas} tablas, ${fila.vistas} vistas, ${fila.procedimientos} procedimientos.`);
    }
  } catch (error) {
    const codigoError = /^[A-Z0-9_]+$/i.test(error.code || "") ? error.code : "SIN_CODIGO";
    console.log(`${codigo}: lectura no disponible; codigo=${codigoError}.`);
  } finally {
    if (pool) await pool.close();
  }
})).catch(() => { console.error("No se pudo completar el diagnostico."); process.exitCode = 1; });
