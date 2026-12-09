"use strict";

const readline = require("node:readline/promises");
const { stdin, stdout } = require("node:process");
const { obtenerConexion, sql, sucursalActiva } = require("./conexion");
const { crearHashTemporal } = require("./claves");

// Uso: node src/primer-administrador.js [ADMINISTRADOR|ADMIN_GLOBAL] [usuario] [nombre] [sucursal]
const ROL = process.argv[2] || "ADMINISTRADOR";
if (!["ADMINISTRADOR", "ADMIN_GLOBAL"].includes(ROL)) throw new Error("Rol no valido.");

async function iniciar() {
  if (process.argv.length >= 6) return crear(process.argv[3].trim().toLowerCase(), process.argv[4].trim(), process.argv[5].trim());
  const entrada = readline.createInterface({ input: stdin, output: stdout });
  let usuario, nombre, sucursal;
  try {
    usuario = (await entrada.question("Usuario del administrador: ")).trim().toLowerCase();
    nombre = (await entrada.question("Nombre inicial: ")).trim();
    sucursal = (await entrada.question("Código de sucursal: ")).trim();
  } finally {
    entrada.close();
  }
  return crear(usuario, nombre, sucursal);
}

async function crear(usuario, nombre, sucursal) {
  if (!/^[a-z0-9._-]{3,64}$/.test(usuario) || !nombre || nombre.length > 255 || !/^[A-Za-z0-9]{1,3}$/.test(sucursal)) {
    throw new Error("Revisa el usuario, el nombre y la sucursal.");
  }
  if (sucursal !== sucursalActiva) throw new Error("El código debe corresponder a la sucursal de esta instalación.");
  const hash = await crearHashTemporal();
  const pool = await obtenerConexion();
  try {
    await pool.request()
      .input("usuario", sql.VarChar(64), usuario)
      .input("nombre", sql.NVarChar(255), nombre)
      .input("sucursal", sql.VarChar(3), sucursal)
      .input("hash", sql.VarChar(255), hash)
      .input("rol", sql.VarChar(20), ROL)
      .batch(`
        SET XACT_ABORT ON;
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM kfc.cuenta_personal WITH (UPDLOCK, HOLDLOCK) WHERE rol=@rol)
          THROW 51701, 'Ya existe un administrador.', 1;
        IF NOT EXISTS (SELECT 1 FROM kfc.sucursal WHERE codigo=@sucursal)
          THROW 51702, 'Sucursal inexistente.', 1;
        INSERT kfc.cuenta_personal(usuario,nombre,sucursal,rol,clave_hash,actualizacion_pendiente)
        VALUES(@usuario,@nombre,@sucursal,@rol,@hash,1);
        COMMIT;
      `);
    console.log(ROL + " creado. Debe actualizar sus datos al iniciar sesión.");
  } finally {
    await pool.close();
  }
}

iniciar().catch((error) => {
  console.error(error.number === 51701 ? "Ya existe un administrador." :
    error.number === 51702 ? "La sucursal no existe." : "No se pudo crear el administrador. Revisa la configuración y la migración SQL.");
  process.exitCode = 1;
});
