// Mismas validaciones que backend/src/validaciones.js (se prueban con los mismos casos).
// Cédula, RUC, teléfono, correo y nombre para Ecuador.

const soloDigitos = (v) => typeof v === "string" && /^[0-9]+$/.test(v);

function provinciaValida(documento) {
  const provincia = Number(documento.slice(0, 2));
  return (provincia >= 1 && provincia <= 24) || provincia === 30;
}

// Cédula: 10 dígitos, provincia 01-24 o 30, tercer dígito menor a 6 y dígito verificador por módulo 10.
function cedulaValida(valor) {
  if (!soloDigitos(valor) || valor.length !== 10 || !provinciaValida(valor) || Number(valor[2]) > 5) return false;
  let suma = 0;
  for (let i = 0; i < 9; i++) {
    let p = Number(valor[i]) * (i % 2 === 0 ? 2 : 1);
    if (p > 9) p -= 9;
    suma += p;
  }
  return (10 - (suma % 10)) % 10 === Number(valor[9]);
}

function modulo11(digitos, coeficientes, verificador) {
  const suma = coeficientes.reduce((t, c, i) => t + c * Number(digitos[i]), 0);
  const resto = suma % 11;
  const esperado = resto === 0 ? 0 : 11 - resto;
  return esperado !== 10 && esperado === Number(verificador);
}

// RUC: 13 dígitos. Persona natural (tercer dígito 0-5), entidad pública (6) o sociedad privada (9).
function rucValido(valor) {
  if (!soloDigitos(valor) || valor.length !== 13 || !provinciaValida(valor)) return false;
  const tercero = Number(valor[2]);
  if (tercero <= 5) return cedulaValida(valor.slice(0, 10)) && Number(valor.slice(10)) >= 1;
  if (tercero === 9) return modulo11(valor, [4, 3, 2, 7, 6, 5, 4, 3, 2], valor[9]) && Number(valor.slice(10)) >= 1;
  if (tercero === 6) return modulo11(valor, [3, 2, 7, 6, 5, 4, 3, 2], valor[8]) && Number(valor.slice(9)) >= 1;
  return false;
}

const documentoValido = (tipo, valor) => (tipo === "CEDULA" ? cedulaValida(valor) : tipo === "RUC" ? rucValido(valor) : false);

// Quita espacios y guiones. Acepta +593 y 593 al inicio y devuelve el número nacional con 0 inicial.
function normalizarTelefono(valor) {
  if (typeof valor !== "string") return "";
  let t = valor.replace(/[\s()-]/g, "");
  if (t.startsWith("+593")) t = "0" + t.slice(4);
  else if (/^593[0-9]{9}$/.test(t)) t = "0" + t.slice(3);
  return t;
}
// Móvil: 09 + 8 dígitos. Fijo: 0 + código de provincia (2-7) + 7 dígitos.
const movilValido = (v) => /^09[0-9]{8}$/.test(normalizarTelefono(v));
const telefonoValido = (v) => movilValido(v) || /^0[2-7][0-9]{7}$/.test(normalizarTelefono(v));
const emailValido = (v) => typeof v === "string" && v.length <= 150 && /^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$/.test(v);
// Nombre o razón social: al menos 3 caracteres con 2 letras, sin símbolos raros.
const nombreValido = (v) => typeof v === "string" && v.trim().length >= 3 && v.length <= 255 &&
  /^[\p{L}\p{N}][\p{L}\p{M}\p{N} .,'&\-]*$/u.test(v.trim()) && (v.match(/\p{L}/gu) || []).length >= 2;
const direccionValida = (v) => typeof v === "string" && v.trim().length >= 5 && v.length <= 255;

export { cedulaValida, rucValido, documentoValido, normalizarTelefono, movilValido, telefonoValido, emailValido, nombreValido, direccionValida };

// Mensajes para mostrar junto a cada campo. Devuelven "" cuando el valor es correcto.
export function mensajeDocumento(tipo, valor) {
  const v = valor.trim();
  const largo = tipo === "RUC" ? 13 : 10;
  if (!v) return tipo === "RUC" ? "Escribe el RUC." : "Escribe la cédula.";
  if (!/^[0-9]+$/.test(v)) return "Usa solo números.";
  if (v.length < largo) return `Faltan ${largo - v.length} dígito${largo - v.length === 1 ? "" : "s"}: debe tener ${largo}.`;
  if (v.length > largo) return `Sobran dígitos: debe tener ${largo}.`;
  return documentoValido(tipo, v) ? "" : tipo === "RUC" ? "Este RUC no es válido. Revisa los números." : "Esta cédula no es válida. Revisa los números.";
}
export const mensajeNombre = (v) => (nombreValido(v) ? "" : v.trim() ? "Escribe un nombre válido, con al menos 3 caracteres." : "Escribe el nombre o la razón social.");
export const mensajeTelefono = (v, obligatorio = false) => (!v.trim() ? (obligatorio ? "Escribe tu número de celular." : "") : telefonoValido(v) ? "" : "Escribe un teléfono válido, por ejemplo 0991234567.");
export const mensajeCelular = (v) => (!v.trim() ? "Escribe tu número de celular." : movilValido(v) ? "" : "Escribe un celular de 10 dígitos que empiece con 09.");
export const mensajeCorreo = (v) => (!v.trim() || emailValido(v.trim()) ? "" : "Escribe un correo válido, por ejemplo nombre@correo.com.");
export const mensajeDireccion = (v) => (!v.trim() || direccionValida(v) ? "" : "Escribe la dirección completa (mínimo 5 caracteres).");
export function erroresFactura(d) {
  const e = { documento: mensajeDocumento(d.tipo, d.documento), nombre: mensajeNombre(d.nombre), direccion: mensajeDireccion(d.direccion), telefono: mensajeTelefono(d.telefono), email: mensajeCorreo(d.email) };
  return Object.fromEntries(Object.entries(e).filter(([, m]) => m));
}
