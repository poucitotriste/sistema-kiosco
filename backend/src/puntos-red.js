"use strict";

// Puntos compartidos entre sucursales. Cada sucursal tiene su propia base; los movimientos de puntos (con id unico) se copian
// entre las tres, y el saldo de un socio es la suma de todos sus movimientos. La sincronizacion es en los dos sentidos y se puede
// repetir sin duplicar nada. Si una sucursal no responde, se informa y se completa la proxima vez que se sincronice.

const { obtenerConexionSucursal, obtenerSucursal, sucursalActiva } = require("./conexion");

const SUCURSALES = ["071", "072", "073"];
const LOTE = 400;

const conexionReal = async (codigo) => ({ pool: await obtenerConexionSucursal(codigo), T: obtenerSucursal(codigo).driver });

const conLimite = (promesa, ms) => new Promise((resolver, rechazar) => {
  const t = setTimeout(() => rechazar(new Error("Tiempo de espera agotado.")), ms);
  promesa.then((v) => { clearTimeout(t); resolver(v); }, (e) => { clearTimeout(t); rechazar(e); });
});

async function leer({ pool, T }, celular) {
  const pedir = () => { const r = pool.request(); if (celular) r.input("c", T.NVarChar(255), celular); return r; };
  const filtro = celular ? " WHERE celular=@c" : "";
  const movimientos = (await pedir().query(`SELECT CONVERT(varchar(36),id) id, celular, CONVERT(varchar(36),pedido) pedido, tipo, puntos, motivo,
      CONVERT(varchar(34),creado,127) creado, sucursal FROM kfc.movimiento_puntos${filtro}`)).recordset;
  const socios = (await pedir().query(`SELECT celular, nombre FROM kfc.socio${filtro ? filtro : ""}`)).recordset.filter((s) => s.nombre);
  return { movimientos, socios };
}

async function aplicar({ pool, T }, movimientos, socios) {
  let nuevos = 0;
  for (let i = 0; i < movimientos.length; i += LOTE) {
    const parte = movimientos.slice(i, i + LOTE);
    const celulares = new Set(parte.map((m) => m.celular));
    const r = await pool.request().input("movimientos", T.NVarChar(T.MAX), JSON.stringify(parte))
      .input("socios", T.NVarChar(T.MAX), JSON.stringify(socios.filter((s) => celulares.has(s.celular)))).execute("kfc.aplicar_movimientos_puntos");
    nuevos += r.recordset?.[0]?.nuevos ?? 0;
  }
  return nuevos;
}

const faltantes = (origen, destino) => {
  const tiene = new Set(destino.map((m) => String(m.id).toUpperCase()));
  return origen.filter((m) => !tiene.has(String(m.id).toUpperCase()));
};

// Sincroniza los puntos de un celular (o de todos si no se indica) entre esta sucursal y las demás.
// Devuelve { ok: [sucursales sincronizadas], fallidas: [sucursales sin respuesta], nuevos: movimientos copiados aquí }.
async function sincronizar(celular = null, { conexiones = conexionReal, local = sucursalActiva, sucursales = SUCURSALES, limiteMs = 9000 } = {}) {
  const resultado = { ok: [], fallidas: [], nuevos: 0 };
  const propia = await conexiones(local);
  const otras = sucursales.filter((c) => c !== local);
  const una = async (codigo) => {
    await conLimite((async () => {
      const remota = await conexiones(codigo);
      const [a, b] = await Promise.all([leer(propia, celular), leer(remota, celular)]);
      resultado.nuevos += await aplicar(propia, faltantes(b.movimientos, a.movimientos), b.socios);
      await aplicar(remota, faltantes(a.movimientos, b.movimientos), a.socios);
    })(), limiteMs);
  };
  for (const codigo of otras) {
    try { await una(codigo); resultado.ok.push(codigo); }
    catch (error) {
      console.error(`Puntos entre sucursales: no se sincronizó ${codigo}:`, error.message);
      resultado.fallidas.push(codigo);
    }
  }
  // Segunda pasada: lo que trajo una sucursal despues de haber atendido a las anteriores tambien debe llegarles a ellas.
  if (resultado.nuevos > 0 && resultado.ok.length > 1) {
    for (const codigo of resultado.ok.slice(0, -1)) { try { await una(codigo); } catch { /* ya se informo en la primera pasada */ } }
  }
  return resultado;
}

module.exports = { sincronizar, SUCURSALES };
