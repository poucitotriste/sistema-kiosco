"use strict";

const express = require("express");
const path = require("node:path");
const { crearRutasMenu } = require("./menu.js");
const pedidos = require("./pedidos.js");
const flujo = require("./flujo.js");
const personal = require("./personal.js");
const { protegerPedido } = require("./acceso-pedido.js");

const app = express();
const puerto = Number(process.env.API_PUERTO || 3000);

app.disable("x-powered-by");
app.use("/api/personal", personal);
app.use("/api/pedidos/:id", protegerPedido);
app.use(pedidos);
app.use(flujo);
app.use("/menu", express.static(path.join(__dirname, "..", "public", "menu")));

app.get("/api/salud", (_req, res) => {
  res.json({ servidor: "activo" });
});

app.use(crearRutasMenu());

app.listen(puerto, "127.0.0.1", () => {
  console.log(`API del kiosco en http://127.0.0.1:${puerto}/api/menu`);
});
