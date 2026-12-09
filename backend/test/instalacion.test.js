"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const { spawnSync } = require("node:child_process");
const path = require("node:path");

for (const codigo of ["071", "072", "073"]) {
  test(`instalacion ${codigo}: controlador, base y kiosco propios`, () => {
    const programa = `
      const assert = require('node:assert/strict');
      const modulo = require('node:module');
      const original = modulo._load;
      let kioscoActivo = true;
      function driver(nombre) {
        return { nombre, VarChar: () => 'varchar', ConnectionPool: class {
          constructor(config) { this.config = config; this.driver = nombre; }
          on() { return this; }
          connect() { return Promise.resolve(this); }
          request() { const params = {}; return {
            input(k,t,v) { params[k]=v; return this; },
            query() { return Promise.resolve({recordset: kioscoActivo && params.sucursal === process.env.SUCURSAL_INSTALACION && params.kiosco === 'TEST-KIOSCO' ? [{codigo:'TEST-KIOSCO'}] : []}); }
          }; }
        }};
      }
      const local=driver('windows'), remoto=driver('sql');
      modulo._load=function(nombre,...resto) {
        if(nombre==='mssql/msnodesqlv8') return local;
        if(nombre==='mssql') return remoto;
        return original.call(this,nombre,...resto);
      };
      const c=require('./src/conexion');
      c.obtenerConexion().then(async pool => {
        assert.equal(c.sucursalActiva, process.env.SUCURSAL_INSTALACION);
        assert.equal(c.kioscoActivo, 'TEST-KIOSCO');
        assert.equal(pool.driver, process.env.SUCURSAL_INSTALACION==='071'?'windows':'sql');
        assert.equal(c.sql, process.env.SUCURSAL_INSTALACION==='071'?local:remoto);
        assert.equal(pool.config.database, {'071':'KFC_Local','072':'KFC_Azure','073':'KFC_AWS'}[c.sucursalActiva]);
        kioscoActivo = false;
        await assert.rejects(c.obtenerConexion(), /kiosco activo/);
      }).catch(error => { console.error(error.message); process.exitCode=1; });`;
    const resultado = spawnSync(process.execPath, ["-e", programa], {
      cwd: path.resolve(__dirname, ".."), encoding: "utf8", env: {
        ...process.env, SUCURSAL_INSTALACION: codigo, KIOSCO_INSTALACION: "TEST-KIOSCO",
        DB_AUTENTICACION: "windows", DB_NOMBRE: "KFC_Local", DB_SERVIDOR: "localhost",
        DB_AZURE_SERVIDOR: "azure.example.invalid", DB_AZURE_NOMBRE: "KFC_Azure", DB_AZURE_USUARIO: "test", DB_AZURE_CLAVE: "test",
        DB_AWS_SERVIDOR: "aws.example.invalid", DB_AWS_NOMBRE: "KFC_AWS", DB_AWS_USUARIO: "test", DB_AWS_CLAVE: "test", DB_AWS_CA_CERT: "",
      },
    });
    assert.equal(resultado.status, 0, resultado.stderr);
  });
}
