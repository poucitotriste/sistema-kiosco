"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const express = require("express");
const { crearRutasMenu } = require("../src/menu");

test("menus aislados, ruta anterior, sucursal desconocida y fallo independiente", async (t) => {
  const codigos = ["071", "072", "073"];
  const llamadas = [];
  let desconectada = null;
  let kioscoIncorrecto = false;
  const conectar = async (codigo) => {
    llamadas.push(codigo);
    if (codigo === desconectada) throw new Error("fallo simulado");
    return { request() {
      const parametros = {};
      return {
        input(nombre, tipo, valor) { parametros[nombre] = valor; return this; },
        async query(sql) {
          if (sql.includes("FROM kfc.kiosco")) {
            assert.equal(parametros.sucursal, codigo);
            assert.equal(parametros.kiosco, `K${codigo}`);
            return { recordset: kioscoIncorrecto ? [] : [{ codigo: parametros.kiosco }] };
          }
          if (sql.includes("FROM kfc.v_menu")) {
            assert.equal(parametros.sucursal, codigo);
            return { recordset: [{ sucursal: codigo, categoria: "COMBOS", nombre_categoria: "Combos", imagen_categoria: "menu/c.jpg", sku: "SKU", nombre: codigo, descripcion: "Producto", imagen: "menu/p.jpg", alt_imagen: "Producto", pvp: Number(codigo), iva_pct: 15 }] };
          }
          if (sql.includes("FROM kfc.producto_extra")) return { recordset: [{ sku: "SKU", codigo: "EXTRA", nombre: "Extra", pvp_adicional: 1, grupo: "Grupo" }] };
          if (sql.includes("FROM kfc.metodo_pago")) return { recordset: [] };
          if (sql.includes("FROM kfc.promocion")) return { recordset: [{ sku: "SKU", porcentaje: 15, nombre: "Oferta" }] };
          throw new Error("Consulta inesperada");
        },
      };
    } };
  };
  const urls = {};
  for (const codigo of codigos) {
    const app = express();
    app.use(crearRutasMenu({ conectar, sucursalLocal: codigo, sucursalPorCodigo: (c) => codigos.includes(c) ? { kiosco: `K${c}` } : undefined }));
    const server = app.listen(0, "127.0.0.1");
    await new Promise((resolve) => server.once("listening", resolve));
    t.after(() => new Promise((resolve) => server.close(resolve)));
    const url = urls[codigo] = `http://127.0.0.1:${server.address().port}`;
    const res = await fetch(`${url}/api/sucursales/${codigo}/menu`);
    assert.equal(res.status, 200);
    const datos = await res.json();
    assert.equal(datos.sucursal, codigo);
    assert.equal(datos.zonaHoraria, "America/Guayaquil");
    assert.equal(datos.categorias[0].productos[0].nombre, codigo);
    assert.equal(datos.categorias[0].productos[0].precio, Number(codigo));
    assert.equal(datos.categorias[0].productos[0].extras[0].codigo, "EXTRA");
    assert.deepEqual(datos.categorias[0].productos[0].promocion, { porcentaje: 15, nombre: "Oferta" });
    assert.equal((await (await fetch(`${url}/api/menu`)).json()).sucursal, codigo);
  }
  const antes = llamadas.length;
  assert.equal((await fetch(`${urls["071"]}/api/sucursales/099/menu`)).status, 404);
  assert.equal((await fetch(`${urls["071"]}/api/sucursales/072/menu`)).status, 404);
  assert.equal(llamadas.length, antes);
  desconectada = "072";
  assert.equal((await fetch(`${urls["072"]}/api/sucursales/072/menu`)).status, 503);
  assert.equal((await fetch(`${urls["071"]}/api/sucursales/071/menu`)).status, 200);
  assert.equal((await fetch(`${urls["073"]}/api/sucursales/073/menu`)).status, 200);
  kioscoIncorrecto = true;
  assert.equal((await fetch(`${urls["073"]}/api/sucursales/073/menu`)).status, 503);
});
