"use strict";

// Administración global (disponible en las tres instalaciones, con una cuenta ADMIN_GLOBAL de la base de la instalación).
// No usa transacciones entre bases: cada sucursal se consulta o modifica por separado y la respuesta
// indica el resultado de cada una. Si una sucursal no responde, las demás siguen funcionando.

const express = require("express");
const { randomUUID } = require("node:crypto");
const { obtenerConexionSucursal, obtenerSucursal, obtenerConexion, sql } = require("./conexion");
const ops = require("./operaciones");

const SUCURSALES = ["071", "072", "073"];
const uuidValido = (s) => typeof s === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s);
const seleccionValida = (v) => Array.isArray(v) && v.length > 0 && v.length <= 3 && new Set(v).size === v.length && v.every((c) => SUCURSALES.includes(c));

// Motivo breve y sin datos sensibles para mostrar al administrador.
function motivoDeFallo(error) {
  if (ops.ERRORES[error.number]) return ops.ERRORES[error.number][1];
  if (["ETIMEOUT", "ESOCKET", "ELOGIN", "ECONNREFUSED", "ENOTFOUND", "KFC_CONFIG", "ETIMEDOUT"].includes(error.code)) return "Sin conexión con la sucursal.";
  if (error.number === 2812) return "Falta instalar el inventario o las promociones en esa base.";
  if (error.number === 208) return "Falta instalar el inventario o las promociones en esa base.";
  return "No se pudo completar la operación en esa sucursal.";
}

async function enSucursal(codigo, accion) {
  const { driver: T } = obtenerSucursal(codigo);
  const pool = await obtenerConexionSucursal(codigo);
  return accion(pool, T);
}

// Ejecuta la acción en cada sucursal en paralelo. Nunca lanza: devuelve [{ sucursal, ok, datos | error }].
async function porSucursal(codigos, accion) {
  return Promise.all(codigos.map(async (codigo) => {
    try { return { sucursal: codigo, ok: true, datos: await enSucursal(codigo, (pool, T) => accion(pool, T, codigo)) }; }
    catch (error) { return { sucursal: codigo, ok: false, error: motivoDeFallo(error) }; }
  }));
}

async function registrar(cuenta, accion, resultados, sku, detalle) {
  try {
    const pool = await obtenerConexion();
    for (const r of resultados) {
      await pool.request().input("cuenta", sql.UniqueIdentifier, cuenta).input("accion", sql.VarChar(40), accion)
        .input("sucursal", sql.VarChar(3), r.sucursal).input("sku", sql.VarChar(64), sku ?? null)
        .input("resultado", sql.VarChar(10), r.ok ? "OK" : "ERROR")
        .input("detalle", sql.NVarChar(500), (r.ok ? detalle : `${detalle} · ${r.error}`).slice(0, 500))
        .query("INSERT kfc.registro_global(cuenta,accion,sucursal,sku,resultado,detalle) VALUES(@cuenta,@accion,@sucursal,@sku,@resultado,@detalle)");
    }
  } catch { console.error("No se pudo escribir la bitácora global."); }
}

