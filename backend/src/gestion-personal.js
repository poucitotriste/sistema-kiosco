"use strict";

const express = require("express");
const { randomUUID } = require("node:crypto");
const fs = require("node:fs/promises");
const path = require("node:path");
const sharp = require("sharp");
const { obtenerConexion, sql } = require("./conexion");
const { claveValida, crearHash, verificarClave } = require("./claves");
const { tokenValido, hashToken } = require("./acceso-pedido");
const ops = require("./operaciones");
const { sincronizarClaveGlobal, avisoSincronizacion } = require("./cuenta-global");

const codigoValido = (s) => typeof s === "string" && /^[A-Z0-9_-]{1,64}$/.test(s);
const uuidValido = (s) => typeof s === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s);
const textoValido = (s) => typeof s === "string" && s.trim().length > 0 && s.trim().length <= 255;
const fechaValida = (s) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s) || Number(s.slice(0, 4)) < 1 || Number(s.slice(0, 4)) > 9998) return false;
  const fecha = new Date(`${s}T00:00:00Z`);
  return !Number.isNaN(fecha.getTime()) && fecha.toISOString().slice(0, 10) === s;
};

module.exports = ({ sesion, actualizada, rol, limitar }) => {
  const router = express.Router();
  const admin = [sesion, actualizada, rol("ADMINISTRADOR")];
  const personal = [sesion, actualizada];
  const solicitud = async (req) => (await obtenerConexion()).request().input("sucursal", sql.VarChar(3), req.personal.sucursal).input("global", sql.Bit, req.personal.rol === "ADMIN_GLOBAL");

  router.get("/resumen", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query(`SELECT COUNT(*) pedidos,
        COALESCE(SUM(CASE WHEN estado IN ('PAGADO','ENTREGADO') THEN total_cobrado ELSE 0 END),0) ventas,
        (SELECT COUNT(*) FROM kfc.oferta WHERE sucursal=@sucursal) productos
        FROM kfc.v_ventas_admin WHERE sucursal=@sucursal`);
      res.json(r.recordset[0]);
    } catch (error) { next(error); }
  });

  router.get("/estadisticas", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query(`
        DECLARE @hoy date=CONVERT(date,SWITCHOFFSET(SYSDATETIMEOFFSET(),'-05:00'));
        DECLARE @inicio datetimeoffset(0)=TODATETIMEOFFSET(CONVERT(datetime2(0),DATEADD(day,-6,@hoy)),'-05:00');
        DECLARE @fin datetimeoffset(0)=TODATETIMEOFFSET(CONVERT(datetime2(0),DATEADD(day,1,@hoy)),'-05:00');
        SELECT CONVERT(varchar(10),CONVERT(date,SWITCHOFFSET(p.creado,'-05:00')),23) fecha,
          COUNT(*) pedidos,
          SUM(CASE WHEN p.estado IN ('PAGADO','ENTREGADO') THEN 1 ELSE 0 END) cobrados,
          COALESCE(SUM(CASE WHEN p.estado IN ('PAGADO','ENTREGADO') THEN v.total_cobrado ELSE 0 END),0) ventas
        FROM kfc.pedido p JOIN kfc.v_total v ON v.pedido=p.id
        WHERE p.sucursal=@sucursal AND p.creado>=@inicio AND p.creado<@fin
        GROUP BY CONVERT(date,SWITCHOFFSET(p.creado,'-05:00')) ORDER BY fecha;
        SELECT TOP (5) l.nombre,SUM(l.cantidad) unidades,SUM(l.total_linea) importe
        FROM kfc.v_linea l JOIN kfc.pedido p ON p.id=l.pedido
        WHERE p.sucursal=@sucursal AND p.estado IN ('PAGADO','ENTREGADO')
          AND p.creado>=@inicio AND p.creado<@fin
        GROUP BY l.sku,l.nombre ORDER BY unidades DESC,l.nombre;
        SELECT CONVERT(varchar(10),@hoy,23) hoy;`);
      res.json({ dias: r.recordsets[0], productos: r.recordsets[1], hoy: r.recordsets[2][0].hoy });
    } catch (error) { next(error); }
  });

  router.get("/pedidos", ...personal, async (req, res, next) => {
    const { desde = "", hasta = "", estado = "", buscar = "" } = req.query;
    const paginado = req.query.pagina !== undefined;
    const pagina = Number(req.query.pagina);
    if (typeof desde !== "string" || typeof hasta !== "string" || typeof estado !== "string" || typeof buscar !== "string" ||
      (desde && !fechaValida(desde)) || (hasta && !fechaValida(hasta)) || (desde && hasta && desde > hasta) ||
      (estado && !["ABIERTO", "EN_COBRO", "PAGADO", "ENTREGADO", "CANCELADO"].includes(estado)) || buscar.length > 64 ||
      (paginado && (typeof req.query.pagina !== "string" || !/^[1-9]\d{0,7}$/.test(req.query.pagina) || !Number.isSafeInteger(pagina))))
      return res.status(400).json({ error: "Revisa los filtros." });
    try {
      const condicion = `FROM kfc.v_ventas_admin WHERE sucursal=@sucursal
        AND (@desde IS NULL OR creado>=TODATETIMEOFFSET(CONVERT(datetime2(0),TRY_CONVERT(date,@desde)),'-05:00'))
        AND (@hasta IS NULL OR creado<TODATETIMEOFFSET(DATEADD(day,1,CONVERT(datetime2(0),TRY_CONVERT(date,@hasta))),'-05:00'))
        AND (@estado IS NULL OR estado=@estado)
        AND (@buscar='' OR CHARINDEX(@buscar,CONVERT(varchar(36),pedido))>0 OR CHARINDEX(@buscar,COALESCE(codigo_retiro,''))>0)`;
      const consulta = (await solicitud(req)).input("desde", sql.VarChar(10), desde || null).input("hasta", sql.VarChar(10), hasta || null)
        .input("estado", sql.VarChar(30), estado || null).input("buscar", sql.VarChar(64), buscar);
      if (paginado) consulta.input("desplazamiento", sql.Int, (pagina - 1) * 7);
      const r = await consulta.query(`
        SELECT ${paginado ? "" : "TOP (200)"} pedido,creado,estado,modalidad,codigo_retiro,metodo,subtotal,iva,donacion,total_cobrado
        ${condicion} ORDER BY creado DESC,pedido DESC
        ${paginado ? "OFFSET @desplazamiento ROWS FETCH NEXT 7 ROWS ONLY; SELECT COUNT(*) AS total " + condicion : ""}`);
      res.json(paginado ? { pedidos: r.recordsets[0], total: r.recordsets[1][0].total, pagina } : r.recordset);
    } catch (error) { next(error); }
  });

  router.get("/pedidos/:id", ...personal, async (req, res, next) => {
    if (!uuidValido(req.params.id)) return res.status(400).json({ error: "Identificador inválido." });
    try {
      const r = await (await solicitud(req)).input("pedido", sql.UniqueIdentifier, req.params.id).query(`
        SELECT pedido,creado,estado,modalidad,kiosco,codigo_retiro,metodo,subtotal,descuento,iva,donacion,total_cobrado,factura,fecha_factura,
          CASE WHEN EXISTS(SELECT 1 FROM kfc.acceso_pedido WHERE pedido=@pedido) THEN 1 ELSE 0 END AS tiene_clave_recuperacion
        FROM kfc.v_ventas_admin WHERE pedido=@pedido AND sucursal=@sucursal;
        SELECT l.id,l.sku,l.nombre,l.cantidad,l.pvp_unitario,l.extra_por_unidad,l.descuento,l.iva_pct,l.base,l.iva,l.total_linea FROM kfc.v_linea l
        JOIN kfc.pedido p ON p.id=l.pedido WHERE p.id=@pedido AND p.sucursal=@sucursal;
        SELECT e.detalle,e.extra,e.nombre,e.unidades_por_producto,e.pvp_unitario FROM kfc.detalle_extra e
        JOIN kfc.detalle d ON d.id=e.detalle JOIN kfc.pedido p ON p.id=d.pedido
        WHERE p.id=@pedido AND p.sucursal=@sucursal;
        SELECT a.metodo,a.estado,a.monto,a.fecha,a.referencia,a.tipo_tarjeta
        FROM kfc.pago a JOIN kfc.pedido p ON p.id=a.pedido
        WHERE p.id=@pedido AND p.sucursal=@sucursal ORDER BY a.fecha;`);
      if (!r.recordsets[0].length) return res.status(404).json({ error: "Pedido no encontrado." });
      res.json({ pedido: r.recordsets[0][0], lineas: r.recordsets[1], extras: r.recordsets[2], pagos: r.recordsets[3] });
    } catch (error) { next(error); }
  });

  router.post("/pedidos/:id/clave-recuperacion", ...admin, async (req, res, next) => {
    const clave = req.body?.clave;
    if (!uuidValido(req.params.id) || !tokenValido(clave)) return res.status(400).json({ error: "Los datos de recuperación no son válidos." });
    try {
      await (await solicitud(req)).input("pedido", sql.UniqueIdentifier, req.params.id)
        .input("hash", sql.Binary(32), hashToken(clave)).query(`
          SET XACT_ABORT ON; BEGIN TRANSACTION;
          IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK)
            WHERE id=@pedido AND sucursal=@sucursal AND estado IN ('ABIERTO','EN_COBRO','PAGADO','ENTREGADO'))
            THROW 51721,'Pedido no disponible.',1;
          IF EXISTS(SELECT 1 FROM kfc.acceso_pedido WITH(UPDLOCK,HOLDLOCK) WHERE pedido=@pedido AND token_hash<>@hash)
            THROW 51731,'El pedido ya tiene una clave.',1;
          IF NOT EXISTS(SELECT 1 FROM kfc.acceso_pedido WHERE pedido=@pedido)
            INSERT kfc.acceso_pedido(pedido,token_hash) VALUES(@pedido,@hash);
          COMMIT;`);
      res.json({ mensaje: "Clave de recuperación habilitada." });
    } catch (error) {
      if (error.number === 51721) return res.status(404).json({ error: "Pedido no disponible para recuperación." });
      if (error.number === 51731) return res.status(409).json({ error: "El pedido ya tiene una clave de recuperación." });
      next(error);
    }
  });

  router.get("/pedidos/:id/factura", ...admin, async (req, res, next) => {
    if (!uuidValido(req.params.id)) return res.status(400).json({ error: "Identificador inválido." });
    try {
      const r = await (await solicitud(req)).input("pedido", sql.UniqueIdentifier, req.params.id).query(`
        SELECT f.numero,f.fecha,f.ambiente,f.emisor_ruc,f.emisor_nombre,f.matriz,f.direccion_sucursal,
          f.tipo_cliente,f.documento,f.nombre_cliente,f.direccion_cliente,f.telefono_cliente,f.email_cliente,
          f.subtotal,f.descuento,f.iva,f.donacion,f.total_cobrado,p.id AS pedido,p.kiosco,p.modalidad,t.codigo_retiro
        FROM kfc.factura f JOIN kfc.pedido p ON p.id=f.pedido
        LEFT JOIN kfc.ticket t ON t.pedido=p.id
        WHERE p.id=@pedido AND p.sucursal=@sucursal;
        SELECT d.linea,d.sku,d.nombre,d.cantidad,d.pvp_unitario,d.extra_por_unidad,d.descuento_con_iva,
          d.iva_pct,d.base,d.iva,d.total_linea
        FROM kfc.v_detalle_factura d JOIN kfc.pedido p ON p.id=d.pedido
        WHERE p.id=@pedido AND p.sucursal=@sucursal;
        SELECT e.detalle,e.extra,e.nombre,e.unidades_por_producto,e.pvp_unitario
        FROM kfc.detalle_extra e JOIN kfc.detalle d ON d.id=e.detalle
        JOIN kfc.pedido p ON p.id=d.pedido WHERE p.id=@pedido AND p.sucursal=@sucursal;
        SELECT a.metodo,a.monto,a.fecha FROM kfc.pago a JOIN kfc.pedido p ON p.id=a.pedido
        WHERE p.id=@pedido AND p.sucursal=@sucursal AND a.estado='APROBADO' ORDER BY a.fecha DESC;`);
      if (!r.recordsets[0].length) return res.status(404).json({ error: "No hay una factura disponible para este pedido." });
      res.json({ factura: r.recordsets[0][0], lineas: r.recordsets[1], extras: r.recordsets[2], pago: r.recordsets[3][0] || null });
    } catch (error) { next(error); }
  });

  router.post("/pedidos/:id/entregar", ...personal, async (req, res, next) => {
    if (!uuidValido(req.params.id)) return res.status(400).json({ error: "Identificador inválido." });
    try {
      await (await solicitud(req)).input("pedido", sql.UniqueIdentifier, req.params.id).query(`
        SET XACT_ABORT ON; BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND sucursal=@sucursal)
          THROW 51721, 'Pedido no encontrado.', 1;
        EXEC kfc.cambiar_estado @pedido,'ENTREGADO'; COMMIT;`);
      res.json({ mensaje: "Pedido entregado." });
    } catch (error) {
      if (error.number === 51721) return res.status(404).json({ error: "Pedido no encontrado." });
      if ([51101, 51121, 51122].includes(error.number)) return res.status(409).json({ error: "El pedido no puede pasar a entregado." });
      next(error);
    }
  });

  router.post("/pedidos/:id/cancelar", ...admin, async (req, res, next) => {
    if (!uuidValido(req.params.id)) return res.status(400).json({ error: "Identificador inválido." });
    try {
      await (await solicitud(req)).input("pedido", sql.UniqueIdentifier, req.params.id).query(`
        SET XACT_ABORT ON; BEGIN TRANSACTION;
        IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND sucursal=@sucursal)
          THROW 51721, 'Pedido no encontrado.', 1;
        EXEC kfc.cambiar_estado @pedido,'CANCELADO'; COMMIT;`);
      res.json({ mensaje: "Pedido cancelado." });
    } catch (error) {
      if (error.number === 51721) return res.status(404).json({ error: "Pedido no encontrado." });
      if ([51101, 51122].includes(error.number)) return res.status(409).json({ error: "Solo se pueden cancelar pedidos abiertos o pendientes de cobro." });
      next(error);
    }
  });

  router.post("/perfil", ...personal, limitar, async (req, res, next) => {
    const { nombre, claveActual, claveNueva, confirmacion } = req.body || {};
    if (!textoValido(nombre) || typeof claveActual !== "string" || !claveValida(claveNueva) || claveNueva === "12345" || claveNueva !== confirmacion)
      return res.status(400).json({ error: "Revisa tu nombre y las contraseñas. La nueva debe tener entre 12 y 128 caracteres." });
    try {
      const pool = await obtenerConexion();
      const current = await pool.request().input("id", sql.UniqueIdentifier, req.personal.id).query("SELECT clave_hash FROM kfc.cuenta_personal WHERE id=@id AND activa=1");
      if (!current.recordset[0] || !await verificarClave(claveActual, current.recordset[0].clave_hash)) return res.status(403).json({ error: "La contraseña actual no es correcta." });
      const hash = await crearHash(claveNueva);
      const r = await pool.request().input("id", sql.UniqueIdentifier, req.personal.id).input("nombre", sql.NVarChar(255), nombre.trim())
        .input("actual", sql.VarChar(255), current.recordset[0].clave_hash).input("nueva", sql.VarChar(255), hash)
        .input("token", sql.Binary(32), req.tokenHash).query(`SET XACT_ABORT ON; BEGIN TRANSACTION;
          UPDATE kfc.cuenta_personal SET nombre=@nombre,clave_hash=@nueva WHERE id=@id AND activa=1 AND clave_hash=@actual;
          IF @@ROWCOUNT=0 THROW 51722,'Cuenta modificada.',1;
          DELETE FROM kfc.sesion_personal WHERE cuenta=@id AND token_hash<>@token; COMMIT;`);
      const fallidas = req.personal.rol === "ADMIN_GLOBAL" ? await sincronizarClaveGlobal(req.personal.usuario, nombre.trim(), hash) : [];
      res.json({ mensaje: "Datos actualizados." + avisoSincronizacion(fallidas) });
    } catch (error) {
      if (error.number === 51722) return res.status(409).json({ error: "La cuenta cambió. Inicia sesión nuevamente." });
      next(error);
    }
  });

  router.get("/cuentas", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query("SELECT id,usuario,nombre,rol,activa,actualizacion_pendiente FROM kfc.cuenta_personal WHERE sucursal=@sucursal AND (rol<>'ADMIN_GLOBAL' OR @global=1) ORDER BY nombre");
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  router.post("/cuentas/:id/estado", ...admin, async (req, res, next) => {
    if (!uuidValido(req.params.id) || typeof req.body?.activa !== "boolean") return res.status(400).json({ error: "Datos inválidos." });
    if (req.params.id.toLowerCase() === req.personal.id.toLowerCase() && !req.body.activa) return res.status(400).json({ error: "No puedes desactivar tu propia cuenta." });
    try {
      const r = await (await solicitud(req)).input("id", sql.UniqueIdentifier, req.params.id).input("activa", sql.Bit, req.body.activa).query(`
        SET XACT_ABORT ON; BEGIN TRANSACTION;
        UPDATE kfc.cuenta_personal SET activa=@activa WHERE id=@id AND sucursal=@sucursal AND (rol<>'ADMIN_GLOBAL' OR @global=1);
        IF @@ROWCOUNT=0 THROW 51723,'Cuenta no encontrada.',1;
        IF @activa=0 DELETE FROM kfc.sesion_personal WHERE cuenta=@id;
        COMMIT;`);
      res.json({ mensaje: "Cuenta actualizada." });
    } catch (error) {
      if (error.number === 51723) return res.status(404).json({ error: "Cuenta no encontrada." });
      next(error);
    }
  });

  router.get("/categorias", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query(`SELECT c.codigo,c.nombre,c.imagen,c.activa FROM kfc.categoria c
        WHERE EXISTS(SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.oferta o ON o.sku=cp.sku WHERE cp.categoria=c.codigo AND o.sucursal=@sucursal)
        OR NOT EXISTS(SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.oferta o ON o.sku=cp.sku WHERE cp.categoria=c.codigo)
        ORDER BY c.orden,c.nombre`);
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  router.get("/productos", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query(`SELECT p.sku,p.nombre,p.descripcion,p.imagen,p.activo,o.pvp,o.disponible,
        STRING_AGG(CONVERT(nvarchar(max),cp.categoria),',') categorias
        FROM kfc.oferta o JOIN kfc.producto p ON p.sku=o.sku
        LEFT JOIN kfc.categoria_producto cp ON cp.sku=p.sku WHERE o.sucursal=@sucursal
        GROUP BY p.sku,p.nombre,p.descripcion,p.imagen,p.activo,o.pvp,o.disponible ORDER BY p.nombre`);
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  router.post("/imagenes", ...admin, express.raw({ type: ["image/png", "image/jpeg", "image/webp"], limit: "3mb" }), async (req, res, next) => {
    if (!Buffer.isBuffer(req.body) || !req.body.length) return res.status(400).json({ error: "Selecciona una imagen PNG, JPEG o WebP de hasta 3 MB." });
    try {
      const imagen = sharp(req.body, { limitInputPixels: 20000000, failOn: "error" });
      const metadata = await imagen.metadata();
      if (!["png", "jpeg", "webp"].includes(metadata.format) || metadata.pages > 1) return res.status(400).json({ error: "Formato de imagen no admitido." });
      const contenido = await imagen.resize({ width: 1200, height: 1200, fit: "inside", withoutEnlargement: true }).png().toBuffer();
      const nombre = `producto-${randomUUID()}.png`;
      await fs.writeFile(path.join(__dirname, "..", "public", "menu", nombre), contenido, { flag: "wx" });
      res.status(201).json({ imagen: `menu/${nombre}` });
    } catch (error) { return res.status(400).json({ error: "La imagen está dañada o supera los límites permitidos." }); }
  });

  router.post("/productos", ...admin, async (req, res, next) => {
    const { sku, nombre, descripcion, categorias, precio, imagen, disponible, nuevo } = req.body || {};
    if (!codigoValido(sku) || !textoValido(nombre) || !textoValido(descripcion) || !Array.isArray(categorias) || !categorias.length || categorias.length > 100 || !categorias.every(codigoValido) || new Set(categorias).size !== categorias.length ||
      typeof precio !== "number" || !Number.isFinite(precio) || precio <= 0 || precio > 999999 || Math.abs(Math.round(precio * 100) - precio * 100) > 1e-7 ||
      typeof disponible !== "boolean" || typeof nuevo !== "boolean" || typeof imagen !== "string" || !/^menu\/[a-zA-Z0-9_-]+\.(png|jpg|jpeg|webp)$/.test(imagen))
      return res.status(400).json({ error: "Revisa el SKU, nombre, descripción, categoría, precio e imagen." });
    try {
      await fs.access(path.join(__dirname, "..", "public", imagen));
      const r = await (await solicitud(req)).input("sku", sql.VarChar(64), sku).input("nombre", sql.NVarChar(255), nombre.trim())
        .input("descripcion", sql.NVarChar(255), descripcion.trim()).input("categorias", sql.NVarChar(sql.MAX), JSON.stringify(categorias))
        .input("precio", sql.Decimal(12,2), precio).input("imagen", sql.VarChar(255), imagen).input("disponible", sql.Bit, disponible).input("nuevo", sql.Bit, nuevo)
        .input("puedePrecio", sql.Bit, req.personal.rol === "ADMIN_GLOBAL")
        .query(`SET XACT_ABORT ON; BEGIN TRANSACTION;
          IF EXISTS(SELECT 1 FROM OPENJSON(@categorias) j WHERE NOT EXISTS(SELECT 1 FROM kfc.categoria c WHERE c.codigo=j.value)) THROW 51724,'Categoría inexistente.',1;
          IF EXISTS(SELECT 1 FROM OPENJSON(@categorias) j WHERE
            EXISTS(SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.oferta o ON o.sku=cp.sku WHERE cp.categoria=j.value AND o.sucursal<>@sucursal)
            AND NOT EXISTS(SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.oferta o ON o.sku=cp.sku WHERE cp.categoria=j.value AND o.sucursal=@sucursal))
            THROW 51724,'Categoría inexistente.',1;
          IF @nuevo=1 BEGIN
            IF EXISTS(SELECT 1 FROM kfc.producto WHERE sku=@sku) THROW 51725,'SKU existente.',1;
            INSERT kfc.producto(sku,nombre,descripcion,imagen,alt_imagen,activo) VALUES(@sku,@nombre,@descripcion,@imagen,@nombre,1);
            DECLARE @iva decimal(5,2)=(SELECT TOP(1) iva_pct FROM kfc.oferta WHERE sucursal=@sucursal ORDER BY sku);
            IF @iva IS NULL THROW 51728,'Sucursal sin IVA de referencia.',1;
            INSERT kfc.oferta(sucursal,sku,pvp,iva_pct,disponible) VALUES(@sucursal,@sku,@precio,@iva,@disponible);
          END ELSE BEGIN
            IF NOT EXISTS(SELECT 1 FROM kfc.oferta WHERE sucursal=@sucursal AND sku=@sku) THROW 51726,'Producto inexistente.',1;
            IF @puedePrecio=0 AND EXISTS(SELECT 1 FROM kfc.oferta WHERE sucursal=@sucursal AND sku=@sku AND pvp<>@precio) THROW 51729,'Precio reservado al administrador global.',1;
            IF EXISTS(SELECT 1 FROM kfc.oferta WITH(UPDLOCK,HOLDLOCK) WHERE sucursal<>@sucursal AND sku=@sku) THROW 51727,'Producto compartido.',1;
            UPDATE kfc.producto SET nombre=@nombre,descripcion=@descripcion,imagen=@imagen,alt_imagen=@nombre,activo=1 WHERE sku=@sku;
            UPDATE kfc.oferta SET pvp=@precio,disponible=@disponible WHERE sku=@sku AND sucursal=@sucursal;
          END;
          INSERT kfc.categoria_producto(categoria,sku,posicion)
            SELECT j.value,@sku,COALESCE((SELECT MAX(cp.posicion) FROM kfc.categoria_producto cp WITH(UPDLOCK,HOLDLOCK) WHERE cp.categoria=j.value),0)+1 FROM OPENJSON(@categorias) j
            WHERE NOT EXISTS(SELECT 1 FROM kfc.categoria_producto cp WHERE cp.sku=@sku AND cp.categoria=j.value);
          IF @nuevo=0 DELETE FROM kfc.categoria_producto WHERE sku=@sku AND categoria NOT IN (SELECT value FROM OPENJSON(@categorias));
          COMMIT;`);
      res.json({ mensaje: "Producto guardado." });
    } catch (error) {
      if (error.code === "ENOENT") return res.status(400).json({ error: "La imagen no existe." });
      if (error.number === 51729) return res.status(403).json({ error: "Los precios los define el administrador global." });
      if ([51724,51725,51726,51727,51728].includes(error.number)) return res.status(409).json({ error: error.number === 51727 ? "El producto está compartido con otra sucursal y no puede editarse aquí." : "La categoría o el producto no son válidos." });
      next(error);
    }
  });

  // Inventario de la sucursal de la cuenta (el administrador global usa /global/inventario para el resto).
  // Socios del programa de puntos de esta sucursal.
  router.get("/socios", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query(`
        SELECT s.celular, s.nombre, s.cliente, c.nombre AS cliente_nombre, s.creado, s.ultima_compra, s.acumulados, s.canjeados, s.saldo,
          (SELECT COUNT(*) FROM kfc.movimiento_puntos m WHERE m.celular=s.celular AND m.tipo='ACUMULA') AS compras
        FROM kfc.socio s LEFT JOIN kfc.cliente c ON c.documento=s.cliente
        ORDER BY s.ultima_compra DESC, s.celular`);
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  // Trae y envía los movimientos de puntos que falten entre las sucursales (todos los socios).
  router.post("/socios/sincronizar", ...admin, async (_req, res, next) => {
    try {
      const r = await require("./puntos-red").sincronizar(null);
      const aviso = r.fallidas.length ? ` Sin respuesta de la sucursal ${r.fallidas.join(", ")}; se completará en la próxima sincronización.` : "";
      res.json({ ...r, mensaje: (r.fallidas.length === 2 ? "No se pudo contactar a las otras sucursales." : `Puntos sincronizados con ${r.ok.join(", ") || "ninguna sucursal"}.`) + aviso });
    } catch (error) { next(error); }
  });

  router.get("/socios/:celular/movimientos", ...admin, async (req, res, next) => {
    if (!/^[0-9]{7,15}$/.test(req.params.celular)) return res.status(400).json({ error: "Número inválido." });
    try {
      await require("./puntos-red").sincronizar(req.params.celular, { limiteMs: 4000 }).catch(() => null);
      const r = await (await solicitud(req)).input("celular", sql.NVarChar(255), req.params.celular).query(`
        SELECT TOP (100) m.creado, m.tipo, m.puntos, m.motivo, m.sucursal, t.codigo_retiro
        FROM kfc.movimiento_puntos m LEFT JOIN kfc.ticket t ON t.pedido=m.pedido
        WHERE m.celular=@celular ORDER BY m.creado DESC`);
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  router.post("/socios/:celular", ...admin, async (req, res, next) => {
    const nombre = typeof req.body?.nombre === "string" ? req.body.nombre.trim() : "";
    if (!/^[0-9]{7,15}$/.test(req.params.celular) || (nombre && !require("./validaciones").nombreValido(nombre)))
      return res.status(400).json({ error: "Escribe un nombre válido o déjalo vacío." });
    try {
      const r = await (await solicitud(req)).input("celular", sql.NVarChar(255), req.params.celular)
        .input("nombre", sql.NVarChar(255), nombre || null).query("UPDATE kfc.socio SET nombre=@nombre WHERE celular=@celular; SELECT @@ROWCOUNT AS n");
      if (!r.recordset[0].n) return res.status(404).json({ error: "Socio no encontrado." });
      res.json({ mensaje: "Socio actualizado." });
    } catch (error) { next(error); }
  });

  router.get("/inventario", ...admin, async (req, res, next) => {
    try { res.json(await ops.listarInventario(await obtenerConexion(), sql, req.personal.sucursal)); }
    catch (error) { next(error); }
  });

  router.post("/inventario", ...admin, async (req, res, next) => {
    const { sku, tipo, cantidad, minimo, motivo } = req.body || {};
    if (!ops.validarAjuste({ sku, tipo, cantidad, minimo, motivo })) return res.status(400).json({ error: "Revisa el producto, el tipo de movimiento y la cantidad." });
    try {
      const existencias = await ops.ajustarInventario(await obtenerConexion(), sql,
        { sucursal: req.personal.sucursal, sku, tipo, cantidad, minimo, motivo, cuenta: req.personal.id });
      res.json({ existencias });
    } catch (error) { ops.responderError(res, error, next); }
  });

  router.get("/inventario/movimientos", ...admin, async (req, res, next) => {
    try {
      const r = await (await solicitud(req)).query(`SELECT TOP (30) m.creado,m.sku,p.nombre,m.tipo,m.cantidad,m.motivo
        FROM kfc.movimiento_inventario m JOIN kfc.producto p ON p.sku=m.sku WHERE m.sucursal=@sucursal ORDER BY m.creado DESC`);
      res.json(r.recordset);
    } catch (error) { next(error); }
  });

  router.get("/promociones", ...admin, async (req, res, next) => {
    try { res.json(await ops.listarPromociones(await obtenerConexion(), sql, req.personal.sucursal)); }
    catch (error) { next(error); }
  });

  router.post("/categorias/:codigo/estado", ...admin, async (req, res, next) => {
    if (!codigoValido(req.params.codigo) || typeof req.body?.activa !== "boolean") return res.status(400).json({ error: "Datos inválidos." });
    try {
      await (await solicitud(req)).input("codigo", sql.VarChar(64), req.params.codigo).input("activa", sql.Bit, req.body.activa).query(`
        SET XACT_ABORT ON; BEGIN TRANSACTION;
        IF EXISTS(SELECT 1 FROM kfc.categoria_producto cp WITH(UPDLOCK,HOLDLOCK) JOIN kfc.oferta o WITH(UPDLOCK,HOLDLOCK) ON o.sku=cp.sku WHERE cp.categoria=@codigo AND o.sucursal<>@sucursal)
          THROW 51727,'Categoría compartida.',1;
        UPDATE kfc.categoria SET activa=@activa WHERE codigo=@codigo;
        IF @@ROWCOUNT=0 THROW 51724,'Categoría inexistente.',1;
        COMMIT;`);
      res.json({ mensaje: "Categoría actualizada." });
    } catch (error) {
      if (error.number === 51727) return res.status(409).json({ error: "La categoría se comparte con otra sucursal." });
      if (error.number === 51724) return res.status(404).json({ error: "Categoría no encontrada." });
      next(error);
    }
  });

  router.post("/categorias", ...admin, async (req, res, next) => {
    const { codigo, nombre, imagen, nuevo } = req.body || {};
    if (!codigoValido(codigo) || !textoValido(nombre) || typeof nuevo !== "boolean" ||
      typeof imagen !== "string" || !/^menu\/[a-zA-Z0-9_-]+\.(png|jpg|jpeg|webp)$/.test(imagen)) {
      return res.status(400).json({ error: "Revisa el código, nombre e imagen de la categoría." });
    }
    try {
      await fs.access(path.join(__dirname, "..", "public", imagen));
      await (await solicitud(req)).input("codigo", sql.VarChar(64), codigo)
        .input("nombre", sql.NVarChar(255), nombre.trim()).input("imagen", sql.VarChar(255), imagen)
        .input("nuevo", sql.Bit, nuevo).query(`SET XACT_ABORT ON; BEGIN TRANSACTION;
          IF @nuevo=1 BEGIN
            IF EXISTS(SELECT 1 FROM kfc.categoria WITH(UPDLOCK,HOLDLOCK) WHERE codigo=@codigo) THROW 51730,'Categoría existente.',1;
            DECLARE @orden int=(SELECT COALESCE(MAX(orden),0)+1 FROM kfc.categoria WITH(UPDLOCK,HOLDLOCK));
            INSERT kfc.categoria(codigo,nombre,imagen,orden,activa) VALUES(@codigo,@nombre,@imagen,@orden,1);
          END ELSE BEGIN
            IF EXISTS(SELECT 1 FROM kfc.categoria_producto cp WITH(UPDLOCK,HOLDLOCK) JOIN kfc.oferta o WITH(UPDLOCK,HOLDLOCK) ON o.sku=cp.sku WHERE cp.categoria=@codigo AND o.sucursal<>@sucursal)
              THROW 51727,'Categoría compartida.',1;
            UPDATE kfc.categoria SET nombre=@nombre,imagen=@imagen WHERE codigo=@codigo;
            IF @@ROWCOUNT=0 THROW 51724,'Categoría inexistente.',1;
          END;
          COMMIT;`);
      res.json({ mensaje: "Categoría guardada." });
    } catch (error) {
      if (error.code === "ENOENT") return res.status(400).json({ error: "La imagen no existe." });
      if ([2601, 2627, 51730].includes(error.number)) return res.status(409).json({ error: "Ya existe una categoría con ese código o nombre." });
      if (error.number === 51724) return res.status(404).json({ error: "Categoría no encontrada." });
      if (error.number === 51727) return res.status(409).json({ error: "La categoría se comparte con otra sucursal." });
      next(error);
    }
  });
  return router;
};
