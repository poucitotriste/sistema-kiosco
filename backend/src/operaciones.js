"use strict";

// Operaciones de precio, inventario y promociones sobre UNA base de sucursal.
// Reciben el pool y los tipos (T) de esa base: cada sucursal puede usar un controlador distinto.
// Las usan el panel de la sucursal (su propia base) y el panel global (una llamada por sucursal).

const codigoValido = (s) => typeof s === "string" && /^[A-Z0-9_-]{1,64}$/.test(s);
const entero = (n, min, max) => Number.isInteger(n) && n >= min && n <= max;

const ERRORES = {
  51726: [404, "El producto no está en la oferta de esta sucursal."],
  51801: [409, "No hay existencias suficientes."],
  51811: [400, "La operación de inventario no es válida."],
  51821: [404, "La promoción no existe en esta sucursal."],
};

async function listarInventario(pool, T, sucursal) {
  const r = await pool.request().input("sucursal", T.VarChar(3), sucursal).query(`
    SELECT o.sku, p.nombre, o.pvp, o.disponible, i.existencias, i.minimo,
      CASE WHEN i.sku IS NULL THEN 0 ELSE 1 END AS controlado
    FROM kfc.oferta o JOIN kfc.producto p ON p.sku=o.sku
    LEFT JOIN kfc.inventario i ON i.sucursal=o.sucursal AND i.sku=o.sku
    WHERE o.sucursal=@sucursal ORDER BY p.nombre, o.sku`);
  return r.recordset.map((f) => ({
    sku: f.sku, nombre: f.nombre, pvp: Number(f.pvp), disponible: Boolean(f.disponible),
    controlado: Boolean(f.controlado), existencias: f.existencias, minimo: f.minimo,
  }));
}

function validarAjuste({ sku, tipo, cantidad, minimo, motivo }) {
  return codigoValido(sku) && ["ENTRADA", "AJUSTE"].includes(tipo) &&
    (tipo === "ENTRADA" ? entero(cantidad, 1, 100000) : entero(cantidad, 0, 1000000)) &&
    (minimo === undefined || minimo === null || entero(minimo, 0, 1000000)) &&
    (motivo === undefined || motivo === null || (typeof motivo === "string" && motivo.length <= 255));
}

// ENTRADA suma la cantidad; AJUSTE fija las existencias. Siempre deja un movimiento con la diferencia.
async function ajustarInventario(pool, T, { sucursal, sku, tipo, cantidad, minimo, motivo, cuenta }) {
  const r = await pool.request()
    .input("sucursal", T.VarChar(3), sucursal).input("sku", T.VarChar(64), sku).input("tipo", T.VarChar(10), tipo)
    .input("cantidad", T.Int, cantidad).input("minimo", T.Int, minimo ?? null)
    .input("motivo", T.NVarChar(255), motivo?.trim() || (tipo === "ENTRADA" ? "Entrada de mercadería" : "Ajuste de existencias"))
    .input("cuenta", T.UniqueIdentifier, cuenta ?? null).query(`
    SET XACT_ABORT ON; BEGIN TRANSACTION;
    IF NOT EXISTS(SELECT 1 FROM kfc.oferta WHERE sucursal=@sucursal AND sku=@sku) THROW 51726,'Producto fuera de la oferta.',1;
    DECLARE @actual int=(SELECT existencias FROM kfc.inventario WITH(UPDLOCK,HOLDLOCK) WHERE sucursal=@sucursal AND sku=@sku);
    DECLARE @nuevo int=CASE WHEN @tipo='ENTRADA' THEN COALESCE(@actual,0)+@cantidad ELSE @cantidad END;
    IF @nuevo>1000000 THROW 51811,'Existencias fuera de rango.',1;
    IF @actual IS NULL INSERT kfc.inventario(sucursal,sku,existencias,minimo) VALUES(@sucursal,@sku,@nuevo,COALESCE(@minimo,0));
    ELSE UPDATE kfc.inventario SET existencias=@nuevo,minimo=COALESCE(@minimo,minimo),actualizado=SYSDATETIMEOFFSET()
      WHERE sucursal=@sucursal AND sku=@sku;
    INSERT kfc.movimiento_inventario(sucursal,sku,tipo,cantidad,motivo,cuenta)
      VALUES(@sucursal,@sku,@tipo,@nuevo-COALESCE(@actual,0),@motivo,@cuenta);
    COMMIT;
    SELECT @nuevo AS existencias;`);
  return r.recordset[0].existencias;
}

async function fijarPrecio(pool, T, { sucursal, sku, precio }) {
  const r = await pool.request().input("sucursal", T.VarChar(3), sucursal).input("sku", T.VarChar(64), sku)
    .input("precio", T.Decimal(12, 2), precio)
    .query("UPDATE kfc.oferta SET pvp=@precio WHERE sucursal=@sucursal AND sku=@sku; SELECT @@ROWCOUNT AS filas;");
  if (r.recordset[0].filas !== 1) throw Object.assign(new Error("Producto fuera de la oferta."), { number: 51726 });
}

function validarPromocion({ nombre, porcentaje, inicio, fin, skus }) {
  const i = new Date(inicio), f = new Date(fin);
  return typeof nombre === "string" && nombre.trim().length > 0 && nombre.trim().length <= 255 &&
    typeof porcentaje === "number" && Number.isFinite(porcentaje) && porcentaje > 0 && porcentaje <= 90 &&
    Math.abs(Math.round(porcentaje * 100) - porcentaje * 100) < 1e-7 &&
    typeof inicio === "string" && typeof fin === "string" && !Number.isNaN(i.getTime()) && !Number.isNaN(f.getTime()) && f > i &&
    Array.isArray(skus) && skus.length > 0 && skus.length <= 100 && skus.every(codigoValido) && new Set(skus).size === skus.length;
}

