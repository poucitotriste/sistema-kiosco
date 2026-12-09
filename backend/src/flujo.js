"use strict";

const { Router, json } = require("express");
const validar = require("./validaciones");
const puntosRed = require("./puntos-red");
const { obtenerConexion, sql, kioscoActivo } = require("./conexion");

const router = Router();
const kiosco = kioscoActivo;
const uuid =
  /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

router.use("/api/pedidos/:id", (req, res, next) => {
  if (!uuid.test(req.params.id))
    return res.status(400).json({ error: "Identificador de pedido inválido." });
  next();
});

function solicitud(pool, id) {
  return pool
    .request()
    .input("pedido", sql.UniqueIdentifier, id)
    .input("kiosco", sql.VarChar(64), kiosco);
}

router.get("/api/pedidos/:id", async (req, res, next) => {
  try {
    const pool = await obtenerConexion();
    const {
      recordsets: [cabecera, lineas, extras, receptor, documentos, pagos],
    } = await solicitud(pool, req.params.id).execute("kfc.consultar_pedido");
    const pedido = cabecera[0];
    const { socio, ...pedidoPublico } = pedido;
    const documentoPublico = documentos[0] && (({ nombre_cliente, documento, ...resto }) => resto)(documentos[0]);
    const importe = (valor) => Number(valor);
    res.json({
      ...pedidoPublico,
      subtotal: importe(pedido.subtotal),
      iva: importe(pedido.iva),
      donacion: importe(pedido.donacion),
      total: importe(pedido.total),
      lineas: lineas.map((l) => ({
        ...l,
        pvp_unitario: importe(l.pvp_unitario),
        base: importe(l.base),
        iva: importe(l.iva),
        total_linea: importe(l.total_linea),
        extras: extras.filter(
          (e) => e.detalle.toLowerCase() === l.id.toLowerCase(),
        ),
      })),
      receptor: receptor[0] ? { tipo: receptor[0].tipo } : null,
      documentos: documentoPublico || null,
      pagos: pagos.map(({ metodo, estado, monto, fecha }) => ({ metodo, estado, monto, fecha })),
    });
  } catch (error) {
    next(error);
  }
});

router.post(
  "/api/pedidos/:id/pago",
  json({ limit: "4kb" }),
  async (req, res, next) => {
    const { solicitud: id, metodo, resultado, tipoTarjeta } = req.body || {};
    if (
      !uuid.test(id) ||
      !["TARJETA", "DEUNA", "EFECTIVO"].includes(metodo) ||
      !["APROBADO", "RECHAZADO"].includes(resultado) ||
      (metodo === "TARJETA" && !["DEBITO", "CREDITO"].includes(tipoTarjeta))
    ) {
      return res
        .status(400)
        .json({ error: "Revisa los datos del pago de prueba." });
    }
    try {
      const pool = await obtenerConexion();
      const { recordset } = await solicitud(pool, req.params.id)
        .input("solicitud", sql.UniqueIdentifier, id)
        .input("metodo", sql.VarChar(64), metodo)
        .input("resultado", sql.VarChar(30), resultado)
        .input("tipo_tarjeta", sql.VarChar(30), tipoTarjeta ?? null)
        .execute("kfc.pagar_simulacion");
      res.json(recordset[0]);
    } catch (error) {
      next(error);
    }
  },
);

router.post(
  "/api/pedidos/:id/puntos",
  json({ limit: "4kb" }),
  async (req, res, next) => {
    const socio = req.body?.socio;
    if (typeof socio !== "string" || !validar.movilValido(socio)) {
      return res.status(400).json({
        error: "Escribe un celular de 10 dígitos que empiece con 09.",
      });
    }
    try {
      const pool = await obtenerConexion();
      const celular = validar.normalizarTelefono(socio);
      const { recordset } = await solicitud(pool, req.params.id)
        .input("socio", sql.NVarChar(255), celular)
        .execute("kfc.puntos_simulacion");
      // Los puntos son del socio, no de la sucursal: se comparten con las demás y el saldo incluye lo acumulado en cualquiera.
      const red = await puntosRed.sincronizar(celular).catch(() => ({ ok: [], fallidas: puntosRed.SUCURSALES }));
      let saldo = recordset[0].saldo;
      if (red.ok.length) {
        const r = await pool.request().input("c", sql.NVarChar(255), celular).query("SELECT saldo FROM kfc.socio WHERE celular=@c");
        saldo = r.recordset[0]?.saldo ?? saldo;
      }
      res.json({ ...recordset[0], saldo, sincronizadas: red.ok, pendientes: red.fallidas });
    } catch (error) {
      next(error);
    }
  },
);

router.post("/api/pedidos/:id/cancelar", async (req, res, next) => {
  try {
    const pool = await obtenerConexion();
    await solicitud(pool, req.params.id).execute("kfc.cancelar_kiosco");
    res.json({ estado: "CANCELADO" });
  } catch (error) {
    next(error);
  }
});

router.use((error, _req, res, _next) => {
  console.error("Flujo del kiosco:", error.message);
  if (error.type === "entity.parse.failed")
    return res
      .status(400)
      .json({ error: "El formato de la solicitud es inválido." });
  if (error.type === "entity.too.large")
    return res.status(413).json({ error: "La solicitud es demasiado grande." });
  if (error.number === 51501)
    return res
      .status(404)
      .json({ error: "No se encontró el pedido en este kiosco." });
  if (error.number === 51801)
    return res.status(409).json({
      error: "Un producto se agotó mientras pagabas. Cancela el pedido y vuelve a elegir.",
    });
  if (error.number === 2812)
    return res.status(503).json({
      error:
        "Falta un procedimiento requerido en la base de esta instalación.",
    });
  if (error.number >= 51100 && error.number <= 51699)
    return res.status(409).json({
      error:
        "El pedido cambió de estado o la solicitud ya se usó. Recupera el pedido para continuar.",
    });
  res.status(503).json({
    error: "No se pudo confirmar la operación. Recupera el pedido y reintenta.",
  });
});

module.exports = router;
