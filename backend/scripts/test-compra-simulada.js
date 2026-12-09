"use strict";

// Crea dos pedidos de prueba y conserva sus registros para su inspeccion.
const assert = require("node:assert/strict");
const { randomUUID, randomBytes } = require("node:crypto");
const { obtenerConexion, sucursalActiva, kioscoActivo, sql } = require("../src/conexion");

if (!process.argv.includes("--confirmar-registros-de-prueba")) {
  console.error("Esta prueba crea un pedido pagado y otro cancelado. Use --confirmar-registros-de-prueba para ejecutarla.");
  process.exit(1);
}
const puerto = Number(process.env.API_PUERTO || 3000);
const baseUrl = `http://127.0.0.1:${puerto}`;
const idPago = randomUUID(), idCancelado = randomUUID(), token = randomBytes(32).toString("hex");
console.log(`Prueba ${sucursalActiva}: pedido a pagar=${idPago}; pedido a cancelar=${idCancelado}.`);

async function pedir(ruta, body, clave = token) {
  const res = await fetch(baseUrl + ruta, {
    method: body === undefined ? "GET" : "POST",
    headers: { "X-Pedido-Token": clave, ...(body !== undefined ? { "Content-Type": "application/json" } : {}) },
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
    signal: AbortSignal.timeout(25000),
  });
  const contenido = await res.json();
  if (!res.ok) throw new Error(`${ruta}: HTTP ${res.status}; ${contenido.error || "operacion fallida"}`);
  return contenido;
}

async function ejecutar() {
  let pool;
  try {
    const menu = await pedir("/api/menu");
    assert.equal(menu.sucursal, sucursalActiva);
    const producto = menu.categorias.flatMap((c) => c.productos).find((p) => p.sku === "CORONEL");
    assert.ok(producto?.extras.some((e) => e.codigo === "QUESO"), "Falta CORONEL con QUESO para la prueba");
    const crear = (id) => pedir("/api/pedidos", { id, modalidad: "LLEVAR", socio: "0000000", productos: [
      { sku: "CORONEL", cantidad: 1, extras: { QUESO: 1 } },
      { sku: "CORONEL", cantidad: 1, extras: {} },
    ] });
    await crear(idPago);
    const recuperado = await pedir(`/api/pedidos/${idPago}`);
    assert.equal(recuperado.kiosco, kioscoActivo);
    assert.equal(recuperado.sucursal, sucursalActiva);
    assert.equal(recuperado.lineas.length, 2);
    assert.ok(recuperado.lineas.some((l) => l.extras.some((e) => e.extra === "QUESO")));
    const accesoInvalido = await fetch(`${baseUrl}/api/pedidos/${idPago}`, { headers: { "X-Pedido-Token": "0".repeat(64) } });
    assert.equal(accesoInvalido.status, 403);
    await pedir(`/api/pedidos/${idPago}/facturacion`, { tipo: "CONSUMIDOR_FINAL", donacion: 0 });
    const rechazado = await pedir(`/api/pedidos/${idPago}/pago`, { solicitud: randomUUID(), metodo: "TARJETA", resultado: "RECHAZADO", tipoTarjeta: "DEBITO" });
    assert.equal(rechazado.resultado, "RECHAZADO");
    const aprobado = await pedir(`/api/pedidos/${idPago}/pago`, { solicitud: randomUUID(), metodo: "TARJETA", resultado: "APROBADO", tipoTarjeta: "DEBITO" });
    assert.equal(aprobado.resultado, "APROBADO");
    assert.ok(aprobado.codigo_retiro && aprobado.factura);
    await pedir(`/api/pedidos/${idPago}/puntos`, { socio: "0000000" });
    assert.equal((await pedir(`/api/pedidos/${idPago}`)).estado, "PAGADO");
    await crear(idCancelado);
    assert.equal((await pedir(`/api/pedidos/${idCancelado}/cancelar`, {})).estado, "CANCELADO");
    pool = await obtenerConexion();
    const r = await pool.request().input("pago", sql.UniqueIdentifier, idPago).input("cancelado", sql.UniqueIdentifier, idCancelado)
      .input("sucursal", sql.VarChar(3), sucursalActiva).input("kiosco", sql.VarChar(64), kioscoActivo).query(`
      SELECT
       (SELECT COUNT(*) FROM kfc.pedido WHERE id=@pago AND sucursal=@sucursal AND kiosco=@kiosco AND estado='PAGADO') AS pedido_pagado,
       (SELECT COUNT(*) FROM kfc.pedido WHERE id=@cancelado AND sucursal=@sucursal AND kiosco=@kiosco AND estado='CANCELADO') AS pedido_cancelado,
       (SELECT COUNT(*) FROM kfc.pago WHERE pedido=@pago AND estado='APROBADO') AS pagos_aprobados,
       (SELECT COUNT(*) FROM kfc.pago WHERE pedido=@pago AND estado='RECHAZADO') AS pagos_rechazados,
       (SELECT COUNT(*) FROM kfc.ticket WHERE pedido=@pago AND sucursal=@sucursal) AS tickets,
       (SELECT COUNT(*) FROM kfc.factura WHERE pedido=@pago) AS facturas`);
    for (const valor of Object.values(r.recordset[0])) assert.equal(valor, 1);
    console.log("OK: variantes, extra, acceso, rechazo, pago, puntos, ticket, factura y cancelacion verificados.");
  } catch (error) {
    console.error(`Prueba incompleta: ${error.message}`);
    process.exitCode = 1;
  } finally { if (pool) await pool.close(); }
}
ejecutar();
