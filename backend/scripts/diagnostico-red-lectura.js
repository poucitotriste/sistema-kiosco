"use strict";
const { obtenerConexionSucursal, obtenerSucursal, sql } = require("../src/conexion");
const dns = require("node:dns");
const net = require("node:net");
const secretos = Object.entries(process.env)
  .filter(([k, v]) => /^(DB_|KIOSCO_|NODE_EXTRA_CA_CERTS)/i.test(k) && v && (v.length >= 3 || /CLAVE|PASSWORD|USUARIO/i.test(k)))
  .map(([, v]) => v).sort((a, b) => b.length - a.length);
function limpio(texto) {
  let s = String(texto || "");
  for (const secreto of secretos) s = s.split(secreto).join("[OCULTO]");
  return s.replace(/(password|pwd|clave)\s*[=:]\s*[^\s;,]+/gi, "$1=[OCULTO]");
}
async function comprobar(codigo) {
  let pool;
  try {
    pool = await obtenerConexionSucursal(codigo);
    const r = await pool.request().input("codigo", sql.VarChar(3), codigo).input("kiosco", sql.VarChar(64), obtenerSucursal(codigo).kiosco).query(`
      SELECT CASE WHEN DB_NAME()=@base THEN 1 ELSE 0 END AS base_correcta,
        (SELECT COUNT(*) FROM kfc.kiosco WHERE codigo=@kiosco AND sucursal=@codigo AND activo=1) AS kioscos,
        (SELECT COUNT(*) FROM kfc.v_menu WHERE sucursal=@codigo) AS filas` .replace("@base", "'" + ({"071":"KFC_Local","072":"KFC_Azure","073":"KFC_AWS"})[codigo] + "'"));
    console.log(`${codigo}: base_correcta=${r.recordset[0].base_correcta} kiosco_activo=${r.recordset[0].kioscos} filas_menu=${r.recordset[0].filas}`);
    const extras = await pool.request().query(`SELECT COUNT(*) AS total
      FROM kfc.producto_extra pe JOIN kfc.extra e ON e.codigo=pe.extra
      JOIN kfc.grupo_extra g ON g.codigo=e.grupo WHERE e.activo=1`);
    const metodos = await pool.request().query("SELECT COUNT(*) AS total FROM kfc.metodo_pago WHERE activo=1");
    console.log(`${codigo}: relaciones_extra_activas=${extras.recordset[0].total} metodos_activos=${metodos.recordset[0].total}`);
  } catch(e) {
    console.log(`${codigo}: codigo=${limpio(e.code)} mensaje=${limpio(e.message)}`);
    for (const detalle of [e.originalError, e.cause, e.originalError?.cause]) {
      if (detalle) console.log(`${codigo}: causa codigo=${limpio(detalle.code)} mensaje=${limpio(detalle.message)}`);
    }
  } finally { if (pool) await pool.close(); }
}
console.log(`073: kiosco_configurado_correcto=${obtenerSucursal("073").kiosco === "K073KIOSK01"}; base_configurada_correcta=${(process.env.DB_AWS_NOMBRE?.trim() || "KFC_AWS") === "KFC_AWS"}`);
for (const prefijo of ["AZURE", "AWS"]) {
  const host = process.env[`DB_${prefijo}_SERVIDOR`]?.trim();
  const puerto = Number(process.env[`DB_${prefijo}_PUERTO`] || 1433);
  if (!host) continue;
  dns.lookup(host, (error) => console.log(`${prefijo}: DNS=${error ? limpio(error.code) : "OK"}`));
  const socket = net.connect({ host, port: puerto });
  socket.setTimeout(5000);
  socket.once("connect", () => { console.log(`${prefijo}: TCP=OK`); socket.destroy(); });
  socket.once("timeout", () => { console.log(`${prefijo}: TCP=TIMEOUT`); socket.destroy(); });
  socket.once("error", (error) => console.log(`${prefijo}: TCP=${limpio(error.code)}`));
}
Promise.all(["071", "072", "073"].map(comprobar));
