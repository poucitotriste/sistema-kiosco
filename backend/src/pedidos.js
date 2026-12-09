"use strict";

const { Router, json } = require("express");
const validar = require("./validaciones");
const { obtenerConexion, sql, kioscoActivo } = require("./conexion.js");
const { tokenValido, hashToken } = require("./acceso-pedido.js");

const router = Router();
const kiosco = kioscoActivo;

function pedidoValido(body) {
  const { id, modalidad, productos } = body ?? {};
  const uuidV4 =
    /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  return (
    body && typeof body === "object" && !Array.isArray(body) &&
    Object.keys(body).every((campo) => ["id", "modalidad", "productos", "socio"].includes(campo)) &&
    typeof id === "string" &&
    uuidV4.test(id) &&
    ["LOCAL", "LLEVAR"].includes(modalidad) &&
    Array.isArray(productos) &&
    productos.length > 0 &&
    productos.length <= 100 &&
    productos.every(
      (p) =>
        p &&
        typeof p === "object" &&
        !Array.isArray(p) &&
        Object.keys(p).every((campo) => ["sku", "cantidad", "extras"].includes(campo)) &&
        typeof p.sku === "string" &&
        /^[A-Z0-9_-]{1,64}$/.test(p.sku) &&
        Number.isInteger(p.cantidad) &&
        p.cantidad >= 1 &&
        p.cantidad <= 999,
    ) &&
    productos.every(
      (p) =>
        p.extras === undefined ||
        (p.extras &&
          typeof p.extras === "object" &&
          !Array.isArray(p.extras) &&
          Object.keys(p.extras).length <= 20 &&
          Object.entries(p.extras).every(
            ([codigo, cantidad]) =>
              /^[A-Z0-9_-]{1,64}$/.test(codigo) &&
              Number.isInteger(cantidad) &&
              cantidad >= 1 &&
              cantidad <= 99,
          )),
    ) &&
    (body.socio === undefined ||
      body.socio === null ||
      (typeof body.socio === "string" && validar.movilValido(body.socio)))
  );
}

router.post("/api/pedidos", json({ limit: "16kb" }), async (req, res) => {
  const token = req.get("X-Pedido-Token");
  if (!pedidoValido(req.body) || !tokenValido(token)) {
    return res.status(400).json({
      error: "Revisa la modalidad, los productos y las cantidades del pedido.",
    });
  }

  const { id, modalidad, productos } = req.body;
  const lineas = productos.map(({ sku, cantidad, extras }) => ({
    sku,
    cantidad,
    extras: extras ?? {},
  }));
  let transaccion;
  try {
    const pool = await obtenerConexion();
    transaccion = new sql.Transaction(pool);
    await transaccion.begin();
    const permiso = await new sql.Request(transaccion)
      .input("pedido", sql.UniqueIdentifier, id)
      .input("hash", sql.Binary(32), hashToken(token))
      .query(`SELECT CASE WHEN EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido)
        THEN CASE WHEN EXISTS(SELECT 1 FROM kfc.acceso_pedido WHERE pedido=@pedido AND token_hash=@hash) THEN 1 ELSE 0 END
        ELSE 2 END AS permiso`);
    if (permiso.recordset[0].permiso === 0) {
      await transaccion.rollback();
      return res.status(403).json({ error: "No se pudo autorizar el acceso al pedido." });
    }
    const {
      recordset: [guardado],
    } = await new sql.Request(transaccion)
      .input("pedido", sql.UniqueIdentifier, id)
      .input("kiosco", sql.VarChar(64), kiosco)
      .input("modalidad", sql.VarChar(30), modalidad)
      .input("lista", sql.NVarChar(sql.MAX), JSON.stringify(lineas))
      .input("socio", sql.NVarChar(255), req.body.socio ? validar.normalizarTelefono(req.body.socio) : null)
      .execute("kfc.guardar_carrito");

    if (permiso.recordset[0].permiso === 2) {
      await new sql.Request(transaccion).input("pedido", sql.UniqueIdentifier, id)
        .input("hash", sql.Binary(32), hashToken(token))
        .query("INSERT kfc.acceso_pedido(pedido,token_hash) VALUES(@pedido,@hash)");
    }
    await transaccion.commit();

    return res.status(200).json({
      id: guardado.id,
      kiosco,
      estado: guardado.estado,
      modalidad,
      unidades: Number(guardado.unidades),
      subtotal: Number(guardado.subtotal),
      iva: Number(guardado.iva),
      total: Number(guardado.total),
    });
  } catch (error) {
    if (transaccion) await transaccion.rollback().catch(() => {});
    if ([51102, 51401].includes(error.number)) {
      return res.status(409).json({
        error: "El identificador ya pertenece a un pedido con otros datos.",
      });
    }
    if ([51105, 51106].includes(error.number)) {
      return res.status(422).json({
        error:
          "Un producto o extra no está disponible o no es compatible. Actualiza el menú y vuelve a armar el pedido.",
      });
    }
    if (error.number === 2812)
      return res.status(503).json({
        error:
          "Falta un procedimiento requerido en la base de esta instalación.",
      });
    console.error("POST /api/pedidos:", error.message);
    return res.status(503).json({
      error:
        "No se pudo confirmar el guardado. Pulsa Reintentar para consultar el mismo pedido.",
    });
  }
});

