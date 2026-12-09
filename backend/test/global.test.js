"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const express = require("express");
const path = require("node:path");

const UUID = "11111111-2222-4333-8444-555555555555";

// Sustituye ./conexion por una versión simulada: cada sucursal tiene su pool y 072 puede estar caída.
function cargarGlobal({ caidas = [], instalacion = "071" } = {}) {
  const registro = [];
  const tipos = new Proxy({}, { get: (_, nombre) => (nombre === "MAX" ? "MAX" : () => nombre) });
  const pool = (codigo) => ({
    request() {
      const p = {};
      const r = {
        input(n, _t, v) { p[n] = v; return r; },
        async query(q) {
          registro.push({ codigo, q, p });
          if (q.includes("UPDATE kfc.oferta")) return { recordset: [{ filas: p.sku === "NOEXISTE" ? 0 : 1 }] };
          if (q.includes("INSERT kfc.registro_global")) return { recordset: [] };
          if (q.includes("kfc.inventario") && q.includes("SELECT @nuevo")) return { recordset: [{ existencias: 42 }] };
          if (q.includes("FROM kfc.oferta o JOIN kfc.producto p")) return { recordset: [{ sku: "COMBO", nombre: "Combo", pvp: 5.99, disponible: true, controlado: 1, existencias: 7, minimo: 2 }] };
          if (q.includes("SELECT @n AS productos")) return { recordset: [{ productos: 1 }] };
          return { recordset: [] };
        },
      };
      return r;
    },
  });
  const ruta = require.resolve("../src/conexion");
  require.cache[ruta] = { id: ruta, filename: ruta, loaded: true, exports: {
    sucursalActiva: instalacion, sql: tipos,
    obtenerSucursal: () => ({ driver: tipos }),
    obtenerConexionSucursal: async (codigo) => { if (caidas.includes(codigo)) throw Object.assign(new Error("x"), { code: "ETIMEOUT" }); return pool(codigo); },
    obtenerConexion: async () => pool("071"),
  } };
  const rutaGlobal = require.resolve("../src/global");
  delete require.cache[rutaGlobal];
  const factory = require("../src/global");
  const app = express();
  app.use(express.json());
  const permitir = (req, _res, next) => { req.personal = { id: UUID, rol: "ADMIN_GLOBAL", sucursal: "071" }; next(); };
  app.use("/api/personal", factory({ sesion: permitir, actualizada: (_q, _s, n) => n(), rol: () => (_q, _s, n) => n() }));
  return { app, registro };
}
async function servir(t, app) {
  const server = app.listen(0, "127.0.0.1");
  await new Promise((r) => server.once("listening", r));
  t.after(() => new Promise((r) => server.close(r)));
  return `http://127.0.0.1:${server.address().port}/api/personal`;
}
const post = (url, cuerpo) => fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(cuerpo) });

test("un cambio de precio informa el resultado de cada sucursal y una caída no bloquea a las demás", async (t) => {
  const { app, registro } = cargarGlobal({ caidas: ["072"] });
  const base = await servir(t, app);
  const res = await post(`${base}/global/precios`, { sku: "COMBO", precio: 6.25, sucursales: ["071", "072", "073"] });
  assert.equal(res.status, 200);
  const { resultados } = await res.json();
  assert.deepEqual(resultados.map((r) => [r.sucursal, r.ok]), [["071", true], ["072", false], ["073", true]]);
  assert.equal(resultados[1].error, "Sin conexión con la sucursal.");
  const actualizaciones = registro.filter((x) => x.q.includes("UPDATE kfc.oferta")).map((x) => [x.codigo, x.p.precio, x.p.sucursal]);
  assert.deepEqual(actualizaciones, [["071", 6.25, "071"], ["073", 6.25, "073"]]);
  const bitacora = registro.filter((x) => x.q.includes("INSERT kfc.registro_global"));
  assert.equal(bitacora.length, 3);
  assert.deepEqual(bitacora.map((b) => b.p.resultado), ["OK", "ERROR", "OK"]);
});

