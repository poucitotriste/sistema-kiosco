"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const v = require("../src/validaciones");

test("cédula ecuatoriana: dígito verificador, provincia y tercer dígito", () => {
  assert.equal(v.cedulaValida("1710034065"), true);
  assert.equal(v.cedulaValida("1710034066"), false, "verificador incorrecto");
  assert.equal(v.cedulaValida("2510034065"), false, "provincia 25 no existe");
  assert.equal(v.cedulaValida("1760034065"), false, "tercer dígito 6 no es cédula");
  assert.equal(v.cedulaValida("171003406"), false);
  assert.equal(v.cedulaValida("17100340650"), false);
  assert.equal(v.cedulaValida("17100a4065"), false);
  assert.equal(v.cedulaValida("0000000000"), false);
});

test("RUC: persona natural, sociedad privada y entidad pública", () => {
  assert.equal(v.rucValido("1710034065001"), true, "natural");
  assert.equal(v.rucValido("1710034065000"), false, "establecimiento 000");
  assert.equal(v.rucValido("1710034066001"), false, "cédula inválida");
  assert.equal(v.rucValido("1790016919001"), true, "sociedad privada");
  assert.equal(v.rucValido("1790016918001"), false);
  assert.equal(v.rucValido("1760001040001"), true, "entidad pública");
  assert.equal(v.rucValido("1760001050001"), false);
  assert.equal(v.rucValido("1770016919001"), false, "tercer dígito 7");
  assert.equal(v.rucValido("171003406500"), false);
  assert.equal(v.documentoValido("CEDULA", "1710034065"), true);
  assert.equal(v.documentoValido("RUC", "1710034065"), false);
  assert.equal(v.documentoValido("OTRO", "1710034065"), false);
});

test("teléfono, correo, nombre y dirección", () => {
  for (const t of ["0991234567", "099 123 4567", "+593991234567", "593991234567", "022345678", "02-234-5678"]) assert.equal(v.telefonoValido(t), true, t);
  for (const t of ["12345", "0891234567", "09912345", "+5939912345678", "abc", "0191234567"]) assert.equal(v.telefonoValido(t), false, t);
  assert.equal(v.movilValido("0991234567"), true);
  assert.equal(v.movilValido("022345678"), false);
  assert.equal(v.normalizarTelefono("+593 99 123 4567"), "0991234567");
  assert.equal(v.emailValido("ana.perez@correo.com"), true);
  for (const e of ["ana@", "ana@correo", "@correo.com", "a b@c.com", "ana@correo..com"]) assert.equal(v.emailValido(e), false, e);
  assert.equal(v.nombreValido("María José Pérez"), true);
  assert.equal(v.nombreValido("Comercial O'Brien & Hijos S.A."), true);
  for (const n of ["", "ab", "12", "<script>", "   ", "1 2 3"]) assert.equal(v.nombreValido(n), false, JSON.stringify(n));
  assert.equal(v.direccionValida("Av. Amazonas N24-15"), true);
  assert.equal(v.direccionValida("abc"), false);
});
