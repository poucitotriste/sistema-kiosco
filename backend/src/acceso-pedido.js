"use strict";

const { createHash } = require("node:crypto");
const { obtenerConexion, sql } = require("./conexion");

function tokenValido(token) {
  return typeof token === "string" && /^[a-f0-9]{64}$/.test(token);
}

function hashToken(token) {
  return createHash("sha256").update(token, "utf8").digest();
}

async function protegerPedido(req, res, next) {
  const token = req.get("X-Pedido-Token");
  if (!tokenValido(token)) return res.status(403).json({ error: "Se requiere la clave de recuperación del pedido." });
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(req.params.id)) {
    return res.status(400).json({ error: "Identificador de pedido inválido." });
  }
  try {
    const pool = await obtenerConexion();
    const r = await pool.request().input("pedido", sql.UniqueIdentifier, req.params.id)
      .input("hash", sql.Binary(32), hashToken(token))
      .query("SELECT 1 AS permitido FROM kfc.acceso_pedido WHERE pedido=@pedido AND token_hash=@hash");
    if (!r.recordset.length) return res.status(403).json({ error: "No se pudo autorizar el acceso al pedido." });
    next();
  } catch (error) {
    console.error("Acceso al pedido:", error.number || error.name);
    res.status(503).json({ error: "No se pudo verificar el acceso al pedido." });
  }
}

module.exports = { tokenValido, hashToken, protegerPedido };
