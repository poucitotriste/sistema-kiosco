import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import * as f from "../src/validaciones.js";

const b = createRequire(import.meta.url)("../../backend/src/validaciones.js");
const casos = {
  documentos: [["CEDULA", "1710034065"], ["CEDULA", "1710034066"], ["CEDULA", "2510034065"], ["RUC", "1710034065001"], ["RUC", "1710034065000"], ["RUC", "1790016919001"], ["RUC", "1790016918001"], ["RUC", "1760001040001"], ["RUC", "1760001050001"], ["RUC", "1770016919001"]],
  telefonos: ["0991234567", "+593991234567", "022345678", "12345", "0891234567", "abc"],
  correos: ["ana.perez@correo.com", "ana@", "a b@c.com"],
  nombres: ["María José Pérez", "ab", "<script>", "Comercial O'Brien & Hijos S.A."],
};
test("el frontend valida igual que el backend", () => {
  for (const [t, d] of casos.documentos) assert.equal(f.documentoValido(t, d), b.documentoValido(t, d), `${t} ${d}`);
  for (const t of casos.telefonos) assert.equal(f.telefonoValido(t), b.telefonoValido(t), t);
  for (const e of casos.correos) assert.equal(f.emailValido(e), b.emailValido(e), e);
  for (const n of casos.nombres) assert.equal(f.nombreValido(n), b.nombreValido(n), n);
  assert.equal(f.documentoValido("RUC", "1790016919001"), true);
  assert.equal(f.documentoValido("CEDULA", "1710034066"), false);
});
