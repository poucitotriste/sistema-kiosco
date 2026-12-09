"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const tls = require("node:tls");
const path = require("node:path");
const fs = require("node:fs");
const os = require("node:os");

test("la CA adicional solo se usa en AWS y conserva la validacion TLS", async (t) => {
  const carpeta = fs.mkdtempSync(path.join(os.tmpdir(), "kfc-ca-test-"));
  const archivoCA = path.join(carpeta, "ca.pem");
  fs.writeFileSync(archivoCA, tls.rootCertificates[0]);
  t.after(() => { fs.unlinkSync(archivoCA); fs.rmdirSync(carpeta); });
  process.env.DB_AUTENTICACION = "sql";
  process.env.DB_AWS_SERVIDOR = "aws.example.invalid";
  process.env.DB_AWS_USUARIO = "prueba";
  process.env.DB_AWS_CLAVE = "prueba";
  process.env.DB_AWS_CA_CERT = archivoCA;
  process.env.DB_AZURE_SERVIDOR = "azure.example.invalid";
  process.env.DB_AZURE_USUARIO = "prueba";
  process.env.DB_AZURE_CLAVE = "prueba";
  class Pool {
    constructor(config) { this.config = config; }
    on() { return this; }
    connect() { return Promise.resolve(this); }
  }
  const driverPath = require.resolve("mssql");
  require.cache[driverPath] = { id: driverPath, filename: driverPath, loaded: true, exports: { ConnectionPool: Pool } };
  const { obtenerConexionSucursal } = require("../src/conexion");
  const aws = (await obtenerConexionSucursal("073")).config.options;
  const azure = (await obtenerConexionSucursal("072")).config.options;
  assert.equal(aws.encrypt, true);
  assert.equal(aws.trustServerCertificate, false);
  assert.ok(aws.cryptoCredentialsDetails.ca.length > 1);
  assert.doesNotThrow(() => tls.createSecureContext(aws.cryptoCredentialsDetails));
  assert.equal(azure.trustServerCertificate, false);
  assert.equal(azure.cryptoCredentialsDetails, undefined);
});
