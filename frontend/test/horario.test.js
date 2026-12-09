import test from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { formatearInstante } from "../src/horario.js";

test("el mismo instante se muestra una sola vez en la zona de la sucursal", () => {
  const opciones = { dateStyle: "short", timeStyle: "medium" };
  const utc = formatearInstante("2026-12-09T05:00:00.000Z", "America/Guayaquil", opciones);
  const conOffset = formatearInstante("2026-12-09T00:00:00-05:00", "America/Guayaquil", opciones);
  assert.equal(utc, conOffset);
  assert.match(utc, /9\/12\/26/);
  assert.notEqual(formatearInstante("2026-12-09T04:59:59Z", "America/Guayaquil", opciones), utc);
  assert.equal(formatearInstante("2026-12-09T00:00:00", "America/Guayaquil"), "—");
});

test("la representacion no depende de la zona del equipo", () => {
  const programa = `import { formatearInstante } from './src/horario.js'; console.log(formatearInstante('2026-12-09T05:00:00Z','America/Guayaquil'));`;
  const ejecutar = (TZ) => spawnSync(process.execPath, ["--input-type=module", "-e", programa], { cwd: process.cwd(), env: { ...process.env, TZ }, encoding: "utf8" });
  const utc = ejecutar("UTC"), tokio = ejecutar("Asia/Tokyo");
  assert.equal(utc.status, 0);
  assert.equal(tokio.status, 0);
  assert.equal(utc.stdout, tokio.stdout);
});