test("los datos inválidos se rechazan antes de tocar ninguna base", async (t) => {
  const { app, registro } = cargarGlobal();
  const base = await servir(t, app);
  const malos = [
    { sku: "COMBO", precio: 0, sucursales: ["071"] },
    { sku: "COMBO", precio: 1.005, sucursales: ["071"] },
    { sku: "COMBO", precio: "5", sucursales: ["071"] },
    { sku: "combo;", precio: 5, sucursales: ["071"] },
    { sku: "COMBO", precio: 5, sucursales: [] },
    { sku: "COMBO", precio: 5, sucursales: ["099"] },
    { sku: "COMBO", precio: 5, sucursales: ["071", "071"] },
  ];
  for (const cuerpo of malos) assert.equal((await post(`${base}/global/precios`, cuerpo)).status, 400, JSON.stringify(cuerpo));
  assert.equal((await post(`${base}/global/inventario`, { sku: "COMBO", tipo: "ENTRADA", cantidad: 0, sucursales: ["071"] })).status, 400);
  assert.equal((await post(`${base}/global/inventario`, { sku: "COMBO", tipo: "VENTA", cantidad: 5, sucursales: ["071"] })).status, 400);
  assert.equal((await post(`${base}/global/promociones`, { nombre: "x", porcentaje: 95, inicio: "2026-01-01T00:00:00-05:00", fin: "2026-02-01T00:00:00-05:00", skus: ["COMBO"], sucursales: ["071"] })).status, 400);
  assert.equal((await post(`${base}/global/promociones`, { nombre: "x", porcentaje: 10, inicio: "2026-02-01T00:00:00-05:00", fin: "2026-01-01T00:00:00-05:00", skus: ["COMBO"], sucursales: ["071"] })).status, 400);
  assert.equal(registro.length, 0);
});

test("el inventario y las promociones se aplican solo a las sucursales elegidas", async (t) => {
  const { app, registro } = cargarGlobal();
  const base = await servir(t, app);
  let res = await post(`${base}/global/inventario`, { sku: "COMBO", tipo: "ENTRADA", cantidad: 10, sucursales: ["073"] });
  assert.equal(res.status, 200);
  assert.deepEqual((await res.json()).resultados, [{ sucursal: "073", ok: true, existencias: 42 }]);
  assert.deepEqual(registro.filter((x) => x.q.includes("SELECT @nuevo")).map((x) => x.codigo), ["073"]);
  res = await post(`${base}/global/promociones`, { nombre: " Martes ", porcentaje: 20, inicio: "2026-12-09T00:00:00-05:00", fin: "2026-12-10T00:00:00-05:00", skus: ["COMBO"], sucursales: ["071", "073"] });
  assert.equal(res.status, 201);
  const cuerpo = await res.json();
  assert.match(cuerpo.id, /^[0-9a-f-]{36}$/);
  const creadas = registro.filter((x) => x.q.includes("SELECT @n AS productos"));
  assert.deepEqual(creadas.map((x) => x.codigo), ["071", "073"]);
  assert.equal(new Set(creadas.map((x) => x.p.id)).size, 1, "la misma promoción lleva el mismo id en todas las sucursales");
});

test("el catálogo global indica qué sucursales respondieron", async (t) => {
  const { app } = cargarGlobal({ caidas: ["072"] });
  const base = await servir(t, app);
  const datos = await (await fetch(`${base}/global/catalogo`)).json();
  assert.deepEqual(datos.estado.map((e) => [e.sucursal, e.conectada]), [["071", true], ["072", false], ["073", true]]);
  assert.deepEqual(Object.keys(datos.productos[0].sucursales), ["071", "073"]);
});

test("la administración global está disponible desde cualquier instalación", async (t) => {
  for (const instalacion of ["071", "072", "073"]) {
    const { app } = cargarGlobal({ instalacion });
    const base = await servir(t, app);
    assert.equal((await fetch(`${base}/global/catalogo`)).status, 200, instalacion);
  }
});
