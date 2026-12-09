"use strict";

const express = require("express");
const { createHash, randomBytes } = require("node:crypto");
const { obtenerConexion, sql, sucursalActiva } = require("./conexion");
const { zonaDeSucursal } = require("./horario");
const { claveValida, crearHash, crearHashTemporal, verificarClave } = require("./claves");

const router = express.Router();
const intentosIP = new Map();
const hashFalso = crearHashTemporal();
const cookieNombre = sucursalActiva === "071" ? "kfc_personal" : `kfc_personal_${sucursalActiva}`;
const usuarioValido = (valor) => typeof valor === "string" && /^[a-z0-9._-]{3,64}$/.test(valor);
const nombreValido = (valor) => typeof valor === "string" && valor.trim().length > 0 && valor.trim().length <= 255;
const hashToken = (token) => createHash("sha256").update(token).digest();

router.use(express.json({ limit: "8kb" }));
router.use((req, res, next) => {
  res.set("Cache-Control", "no-store");
  if (req.method !== "GET" && req.get("X-Kiosco-Request") !== "1") {
    return res.status(403).json({ error: "Solicitud no autorizada." });
  }
  next();
});

function limitar(req, res, next) {
  const ahora = Date.now();
  for (const [ip, registro] of intentosIP) {
    if (registro.hasta <= ahora) intentosIP.delete(ip);
  }
  const registro = intentosIP.get(req.ip) || { cantidad: 0, hasta: ahora + 60000 };
  registro.cantidad++;
  intentosIP.set(req.ip, registro);
  if (registro.cantidad > 10) return res.status(429).json({ error: "Demasiados intentos. Espera un minuto." });
  next();
}

function fijarCookie(res, token) {
  res.cookie(cookieNombre, token, { httpOnly: true, sameSite: "strict", secure: process.env.NODE_ENV === "production", path: "/api/personal", maxAge: 8 * 60 * 60 * 1000 });
}

async function sesion(req, res, next) {
  const cookie = (req.headers.cookie || "").split(";").map((v) => v.trim()).find((v) => v.startsWith(cookieNombre + "="));
  const token = cookie?.slice(cookieNombre.length + 1);
  if (!token || !/^[a-f0-9]{64}$/.test(token)) return res.status(401).json({ error: "Inicia sesión para continuar." });
  try {
    const pool = await obtenerConexion();
    const { recordset } = await pool.request().input("token", sql.Binary(32), hashToken(token)).input("sucursal", sql.VarChar(3), sucursalActiva).query(`
      SELECT c.id,c.usuario,c.nombre,c.rol,c.sucursal,c.actualizacion_pendiente
      FROM kfc.sesion_personal s JOIN kfc.cuenta_personal c ON c.id=s.cuenta
      WHERE s.token_hash=@token AND s.expira>SYSUTCDATETIME() AND c.activa=1 AND c.sucursal=@sucursal`);
    if (!recordset.length) return res.status(401).json({ error: "La sesión terminó. Inicia sesión de nuevo." });
    req.personal = { ...recordset[0], zonaHoraria: zonaDeSucursal(sucursalActiva) };
    req.tokenHash = hashToken(token);
    next();
  } catch (error) { next(error); }
}

function actualizada(req, res, next) {
  if (req.personal.actualizacion_pendiente) return res.status(403).json({ error: "Actualiza tu nombre y contraseña antes de continuar.", actualizacionPendiente: true });
  next();
}

// El administrador global también cumple todo lo que exige un ADMINISTRADOR (en la sucursal 071).
function rol(requerido) {
  return (req, res, next) => req.personal.rol === requerido || (requerido === "ADMINISTRADOR" && req.personal.rol === "ADMIN_GLOBAL")
    ? next()
    : res.status(403).json({ error: "Tu cuenta no tiene acceso a esta función." });
}

