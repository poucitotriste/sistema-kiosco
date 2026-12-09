"use strict";

const env = process.env;
const fs = require("node:fs");
const path = require("node:path");
const tls = require("node:tls");
const autenticacion = (env.DB_AUTENTICACION || "windows").toLowerCase();
if (!["windows", "sql"].includes(autenticacion)) {
  throw new Error("DB_AUTENTICACION debe ser windows o sql.");
}

const sucursalActiva = env.SUCURSAL_INSTALACION?.trim() || "071";
if (!["071", "072", "073"].includes(sucursalActiva)) {
  throw new Error("SUCURSAL_INSTALACION debe ser 071, 072 o 073.");
}
const sqlRemoto = require("mssql");
let sqlLocal;
function obtenerDriverLocal() {
  if (!sqlLocal) sqlLocal = autenticacion === "windows" ? require("mssql/msnodesqlv8") : sqlRemoto;
  return sqlLocal;
}
const sql = sucursalActiva === "071" ? obtenerDriverLocal() : sqlRemoto;

function puertoValido(valor, nombre) {
  if (!valor) return undefined;
  const puerto = Number(valor);
  if (!Number.isInteger(puerto) || puerto < 1 || puerto > 65535) {
    throw new Error(`${nombre} debe ser un puerto entre 1 y 65535.`);
  }
  return puerto;
}

function configLocal() {
  const [servidor, instancia] = (env.DB_SERVIDOR?.trim() || "localhost").split("\\");
  const puerto = puertoValido(env.DB_PUERTO, "DB_PUERTO");
  if (instancia && puerto) throw new Error("Configura una instancia en DB_SERVIDOR o un DB_PUERTO.");
  const config = {
    server: servidor, database: env.DB_NOMBRE || "KFC_Local",
    connectionTimeout: 5000, requestTimeout: 8000,
    pool: { max: 4, min: 0, acquireTimeoutMillis: 8000 },
    options: { encrypt: true, trustServerCertificate: env.DB_CONFIAR_CERTIFICADO === "true", ...(instancia && { instanceName: instancia }) },
    ...(puerto && { port: puerto }),
  };
  if (autenticacion === "windows") {
    config.driver = env.DB_ODBC_DRIVER || "ODBC Driver 18 for SQL Server";
    config.options.trustedConnection = true;
    if (config.options.trustServerCertificate) config.beforeConnect = (opciones) => { opciones.conn_str += ";TrustServerCertificate=Yes"; };
  } else {
    if (!env.DB_USUARIO || !env.DB_CLAVE) throw new Error("Completa DB_USUARIO y DB_CLAVE para autenticacion SQL local.");
    config.user = env.DB_USUARIO;
    config.password = env.DB_CLAVE;
  }
  return config;
}

function configRemota(prefijo, base) {
  const servidor = env[`DB_${prefijo}_SERVIDOR`]?.trim();
  const usuario = env[`DB_${prefijo}_USUARIO`];
  const clave = env[`DB_${prefijo}_CLAVE`];
  if (!servidor || !usuario || !clave) {
    const error = new Error(`Falta configurar la conexion ${prefijo}.`);
    error.code = "KFC_CONFIG";
    throw error;
  }
  const puerto = puertoValido(env[`DB_${prefijo}_PUERTO`], `DB_${prefijo}_PUERTO`) || 1433;
  const rutaCA = prefijo === "AWS" ? env.DB_AWS_CA_CERT?.trim() : undefined;
  let cryptoCredentialsDetails;
  if (rutaCA) {
    const pem = fs.readFileSync(path.resolve(__dirname, "..", rutaCA), "utf8");
    if (!pem.includes("-----BEGIN CERTIFICATE-----")) {
      throw new Error("El archivo de CA de AWS no contiene certificados PEM.");
    }
    cryptoCredentialsDetails = { ca: [...tls.getCACertificates("default"), pem] };
  }
  return {
    server: servidor, port: puerto, database: env[`DB_${prefijo}_NOMBRE`]?.trim() || base,
    user: usuario, password: clave,
    connectionTimeout: 5000, requestTimeout: 8000,
    pool: { max: 4, min: 0, acquireTimeoutMillis: 8000 },
    options: { encrypt: true, trustServerCertificate: false, ...(cryptoCredentialsDetails && { cryptoCredentialsDetails }) },
  };
}

const sucursales = Object.freeze({
  "071": { codigo: "071", kiosco: (sucursalActiva === "071" && env.KIOSCO_INSTALACION?.trim()) || env.KIOSCO_CODIGO?.trim() || "K071KIOSK02", get driver() { return obtenerDriverLocal(); }, config: configLocal },
  "072": { codigo: "072", kiosco: (sucursalActiva === "072" && env.KIOSCO_INSTALACION?.trim()) || env.KIOSCO_072_CODIGO?.trim() || "K072KIOSK01", driver: sqlRemoto, config: () => configRemota("AZURE", "KFC_Azure") },
  "073": { codigo: "073", kiosco: (sucursalActiva === "073" && env.KIOSCO_INSTALACION?.trim()) || env.KIOSCO_073_CODIGO?.trim() || "K073KIOSK01", driver: sqlRemoto, config: () => configRemota("AWS", "KFC_AWS") },
});
const conexiones = new Map();

function obtenerSucursal(codigo) {
  return Object.hasOwn(sucursales, codigo) ? sucursales[codigo] : undefined;
}

function obtenerConexionSucursal(codigo) {
  const sucursal = obtenerSucursal(codigo);
  if (!sucursal) return Promise.reject(new Error("Sucursal no configurada."));
  if (!conexiones.has(codigo)) {
    let pool;
    try {
      pool = new sucursal.driver.ConnectionPool(sucursal.config());
    } catch (error) {
      return Promise.reject(error);
    }
    pool.on("error", () => {
      if (conexiones.get(codigo)?.pool === pool) conexiones.delete(codigo);
      console.error(`Error de conexion SQL para sucursal ${codigo}.`);
    });
    const entrada = { pool };
    entrada.promesa = pool.connect().catch((error) => {
      if (conexiones.get(codigo) === entrada) conexiones.delete(codigo);
      throw error;
    });
    conexiones.set(codigo, entrada);
  }
  return conexiones.get(codigo).promesa;
}

async function obtenerConexion() {
  const pool = await obtenerConexionSucursal(sucursalActiva);
  const r = await pool.request()
    .input("sucursal", sql.VarChar(3), sucursalActiva)
    .input("kiosco", sql.VarChar(64), sucursales[sucursalActiva].kiosco)
    .query("SELECT codigo FROM kfc.kiosco WHERE sucursal=@sucursal AND codigo=@kiosco AND activo=1");
  if (r.recordset.length !== 1) throw new Error("El kiosco activo no pertenece a la sucursal configurada.");
  return pool;
}
module.exports = { obtenerConexion, obtenerConexionSucursal, obtenerSucursal, sucursalActiva, kioscoActivo: sucursales[sucursalActiva].kiosco, sql };
