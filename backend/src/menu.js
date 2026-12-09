"use strict";

const express = require("express");
const { obtenerConexionSucursal, obtenerSucursal, sucursalActiva, sql } = require("./conexion");
const { zonaDeSucursal } = require("./horario");
const { promocionesVigentes } = require("./operaciones");

function crearRutasMenu({ conectar = obtenerConexionSucursal, sucursalPorCodigo = obtenerSucursal, tipos = sql, sucursalLocal = sucursalActiva } = {}) {
  const router = express.Router();

  async function menu(req, res) {
    const codigo = req.params.codigo ?? sucursalLocal;
    if (codigo !== sucursalLocal) return res.status(404).json({ error: "Sucursal no disponible en esta instalación." });
    const sucursal = sucursalPorCodigo(codigo);
    if (!sucursal) return res.status(404).json({ error: "Sucursal no configurada." });
    try {
      const pool = await conectar(codigo);
      const kiosco = await pool.request()
        .input("kiosco", tipos.VarChar(64), sucursal.kiosco)
        .input("sucursal", tipos.VarChar(3), codigo)
        .query("SELECT codigo FROM kfc.kiosco WHERE codigo=@kiosco AND sucursal=@sucursal AND activo=1");
      if (kiosco.recordset.length !== 1) {
        return res.status(503).json({ error: `El kiosco configurado para la sucursal ${codigo} no esta activo o no corresponde a esa sucursal.` });
      }
      const { recordset } = await pool.request().input("sucursal", tipos.VarChar(3), codigo).query(`
        SELECT sucursal, categoria, nombre_categoria, imagen_categoria,
               sku, nombre, descripcion, imagen, alt_imagen, pvp, iva_pct
        FROM kfc.v_menu WHERE sucursal=@sucursal ORDER BY orden, posicion, sku;
      `);
      const { recordset: extras } = await pool.request().query(`
        SELECT pe.sku,e.codigo,e.nombre,e.pvp_adicional,g.nombre AS grupo
        FROM kfc.producto_extra pe JOIN kfc.extra e ON e.codigo=pe.extra
        JOIN kfc.grupo_extra g ON g.codigo=e.grupo WHERE e.activo=1 ORDER BY e.codigo;
      `);
      const { recordset: metodos } = await pool.request().query(
        "SELECT codigo,nombre FROM kfc.metodo_pago WHERE activo=1 ORDER BY codigo",
      );
      // Una falla al leer promociones (p. ej. base sin migrar) no debe impedir mostrar el menú.
      const promociones = await promocionesVigentes(pool, tipos, codigo).catch(() => new Map());
      const categorias = new Map();
      for (const fila of recordset) {
        if (fila.sucursal !== codigo) throw new Error("La respuesta de menu no corresponde a la sucursal.");
        if (!categorias.has(fila.categoria)) categorias.set(fila.categoria, {
          codigo: fila.categoria, nombre: fila.nombre_categoria,
          imagen: "/" + fila.imagen_categoria, productos: [],
        });
        categorias.get(fila.categoria).productos.push({
          sku: fila.sku, nombre: fila.nombre, descripcion: fila.descripcion,
          imagen: "/" + fila.imagen, textoAlternativo: fila.alt_imagen,
          precio: Number(fila.pvp), ivaPorcentaje: Number(fila.iva_pct),
          promocion: promociones.get(fila.sku) ?? null,
          extras: extras.filter((e) => e.sku === fila.sku).map((e) => ({
            codigo: e.codigo, nombre: e.nombre, precio: Number(e.pvp_adicional), grupo: e.grupo,
          })),
        });
      }
      res.json({ sucursal: codigo, zonaHoraria: zonaDeSucursal(codigo), categorias: [...categorias.values()], metodos });
    } catch (error) {
      console.error(`No se pudo consultar el menu de la sucursal ${codigo}.`);
      res.status(503).json({ error: `No se pudo consultar el menu de la sucursal ${codigo}. Revisa su conexion y configuracion.` });
    }
  }

  router.get("/api/menu", menu);
  router.get("/api/sucursales/:codigo/menu", menu);
  return router;
}
module.exports = { crearRutasMenu };