function datosFacturacion(body) {
  if (!body || !["CONSUMIDOR_FINAL", "CEDULA", "RUC"].includes(body.tipo))
    return null;
  const donacion = body.donacion ?? 0;
  if (typeof donacion !== "number" || ![0, 0.5, 1, 1.5, 2].includes(donacion))
    return null;
  if (body.tipo === "CONSUMIDOR_FINAL") return { donacion };
  const resultado = { donacion, tipo: body.tipo };
  const campos = {
    documento: 13,
    nombre: 255,
    direccion: 255,
    telefono: 16,
    email: 150,
  };
  for (const [campo, longitud] of Object.entries(campos)) {
    const valor = body[campo] ?? "";
    if (typeof valor !== "string" || valor.length > longitud) return null;
    resultado[campo] = valor.trim() || null;
  }
  if (!validar.documentoValido(resultado.tipo, resultado.documento) || !validar.nombreValido(resultado.nombre))
    return null;
  if (resultado.direccion && !validar.direccionValida(resultado.direccion)) return null;
  if (resultado.telefono) {
    if (!validar.telefonoValido(resultado.telefono)) return null;
    resultado.telefono = validar.normalizarTelefono(resultado.telefono);
  }
  if (resultado.email && !validar.emailValido(resultado.email)) return null;
  return resultado;
}

router.post(
  "/api/pedidos/:id/facturacion",
  json({ limit: "8kb" }),
  async (req, res) => {
    const datos = datosFacturacion(req.body);
    if (
      !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
        req.params.id,
      ) ||
      !datos
    ) {
      return res.status(400).json({
        error:
          "Revisa el documento, el nombre, los datos de contacto y el aporte.",
      });
    }

    try {
      const pool = await obtenerConexion();
      const {
        recordset: [confirmado],
      } = await pool
        .request()
        .input("pedido", sql.UniqueIdentifier, req.params.id)
        .input("kiosco", sql.VarChar(64), kiosco)
        .input("donacion", sql.Decimal(12, 2), datos.donacion)
        .input("documento", sql.VarChar(32), datos.documento ?? null)
        .input("tipo", sql.VarChar(30), datos.tipo ?? null)
        .input("nombre", sql.NVarChar(255), datos.nombre ?? null)
        .input("direccion", sql.NVarChar(255), datos.direccion ?? null)
        .input("telefono", sql.VarChar(32), datos.telefono ?? null)
        .input("email", sql.NVarChar(150), datos.email ?? null)
        .execute("kfc.confirmar_facturacion");
      return res.json({
        ...confirmado,
        total: Number(confirmado.total),
        donacion: Number(confirmado.donacion),
      });
    } catch (error) {
      if (error.number === 51501)
        return res
          .status(404)
          .json({ error: "El pedido no corresponde a este kiosco." });
      if ([51502, 51503].includes(error.number))
        return res.status(409).json({
          error:
            "El pedido ya avanzó o tiene otros datos de facturación confirmados.",
        });
      if (error.number === 51112 || error.number === 547)
        return res
          .status(400)
          .json({ error: "Revisa el formato de los datos de facturación." });
      console.error("POST facturación:", error.message);
      return res.status(503).json({
        error:
          "No se pudo confirmar la facturación. Reintenta con los mismos datos.",
      });
    }
  },
);

router.use((error, _req, res, next) => {
  if (error.type === "entity.parse.failed")
    return res
      .status(400)
      .json({ error: "El pedido debe enviarse como JSON válido." });
  if (error.type === "entity.too.large")
    return res
      .status(413)
      .json({ error: "El pedido supera el tamaño admitido." });
  return next(error);
});

module.exports = router;