module.exports = ({ sesion, actualizada, rol }) => {
  const router = express.Router();
  const global = [sesion, actualizada, rol("ADMIN_GLOBAL")];

  router.get("/global/sucursales", ...global, async (_req, res) => {
    const r = await porSucursal(SUCURSALES, async (pool, T, codigo) => {
      const k = await pool.request().input("s", T.VarChar(3), codigo).query("SELECT COUNT(*) AS n FROM kfc.kiosco WHERE sucursal=@s AND activo=1");
      return { kioscosActivos: k.recordset[0].n };
    });
    res.json(r.map((x) => ({ sucursal: x.sucursal, conectada: x.ok, kioscosActivos: x.ok ? x.datos.kioscosActivos : null, error: x.error })));
  });

  router.get("/global/resumen", ...global, async (_req, res) => {
    const r = await porSucursal(SUCURSALES, async (pool, T, codigo) => {
      const q = await pool.request().input("s", T.VarChar(3), codigo).query(`
        DECLARE @hoy date=CONVERT(date,SWITCHOFFSET(SYSDATETIMEOFFSET(),'-05:00'));
        DECLARE @ini7 datetimeoffset(0)=TODATETIMEOFFSET(CONVERT(datetime2(0),DATEADD(day,-6,@hoy)),'-05:00');
        DECLARE @iniHoy datetimeoffset(0)=TODATETIMEOFFSET(CONVERT(datetime2(0),@hoy),'-05:00');
        DECLARE @fin datetimeoffset(0)=TODATETIMEOFFSET(CONVERT(datetime2(0),DATEADD(day,1,@hoy)),'-05:00');
        SELECT
          COALESCE(SUM(CASE WHEN p.estado IN ('PAGADO','ENTREGADO') AND p.creado>=@iniHoy THEN v.total_cobrado END),0) AS ventas_hoy,
          COALESCE(SUM(CASE WHEN p.estado IN ('PAGADO','ENTREGADO') THEN v.total_cobrado END),0) AS ventas_7_dias,
          COALESCE(SUM(CASE WHEN p.creado>=@iniHoy THEN 1 ELSE 0 END),0) AS pedidos_hoy,
          COALESCE(SUM(CASE WHEN p.estado IN ('PAGADO','ENTREGADO') THEN 1 ELSE 0 END),0) AS cobrados_7_dias
        FROM kfc.pedido p JOIN kfc.v_total v ON v.pedido=p.id
        WHERE p.sucursal=@s AND p.creado>=@ini7 AND p.creado<@fin;
        SELECT COUNT(*) AS bajos FROM kfc.inventario WHERE sucursal=@s AND existencias<=minimo;
        SELECT COUNT(*) AS agotados FROM kfc.inventario WHERE sucursal=@s AND existencias=0;`);
      const f = q.recordsets[0][0];
      return {
        ventasHoy: Number(f.ventas_hoy), ventas7Dias: Number(f.ventas_7_dias), pedidosHoy: Number(f.pedidos_hoy),
        cobrados7Dias: Number(f.cobrados_7_dias), stockBajo: q.recordsets[1][0].bajos, agotados: q.recordsets[2][0].agotados,
      };
    });
    res.json(r.map((x) => ({ sucursal: x.sucursal, conectada: x.ok, ...(x.ok ? x.datos : { error: x.error }) })));
  });

  // Catálogo comparado: precio, disponibilidad y existencias de cada producto en cada sucursal.
  router.get("/global/catalogo", ...global, async (_req, res) => {
    const r = await porSucursal(SUCURSALES, (pool, T, codigo) => ops.listarInventario(pool, T, codigo));
    const productos = new Map();
    for (const x of r.filter((y) => y.ok)) for (const p of x.datos) {
      if (!productos.has(p.sku)) productos.set(p.sku, { sku: p.sku, nombre: p.nombre, sucursales: {} });
      productos.get(p.sku).sucursales[x.sucursal] = { pvp: p.pvp, disponible: p.disponible, controlado: p.controlado, existencias: p.existencias, minimo: p.minimo };
    }
    res.json({
      estado: r.map((x) => ({ sucursal: x.sucursal, conectada: x.ok, error: x.error })),
      productos: [...productos.values()].sort((a, b) => a.nombre.localeCompare(b.nombre, "es")),
    });
  });

  router.post("/global/precios", ...global, async (req, res) => {
    const { sku, precio, sucursales } = req.body || {};
    if (!ops.codigoValido(sku) || typeof precio !== "number" || !Number.isFinite(precio) || precio <= 0 || precio > 999999 ||
      Math.abs(Math.round(precio * 100) - precio * 100) > 1e-7 || !seleccionValida(sucursales))
      return res.status(400).json({ error: "Revisa el producto, el precio y las sucursales elegidas." });
    const r = await porSucursal(sucursales, (pool, T, codigo) => ops.fijarPrecio(pool, T, { sucursal: codigo, sku, precio }));
    await registrar(req.personal.id, "PRECIO", r, sku, `Precio fijado en ${precio.toFixed(2)}`);
    res.json({ resultados: r.map((x) => ({ sucursal: x.sucursal, ok: x.ok, error: x.error })) });
  });

  router.post("/global/inventario", ...global, async (req, res) => {
    const { sku, tipo, cantidad, minimo, motivo, sucursales } = req.body || {};
    if (!ops.validarAjuste({ sku, tipo, cantidad, minimo, motivo }) || !seleccionValida(sucursales))
      return res.status(400).json({ error: "Revisa el producto, la cantidad y las sucursales elegidas." });
    const r = await porSucursal(sucursales, (pool, T, codigo) =>
      ops.ajustarInventario(pool, T, { sucursal: codigo, sku, tipo, cantidad, minimo, motivo, cuenta: req.personal.id }));
    await registrar(req.personal.id, `INVENTARIO_${tipo}`, r, sku, `${tipo === "ENTRADA" ? "Entrada de" : "Existencias fijadas en"} ${cantidad}`);
    res.json({ resultados: r.map((x) => ({ sucursal: x.sucursal, ok: x.ok, existencias: x.ok ? x.datos : undefined, error: x.error })) });
  });

  router.get("/global/promociones", ...global, async (_req, res) => {
    const r = await porSucursal(SUCURSALES, (pool, T, codigo) => ops.listarPromociones(pool, T, codigo));
    const mapa = new Map();
    for (const x of r.filter((y) => y.ok)) for (const p of x.datos) {
      if (!mapa.has(p.id)) mapa.set(p.id, { ...p, sucursales: [], skus: [] });
      const m = mapa.get(p.id);
      m.sucursales.push({ sucursal: x.sucursal, activa: p.activa, vigente: p.vigente });
      m.skus = [...new Set([...m.skus, ...p.skus])];
    }
    res.json({
      estado: r.map((x) => ({ sucursal: x.sucursal, conectada: x.ok, error: x.error })),
      promociones: [...mapa.values()].sort((a, b) => String(b.inicio).localeCompare(String(a.inicio))),
    });
  });

  router.post("/global/promociones", ...global, async (req, res) => {
    const { nombre, porcentaje, inicio, fin, skus, sucursales } = req.body || {};
    if (!ops.validarPromocion({ nombre, porcentaje, inicio, fin, skus }) || !seleccionValida(sucursales))
      return res.status(400).json({ error: "Revisa el nombre, el porcentaje (1 a 90), las fechas, los productos y las sucursales." });
    const id = uuidValido(req.body.id) ? req.body.id : randomUUID();
    const r = await porSucursal(sucursales, (pool, T, codigo) => ops.crearPromocion(pool, T, { id, sucursal: codigo, nombre, porcentaje, inicio, fin, skus }));
    await registrar(req.personal.id, "PROMOCION_CREAR", r, null, `${nombre.trim()} · ${porcentaje}% · ${skus.join(",")}`.slice(0, 480));
    res.status(r.some((x) => x.ok) ? 201 : 502).json({ id, resultados: r.map((x) => ({ sucursal: x.sucursal, ok: x.ok, productos: x.ok ? x.datos : undefined, error: x.error })) });
  });

  router.post("/global/promociones/:id/estado", ...global, async (req, res) => {
    const { activa, sucursales } = req.body || {};
    if (!uuidValido(req.params.id) || typeof activa !== "boolean" || !seleccionValida(sucursales)) return res.status(400).json({ error: "Datos inválidos." });
    const r = await porSucursal(sucursales, (pool, T, codigo) => ops.cambiarEstadoPromocion(pool, T, { id: req.params.id, sucursal: codigo, activa }));
    await registrar(req.personal.id, activa ? "PROMOCION_ACTIVAR" : "PROMOCION_DESACTIVAR", r, null, req.params.id);
    res.json({ resultados: r.map((x) => ({ sucursal: x.sucursal, ok: x.ok, error: x.error })) });
  });

  router.get("/global/registro", ...global, async (_req, res, next) => {
    try {
      const pool = await obtenerConexion();
      const r = await pool.request().query(`SELECT TOP (50) g.creado,g.accion,g.sucursal,g.sku,g.resultado,g.detalle,c.nombre AS cuenta
        FROM kfc.registro_global g JOIN kfc.cuenta_personal c ON c.id=g.cuenta ORDER BY g.creado DESC`);
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  return router;
};
module.exports.motivoDeFallo = motivoDeFallo;