// Crea (o confirma, si el id ya existe) la promoción de una sucursal. Es segura de reintentar.
async function crearPromocion(pool, T, { id, sucursal, nombre, porcentaje, inicio, fin, skus }) {
  const r = await pool.request().input("id", T.UniqueIdentifier, id).input("sucursal", T.VarChar(3), sucursal)
    .input("nombre", T.NVarChar(255), nombre.trim()).input("porcentaje", T.Decimal(5, 2), porcentaje)
    .input("inicio", T.DateTimeOffset, new Date(inicio)).input("fin", T.DateTimeOffset, new Date(fin))
    .input("skus", T.NVarChar(T.MAX), JSON.stringify(skus)).query(`
    SET XACT_ABORT ON; BEGIN TRANSACTION;
    IF NOT EXISTS(SELECT 1 FROM kfc.promocion WITH(UPDLOCK,HOLDLOCK) WHERE id=@id)
      INSERT kfc.promocion(id,nombre,porcentaje,inicio,fin) VALUES(@id,@nombre,@porcentaje,@inicio,@fin);
    INSERT kfc.promocion_producto(promocion,sucursal,sku)
      SELECT @id,@sucursal,o.sku FROM kfc.oferta o JOIN OPENJSON(@skus) j ON j.value=o.sku COLLATE Modern_Spanish_CI_AS
      WHERE o.sucursal=@sucursal AND NOT EXISTS(SELECT 1 FROM kfc.promocion_producto pp WHERE pp.promocion=@id AND pp.sucursal=@sucursal AND pp.sku=o.sku);
    DECLARE @n int=(SELECT COUNT(*) FROM kfc.promocion_producto WHERE promocion=@id AND sucursal=@sucursal);
    IF @n=0 THROW 51726,'Ningún producto de la promoción está en la oferta.',1;
    COMMIT;
    SELECT @n AS productos;`);
  return r.recordset[0].productos;
}

async function listarPromociones(pool, T, sucursal) {
  const r = await pool.request().input("sucursal", T.VarChar(3), sucursal).query(`
    SELECT pr.id, pr.nombre, pr.porcentaje, pr.inicio, pr.fin, pr.activa,
      CASE WHEN pr.activa=1 AND SYSDATETIMEOFFSET()>=pr.inicio AND SYSDATETIMEOFFSET()<pr.fin THEN 1 ELSE 0 END AS vigente,
      (SELECT STRING_AGG(CONVERT(nvarchar(max),pp.sku),',') FROM kfc.promocion_producto pp WHERE pp.promocion=pr.id AND pp.sucursal=@sucursal) AS skus
    FROM kfc.promocion pr WHERE EXISTS(SELECT 1 FROM kfc.promocion_producto pp WHERE pp.promocion=pr.id AND pp.sucursal=@sucursal)
    ORDER BY pr.creada DESC`);
  return r.recordset.map((f) => ({
    id: String(f.id).toLowerCase(), nombre: f.nombre, porcentaje: Number(f.porcentaje), inicio: f.inicio, fin: f.fin,
    activa: Boolean(f.activa), vigente: Boolean(f.vigente), skus: f.skus ? f.skus.split(",") : [],
  }));
}

async function cambiarEstadoPromocion(pool, T, { id, sucursal, activa }) {
  const r = await pool.request().input("id", T.UniqueIdentifier, id).input("sucursal", T.VarChar(3), sucursal).input("activa", T.Bit, activa)
    .query(`UPDATE kfc.promocion SET activa=@activa WHERE id=@id AND EXISTS(SELECT 1 FROM kfc.promocion_producto pp WHERE pp.promocion=@id AND pp.sucursal=@sucursal);
            SELECT @@ROWCOUNT AS filas;`);
  if (r.recordset[0].filas !== 1) throw Object.assign(new Error("Promoción inexistente."), { number: 51821 });
}

// Promociones vigentes por producto, para el menú del kiosco (la de mayor porcentaje).
async function promocionesVigentes(pool, T, sucursal) {
  const r = await pool.request().input("sucursal", T.VarChar(3), sucursal).query(`
    SELECT pp.sku, MAX(pr.porcentaje) AS porcentaje,
      (SELECT TOP 1 p2.nombre FROM kfc.promocion p2 JOIN kfc.promocion_producto q ON q.promocion=p2.id
        WHERE q.sucursal=@sucursal AND q.sku=pp.sku AND p2.activa=1 AND SYSDATETIMEOFFSET()>=p2.inicio AND SYSDATETIMEOFFSET()<p2.fin
        ORDER BY p2.porcentaje DESC, p2.creada) AS nombre
    FROM kfc.promocion pr JOIN kfc.promocion_producto pp ON pp.promocion=pr.id
    WHERE pp.sucursal=@sucursal AND pr.activa=1 AND SYSDATETIMEOFFSET()>=pr.inicio AND SYSDATETIMEOFFSET()<pr.fin
    GROUP BY pp.sku`);
  return new Map(r.recordset.map((f) => [f.sku, { porcentaje: Number(f.porcentaje), nombre: f.nombre }]));
}

function responderError(res, error, siguiente) {
  const conocido = ERRORES[error.number];
  if (conocido) return res.status(conocido[0]).json({ error: conocido[1] });
  return siguiente(error);
}

module.exports = {
  codigoValido, entero, validarAjuste, validarPromocion, listarInventario, ajustarInventario, fijarPrecio,
  crearPromocion, listarPromociones, cambiarEstadoPromocion, promocionesVigentes, responderError, ERRORES,
};