router.post("/entrar", limitar, async (req, res, next) => {
  const usuario = typeof req.body?.usuario === "string" ? req.body.usuario.trim().toLowerCase() : "";
  const clave = req.body?.clave;
  if (!usuarioValido(usuario) || typeof clave !== "string" || clave.length > 128) return res.status(400).json({ error: "Revisa el usuario y la contraseña." });
  try {
    const pool = await obtenerConexion();
    const { recordset } = await pool.request().input("usuario", sql.VarChar(64), usuario).input("sucursal", sql.VarChar(3), sucursalActiva).query(`
      SELECT id,clave_hash,activa, CASE WHEN bloqueada_hasta>SYSUTCDATETIME() THEN 1 ELSE 0 END bloqueada
      FROM kfc.cuenta_personal WHERE usuario=@usuario AND sucursal=@sucursal`);
    const cuenta = recordset[0];
    const correcta = await verificarClave(clave, cuenta?.clave_hash || await hashFalso);
    if (!cuenta || !cuenta.activa || cuenta.bloqueada || !correcta) {
      if (cuenta && cuenta.activa && !cuenta.bloqueada && !correcta) {
        await pool.request().input("id", sql.UniqueIdentifier, cuenta.id).query(`
          UPDATE kfc.cuenta_personal SET intentos=CASE WHEN bloqueada_hasta<=SYSUTCDATETIME() THEN 1 ELSE intentos+1 END,
          bloqueada_hasta=CASE WHEN (CASE WHEN bloqueada_hasta<=SYSUTCDATETIME() THEN 1 ELSE intentos+1 END)>=5
            THEN DATEADD(minute,15,SYSUTCDATETIME()) ELSE NULL END WHERE id=@id`);
      }
      return res.status(401).json({ error: "Usuario o contraseña incorrectos, o cuenta temporalmente bloqueada." });
    }
    const token = randomBytes(32).toString("hex");
    await pool.request().input("id", sql.UniqueIdentifier, cuenta.id).input("token", sql.Binary(32), hashToken(token))
      .input("hash", sql.VarChar(255), cuenta.clave_hash).query(`
      SET XACT_ABORT ON;
      BEGIN TRANSACTION;
      UPDATE kfc.cuenta_personal SET intentos=0,bloqueada_hasta=NULL
      WHERE id=@id AND activa=1 AND clave_hash=@hash
        AND (bloqueada_hasta IS NULL OR bloqueada_hasta<=SYSUTCDATETIME());
      IF @@ROWCOUNT=0 THROW 51704, 'Cuenta no disponible.', 1;
      INSERT kfc.sesion_personal(token_hash,cuenta,expira) VALUES(@token,@id,DATEADD(hour,8,SYSUTCDATETIME()));
      COMMIT;`);
    fijarCookie(res, token);
    res.json({ mensaje: "Sesión iniciada." });
  } catch (error) {
    if (error.number === 51704) return res.status(401).json({ error: "Usuario o contraseña incorrectos, o cuenta temporalmente bloqueada." });
    next(error);
  }
});

router.get("/sesion", sesion, (req, res) => res.json(req.personal));
router.post("/salir", sesion, async (req, res, next) => {
  try {
    const pool = await obtenerConexion();
    await pool.request().input("token", sql.Binary(32), req.tokenHash).query("DELETE FROM kfc.sesion_personal WHERE token_hash=@token");
    res.clearCookie(cookieNombre, { path: "/api/personal", httpOnly: true, sameSite: "strict", secure: process.env.NODE_ENV === "production" });
    res.json({ mensaje: "Sesión cerrada." });
  } catch (error) { next(error); }
});

const { sincronizarClaveGlobal, avisoSincronizacion } = require("./cuenta-global");

