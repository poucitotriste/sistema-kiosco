"use strict";

const { randomBytes, scrypt, timingSafeEqual } = require("node:crypto");
const { promisify } = require("node:util");
const derivar = promisify(scrypt);

function claveValida(clave) {
  return typeof clave === "string" && clave.length >= 12 && clave.length <= 128;
}

async function crearHash(clave) {
  if (!claveValida(clave)) throw new Error("La contraseña debe tener entre 12 y 128 caracteres.");
  const sal = randomBytes(16);
  const hash = await derivar(clave, sal, 64);
  return `scrypt:${sal.toString("hex")}:${hash.toString("hex")}`;
}

async function crearHashTemporal() {
  const sal = randomBytes(16);
  const hash = await derivar("12345", sal, 64);
  return `scrypt:${sal.toString("hex")}:${hash.toString("hex")}`;
}

async function verificarClave(clave, almacenada) {
  const partes = String(almacenada || "").split(":");
  if (typeof clave !== "string" || clave.length > 128 || partes.length !== 3 ||
      partes[0] !== "scrypt" || !/^[0-9a-f]{32}$/.test(partes[1]) ||
      !/^[0-9a-f]{128}$/.test(partes[2])) return false;
  const esperado = Buffer.from(partes[2], "hex");
  const obtenido = await derivar(clave, Buffer.from(partes[1], "hex"), esperado.length);
  return timingSafeEqual(esperado, obtenido);
}

module.exports = { claveValida, crearHash, crearHashTemporal, verificarClave };