router.post("/primer-acceso", sesion, async (req, res, next) => {
  const { nombre, clave, confirmacion } = req.body || {};
  if (!req.personal.actualizacion_pendiente) return res.status(409).json({ error: "La cuenta ya fue actualizada." });
  if (!nombreValido(nombre)) return res.status(400).json({ error: "Escribe un nombre de hasta 255 caracteres." });
  if (!claveValida(clave) || clave === "12345") return res.status(400).json({ error: "La nueva contraseña debe tener entre 12 y 128 caracteres y ser distinta de la temporal." });
  if (clave !== confirmacion) return res.status(400).json({ error: "Las contraseñas no coinciden." });
  try {
    const hash = await crearHash(clave);
    const pool = await obtenerConexion();
    await pool.request().input("id", sql.UniqueIdentifier, req.personal.id)
      .input("nombre", sql.NVarChar(255), nombre.trim()).input("hash", sql.VarChar(255), hash)
      .input("token", sql.Binary(32), req.tokenHash).query(`
        SET XACT_ABORT ON;
        BEGIN TRANSACTION;
        UPDATE kfc.cuenta_personal SET nombre=@nombre,clave_hash=@hash,actualizacion_pendiente=0
        WHERE id=@id AND activa=1 AND actualizacion_pendiente=1;
        IF @@ROWCOUNT=0 THROW 51703, 'Cuenta ya actualizada.', 1;
        DELETE FROM kfc.sesion_personal WHERE cuenta=@id AND token_hash<>@token;
        COMMIT;`);
    const fallidas = req.personal.rol === "ADMIN_GLOBAL" ? await sincronizarClaveGlobal(req.personal.usuario, nombre.trim(), hash) : [];
    res.json({ mensaje: "Datos actualizados." + avisoSincronizacion(fallidas) });
  } catch (error) {
    if (error.number === 51703) return res.status(409).json({ error: "La cuenta ya fue actualizada." });
    next(error);
  }
});

router.get("/panel/administrador", sesion, actualizada, rol("ADMINISTRADOR"), (req, res) => res.json({ nombre: req.personal.nombre, sucursal: req.personal.sucursal, rol: req.personal.rol }));
router.get("/panel/empleado", sesion, actualizada, rol("EMPLEADO"), (req, res) => res.json({ nombre: req.personal.nombre, sucursal: req.personal.sucursal, rol: req.personal.rol }));

router.post("/cuentas", sesion, actualizada, rol("ADMINISTRADOR"), async (req, res, next) => {
  const usuario = typeof req.body?.usuario === "string" ? req.body.usuario.trim().toLowerCase() : "";
  const { nombre, rol: cargo } = req.body || {};
  if (!usuarioValido(usuario) || !nombreValido(nombre) || !["ADMINISTRADOR", "EMPLEADO"].includes(cargo)) {
    return res.status(400).json({ error: "Revisa el usuario, el nombre y el rol." });
  }
  try {
    const hash = await crearHashTemporal();
    const pool = await obtenerConexion();
    await pool.request().input("usuario", sql.VarChar(64), usuario).input("nombre", sql.NVarChar(255), nombre.trim())
      .input("rol", sql.VarChar(30), cargo).input("sucursal", sql.VarChar(3), req.personal.sucursal)
      .input("hash", sql.VarChar(255), hash).query(`INSERT kfc.cuenta_personal(usuario,nombre,rol,sucursal,clave_hash,actualizacion_pendiente)
        VALUES(@usuario,@nombre,@rol,@sucursal,@hash,1)`);
    res.status(201).json({ mensaje: "Cuenta creada. Debe actualizar sus datos al iniciar sesión." });
  } catch (error) {
    if ([2601, 2627].includes(error.number)) return res.status(409).json({ error: "El usuario ya existe." });
    next(error);
  }
});

router.use(require("./global")({ sesion, actualizada, rol }));
router.use(require("./gestion-personal")({ sesion, actualizada, rol, limitar }));

router.use((error, _req, res, _next) => {
  console.error("Personal:", error.number || error.type || error.name);
  if (error.type === "entity.parse.failed") return res.status(400).json({ error: "Los datos enviados no son válidos." });
  if (error.type === "entity.too.large") return res.status(413).json({ error: "La solicitud es demasiado grande." });
  res.status(503).json({ error: "No se pudo completar la operación. Inténtalo más tarde." });
});

module.exports = router;
