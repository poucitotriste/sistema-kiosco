import { useCallback, useEffect, useMemo, useState } from "react";
import { formatearInstante } from "./horario";
import { Avisos, Buscador, EstadoStock, Filtros, Modal, Paginas, ResultadosSucursales, SelectorSucursales, moneda, useAvisos, usePaginas } from "./componentes/panel.jsx";

const SUCURSALES = ["071", "072", "073"];
const PESTANAS = [["sucursales", "Sucursales"], ["precios", "Precios"], ["inventario", "Inventario"], ["promociones", "Promociones"], ["registro", "Registro"]];
const ahoraEcuador = (dias = 0) => new Date(Date.now() + dias * 864e5).toLocaleString("sv-SE", { timeZone: "America/Guayaquil" }).slice(0, 16).replace(" ", "T");
const conOffset = (valor) => `${valor}:00-05:00`;
const normal = (t) => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
const coincide = (p, q) => !q || normal(`${p.sku} ${p.nombre}`).includes(normal(q));

// ---------- Ventana: cambiar precio ----------
function ModalPrecio({ producto, estado, solicitar, cerrar, alTerminar }) {
  const precios = Object.entries(producto.sucursales).map(([c, d]) => [c, d.pvp]);
  const [valor, setValor] = useState(String(precios[0]?.[1] ?? ""));
  const [sucursales, setSucursales] = useState([...SUCURSALES]);
  const [enviando, setEnviando] = useState(false);
  const [error, setError] = useState("");
  const [resultados, setResultados] = useState(null);
  const numero = Number(valor);
  const invalido = !/^\d+(\.\d{1,2})?$/.test(valor.trim()) || numero <= 0 || numero > 999999;

  async function enviar(e) {
    e.preventDefault();
    if (enviando) return;
    if (invalido) { setError("Escribe un precio mayor a 0, con hasta dos decimales."); return; }
    if (!sucursales.length) { setError("Elige al menos una sucursal."); return; }
    setEnviando(true); setError("");
    try { const r = await solicitar("/global/precios", { sku: producto.sku, precio: numero, sucursales }); setResultados(r.resultados); alTerminar(r.resultados, `Precio de ${producto.nombre}`); }
    catch (fallo) { setError(fallo.message); } finally { setEnviando(false); }
  }
  return <Modal abierto titulo={`Cambiar precio · ${producto.nombre}`} cerrar={cerrar} bloqueado={enviando}>
    <p className="modal-ayuda">Precios actuales con IVA: {precios.map(([c, p]) => `${c} ${moneda(p)}`).join(" · ")}</p>
    {resultados ? <>
      <ResultadosSucursales resultados={resultados} />
      <div className="modal-pie"><button type="button" onClick={cerrar} autoFocus>Listo</button></div>
    </> : <form onSubmit={enviar} noValidate>
      <label className="campo">Nuevo precio con IVA (USD)
        <input autoFocus type="number" inputMode="decimal" min="0.01" max="999999" step="0.01" value={valor} onChange={(e) => { setValor(e.target.value); setError(""); }} aria-invalid={!!error} />
      </label>
      <SelectorSucursales valor={sucursales} cambiar={(s) => { setSucursales(s); setError(""); }} estado={estado} deshabilitado={enviando} />
      {error && <p role="alert" className="campo-error">{error}</p>}
      <div className="modal-pie">
        <button type="button" className="panel-boton-secundario" onClick={cerrar} disabled={enviando}>Cancelar</button>
        <button disabled={enviando}>{enviando ? "Aplicando…" : `Aplicar a ${sucursales.length} sucursal${sucursales.length === 1 ? "" : "es"}`}</button>
      </div>
    </form>}
  </Modal>;
}

// ---------- Ventana: movimiento de inventario ----------
function ModalInventario({ producto, estado, solicitar, cerrar, alTerminar }) {
  const [f, setF] = useState({ tipo: "ENTRADA", cantidad: "", minimo: "", motivo: "" });
  const [sucursales, setSucursales] = useState([...SUCURSALES]);
  const [enviando, setEnviando] = useState(false);
  const [error, setError] = useState("");
  const [resultados, setResultados] = useState(null);
  const cantidad = Number(f.cantidad);
  async function enviar(e) {
    e.preventDefault();
    if (enviando) return;
    if (f.cantidad === "" || !Number.isInteger(cantidad) || cantidad < (f.tipo === "ENTRADA" ? 1 : 0) || cantidad > 100000) { setError(f.tipo === "ENTRADA" ? "La entrada debe ser un número entero entre 1 y 100000." : "Las existencias deben ser un número entero entre 0 y 100000."); return; }
    if (f.minimo !== "" && (!Number.isInteger(Number(f.minimo)) || Number(f.minimo) < 0)) { setError("El mínimo debe ser un entero de 0 o más."); return; }
    if (!sucursales.length) { setError("Elige al menos una sucursal."); return; }
    setEnviando(true); setError("");
    try {
      const cuerpo = { sku: producto.sku, tipo: f.tipo, cantidad, sucursales, ...(f.minimo !== "" && { minimo: Number(f.minimo) }), ...(f.motivo.trim() && { motivo: f.motivo.trim() }) };
      const r = await solicitar("/global/inventario", cuerpo); setResultados(r.resultados); alTerminar(r.resultados, `Inventario de ${producto.nombre}`);
    } catch (fallo) { setError(fallo.message); } finally { setEnviando(false); }
  }
  return <Modal abierto titulo={`Inventario · ${producto.nombre}`} cerrar={cerrar} bloqueado={enviando}>
    <p className="modal-ayuda">Existencias actuales: {SUCURSALES.map((c) => { const d = producto.sucursales[c]; return `${c}: ${d ? (d.controlado ? d.existencias : "sin control") : "—"}`; }).join(" · ")}</p>
    {resultados ? <>
      <ResultadosSucursales resultados={resultados} />
      <div className="modal-pie"><button type="button" onClick={cerrar} autoFocus>Listo</button></div>
    </> : <form onSubmit={enviar} noValidate>
      <div className="segmentos" role="radiogroup" aria-label="Tipo de movimiento">
        {[["ENTRADA", "Entrada", "suma unidades"], ["AJUSTE", "Ajuste", "fija el total"]].map(([id, t, s]) => <label key={id} className={f.tipo === id ? "marcada" : ""}>
          <input type="radio" name="tipo" checked={f.tipo === id} onChange={() => { setF({ ...f, tipo: id }); setError(""); }} /><strong>{t}</strong><small>{s}</small></label>)}
      </div>
      <label className="campo">{f.tipo === "ENTRADA" ? "Unidades que ingresan" : "Existencias totales"}
        <input autoFocus type="number" inputMode="numeric" min={f.tipo === "ENTRADA" ? 1 : 0} max="100000" step="1" value={f.cantidad} onChange={(e) => { setF({ ...f, cantidad: e.target.value }); setError(""); }} />
      </label>
      <div className="campos-fila">
        <label className="campo">Mínimo para alertar <small>(opcional)</small><input type="number" min="0" step="1" value={f.minimo} onChange={(e) => setF({ ...f, minimo: e.target.value })} /></label>
        <label className="campo">Motivo <small>(opcional)</small><input maxLength={255} value={f.motivo} onChange={(e) => setF({ ...f, motivo: e.target.value })} /></label>
      </div>
      <SelectorSucursales valor={sucursales} cambiar={(s) => { setSucursales(s); setError(""); }} estado={estado} deshabilitado={enviando} />
      {error && <p role="alert" className="campo-error">{error}</p>}
      <div className="modal-pie">
        <button type="button" className="panel-boton-secundario" onClick={cerrar} disabled={enviando}>Cancelar</button>
        <button disabled={enviando}>{enviando ? "Aplicando…" : "Aplicar movimiento"}</button>
      </div>
    </form>}
  </Modal>;
}

// ---------- Ventana: nueva promoción ----------
function ModalPromocion({ productos, estado, solicitar, cerrar, alTerminar }) {
  const [f, setF] = useState({ nombre: "", porcentaje: "", inicio: ahoraEcuador(), fin: ahoraEcuador(7) });
  const [skus, setSkus] = useState([]);
  const [buscar, setBuscar] = useState("");
  const [sucursales, setSucursales] = useState([...SUCURSALES]);
  const [enviando, setEnviando] = useState(false);
  const [errores, setErrores] = useState({});
  const [resultados, setResultados] = useState(null);
  const lista = useMemo(() => productos.filter((p) => coincide(p, buscar)), [productos, buscar]);
  const paginas = usePaginas(lista, buscar);
  const porc = Number(f.porcentaje);
  function validar() {
    const e = {};
    if (!f.nombre.trim()) e.nombre = "Escribe un nombre para la promoción.";
    if (f.porcentaje === "" || !Number.isFinite(porc) || porc < 1 || porc > 90) e.porcentaje = "El descuento debe estar entre 1 y 90 %.";
    if (!f.inicio || !f.fin) e.fechas = "Indica cuándo empieza y cuándo termina.";
    else if (f.fin <= f.inicio) e.fechas = "La fecha de fin debe ser posterior a la de inicio.";
    if (!skus.length) e.productos = "Elige al menos un producto.";
    if (!sucursales.length) e.sucursales = "Elige al menos una sucursal.";
    return e;
  }
  async function enviar(e) {
    e.preventDefault();
    if (enviando) return;
    const v = validar(); setErrores(v);
    if (Object.keys(v).length) return;
    setEnviando(true);
    try { const r = await solicitar("/global/promociones", { nombre: f.nombre.trim(), porcentaje: porc, inicio: conOffset(f.inicio), fin: conOffset(f.fin), skus, sucursales }); setResultados(r.resultados); alTerminar(r.resultados, `Promoción «${f.nombre.trim()}»`); }
    catch (fallo) { setErrores({ general: fallo.message }); } finally { setEnviando(false); }
  }
  const alternar = (sku, on) => { setSkus((s) => on ? [...s, sku] : s.filter((x) => x !== sku)); setErrores({ ...errores, productos: undefined }); };
  const todosPagina = paginas.visibles.length > 0 && paginas.visibles.every((p) => skus.includes(p.sku));
  return <Modal abierto titulo="Nueva promoción" cerrar={cerrar} bloqueado={enviando} ancho="ancho">
    {resultados ? <>
      <ResultadosSucursales resultados={resultados} />
      <div className="modal-pie"><button type="button" onClick={cerrar} autoFocus>Listo</button></div>
    </> : <form onSubmit={enviar} noValidate>
      <div className="campos-fila">
        <label className="campo">Nombre<input autoFocus maxLength={255} value={f.nombre} onChange={(e) => { setF({ ...f, nombre: e.target.value }); setErrores({ ...errores, nombre: undefined }); }} aria-invalid={!!errores.nombre} />{errores.nombre && <small role="alert" className="campo-error">{errores.nombre}</small>}</label>
        <label className="campo corto">Descuento (%)<input type="number" min="1" max="90" step="0.01" value={f.porcentaje} onChange={(e) => { setF({ ...f, porcentaje: e.target.value }); setErrores({ ...errores, porcentaje: undefined }); }} aria-invalid={!!errores.porcentaje} />{errores.porcentaje && <small role="alert" className="campo-error">{errores.porcentaje}</small>}</label>
      </div>
      <div className="campos-fila">
        <label className="campo">Inicio <small>(hora de Ecuador)</small><input type="datetime-local" value={f.inicio} onChange={(e) => { setF({ ...f, inicio: e.target.value }); setErrores({ ...errores, fechas: undefined }); }} /></label>
        <label className="campo">Fin <small>(hora de Ecuador)</small><input type="datetime-local" value={f.fin} onChange={(e) => { setF({ ...f, fin: e.target.value }); setErrores({ ...errores, fechas: undefined }); }} /></label>
      </div>
      {errores.fechas && <p role="alert" className="campo-error">{errores.fechas}</p>}
      <fieldset className="selector-productos"><legend>Productos con descuento <b>{skus.length}</b> elegidos</legend>
        <div className="selector-barra"><Buscador valor={buscar} cambiar={setBuscar} texto="Buscar producto" />
          <button type="button" className="enlace" onClick={() => setSkus((s) => todosPagina ? s.filter((x) => !paginas.visibles.some((p) => p.sku === x)) : [...new Set([...s, ...paginas.visibles.map((p) => p.sku)])])}>{todosPagina ? "Quitar los de esta página" : "Elegir los de esta página"}</button>
          {skus.length > 0 && <button type="button" className="enlace" onClick={() => setSkus([])}>Limpiar selección</button>}</div>
        <ul className="lista-selector">{paginas.visibles.map((p) => <li key={p.sku}><label className="panel-check"><input type="checkbox" checked={skus.includes(p.sku)} onChange={(e) => alternar(p.sku, e.target.checked)} /><span>{p.nombre}</span><small>{p.sku}</small></label></li>)}
          {!lista.length && <li className="panel-vacio">Ningún producto coincide con «{buscar}».</li>}</ul>
        <Paginas paginas={paginas} etiqueta="productos de la promoción" />
        {errores.productos && <p role="alert" className="campo-error">{errores.productos}</p>}
      </fieldset>
      <SelectorSucursales valor={sucursales} cambiar={(s) => { setSucursales(s); setErrores({ ...errores, sucursales: undefined }); }} estado={estado} deshabilitado={enviando} />
      {errores.sucursales && <p role="alert" className="campo-error">{errores.sucursales}</p>}
      {errores.general && <p role="alert" className="campo-error">{errores.general}</p>}
      <div className="modal-pie">
        <button type="button" className="panel-boton-secundario" onClick={cerrar} disabled={enviando}>Cancelar</button>
        <button disabled={enviando}>{enviando ? "Creando…" : "Crear promoción"}</button>
      </div>
    </form>}
  </Modal>;
}

// ---------- Panel ----------
export default function PanelGlobal({ solicitar, zonaHoraria }) {
  const { avisar, avisos, cerrar: cerrarAviso } = useAvisos();
  const [pestana, setPestana] = useState("sucursales");
  const [cargando, setCargando] = useState({});
  const [errores, setErrores] = useState({});
  const [resumen, setResumen] = useState(null);
  const [catalogo, setCatalogo] = useState(null);
  const [promos, setPromos] = useState(null);
  const [registro, setRegistro] = useState(null);
  const [buscar, setBuscar] = useState("");
  const [filtroInv, setFiltroInv] = useState("todos");
  const [filtroPrecio, setFiltroPrecio] = useState("todos");
  const [filtroPromo, setFiltroPromo] = useState("todas");
  const [filtroReg, setFiltroReg] = useState("todos");
  const [ventana, setVentana] = useState(null); // { tipo, producto }
  const [ocupadoPromo, setOcupadoPromo] = useState("");

  const cargar = useCallback(async (que) => {
    const rutas = { resumen: ["/global/resumen", setResumen], catalogo: ["/global/catalogo", setCatalogo], promos: ["/global/promociones", setPromos], registro: ["/global/registro", setRegistro] };
    const [ruta, poner] = rutas[que];
    setCargando((c) => ({ ...c, [que]: true })); setErrores((e) => ({ ...e, [que]: "" }));
    try { poner(await solicitar(ruta)); } catch (fallo) { setErrores((e) => ({ ...e, [que]: fallo.message })); } finally { setCargando((c) => ({ ...c, [que]: false })); }
  }, [solicitar]);

  useEffect(() => { cargar("resumen"); }, [cargar]);
  const necesita = { sucursales: ["resumen"], precios: ["catalogo"], inventario: ["catalogo"], promociones: ["promos", "catalogo"], registro: ["registro"] };
  const datos = { resumen, catalogo, promos, registro };
  const ir = (destino) => { setPestana(destino); setBuscar(""); necesita[destino].forEach((q) => { if (!datos[q] && !cargando[q]) cargar(q); }); };
  const refrescar = () => necesita[pestana].forEach(cargar);
  const estado = catalogo?.estado ?? promos?.estado ?? [];

  function alTerminar(resultados, que) {
    const ok = resultados.filter((r) => r.ok).length;
    avisar(ok === resultados.length ? `${que}: aplicado en ${ok} sucursal${ok === 1 ? "" : "es"}.` : ok ? `${que}: aplicado en ${ok} de ${resultados.length}. Revisa el detalle.` : `${que}: no se pudo aplicar.`, ok === resultados.length ? "ok" : "error");
    cargar("catalogo"); cargar("promos"); if (registro) cargar("registro"); if (resumen) cargar("resumen");
  }
  async function cambiarPromo(p, activa) {
    setOcupadoPromo(p.id);
    try { const r = await solicitar(`/global/promociones/${p.id}/estado`, { activa, sucursales: p.sucursales.map((s) => s.sucursal) }); alTerminar(r.resultados, `Promoción «${p.nombre}» ${activa ? "activada" : "desactivada"}`); }
    catch (fallo) { avisar(fallo.message, "error"); } finally { setOcupadoPromo(""); }
  }

  const productos = catalogo?.productos ?? [];
  // Precios
  const preciosDistintos = (p) => new Set(Object.values(p.sucursales).map((d) => d.pvp)).size > 1;
  const listaPrecios = useMemo(() => productos.filter((p) => coincide(p, buscar) && (filtroPrecio === "todos" || preciosDistintos(p))), [productos, buscar, filtroPrecio]);
  const pagPrecios = usePaginas(listaPrecios, `${buscar}|${filtroPrecio}`);
  // Inventario
  const estadoDe = (d) => !d ? "—" : !d.controlado ? "sin" : d.existencias === 0 ? "agotado" : d.existencias <= d.minimo ? "bajo" : "ok";
  const cuenta = (f) => productos.filter((p) => Object.values(p.sucursales).some((d) => estadoDe(d) === f)).length;
  const listaInv = useMemo(() => productos.filter((p) => coincide(p, buscar) && (filtroInv === "todos" || Object.values(p.sucursales).some((d) => estadoDe(d) === filtroInv))), [productos, buscar, filtroInv]);
  const pagInv = usePaginas(listaInv, `${buscar}|${filtroInv}`);
  // Promociones
  const listaPromos = useMemo(() => (promos?.promociones ?? []).filter((p) => (filtroPromo === "todas" || (filtroPromo === "vigentes" ? p.sucursales.some((s) => s.vigente) : !p.sucursales.some((s) => s.vigente))) && (!buscar || normal(p.nombre).includes(normal(buscar)))), [promos, filtroPromo, buscar]);
  const pagPromos = usePaginas(listaPromos, `${buscar}|${filtroPromo}`);
  // Registro
  const listaReg = useMemo(() => (registro ?? []).filter((r) => filtroReg === "todos" || r.resultado === "ERROR"), [registro, filtroReg]);
  const pagReg = usePaginas(listaReg, filtroReg);

  const bloque = (q, contenido) => errores[q] ? <div className="estado-vacio" role="alert"><p>{errores[q]}</p><button type="button" onClick={() => cargar(q)}>Reintentar</button></div>
    : !datos[q] ? <div className="esqueleto" aria-busy="true" aria-label="Cargando">{[1, 2, 3, 4, 5].map((i) => <i key={i} />)}</div> : contenido();

  return <section className="panel-superficie panel-consulta panel-global" aria-label="Administración global">
    <Avisos avisos={avisos} cerrar={cerrarAviso} />
    <div className="panel-seccion-cabecera"><div><h2>Las tres sucursales</h2><p>Cada cambio se aplica por sucursal y se informa el resultado de cada una. Si una está sin conexión, las demás siguen funcionando.</p></div>
      <button type="button" className="panel-boton-secundario" onClick={refrescar} disabled={necesita[pestana].some((q) => cargando[q])}>{necesita[pestana].some((q) => cargando[q]) ? "Actualizando…" : "↻ Actualizar"}</button></div>
    <nav className="global-pestanas" role="tablist" aria-label="Secciones globales">
      {PESTANAS.map(([id, nombre]) => <button key={id} type="button" role="tab" aria-selected={pestana === id} className={pestana === id ? "activa" : "panel-boton-secundario"} onClick={() => ir(id)}>{nombre}</button>)}
    </nav>

    {pestana === "sucursales" && bloque("resumen", () => <div className="global-tarjetas">{(resumen ?? []).map((s) => <article key={s.sucursal} className="panel-superficie global-tarjeta">
      <h3>Sucursal {s.sucursal} <span className={`insignia ${s.conectada ? "buena" : "mala"}`}>{s.conectada ? "Conectada" : "Sin conexión"}</span></h3>
      {s.conectada ? <dl>
        <div><dt>Ventas de hoy</dt><dd>{moneda(s.ventasHoy)}</dd></div><div><dt>Ventas de 7 días</dt><dd>{moneda(s.ventas7Dias)}</dd></div>
        <div><dt>Pedidos de hoy</dt><dd>{s.pedidosHoy}</dd></div><div><dt>Cobrados (7 días)</dt><dd>{s.cobrados7Dias}</dd></div>
        <div><dt>Stock bajo</dt><dd className={s.stockBajo ? "texto-aviso" : ""}>{s.stockBajo}</dd></div><div><dt>Agotados</dt><dd className={s.agotados ? "texto-malo" : ""}>{s.agotados}</dd></div>
      </dl> : <p className="panel-vacio">{s.error} Esta sucursal sigue vendiendo con su propia base; vuelve a actualizar cuando se restablezca.</p>}
    </article>)}</div>)}

    {pestana === "precios" && bloque("catalogo", () => <>
      <div className="barra-herramientas"><Buscador valor={buscar} cambiar={setBuscar} texto="Buscar producto por nombre o código" />
        <Filtros etiqueta="Filtrar precios" valor={filtroPrecio} cambiar={setFiltroPrecio} opciones={[["todos", "Todos", productos.length], ["distintos", "Con precios distintos", productos.filter(preciosDistintos).length]]} /></div>
      <div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Producto</th>{SUCURSALES.map((c) => <th key={c}>{c}</th>)}<th><span className="sr-only">Acciones</span></th></tr></thead><tbody>
        {pagPrecios.visibles.map((p) => <tr key={p.sku}><td><strong>{p.nombre}</strong><br /><small>{p.sku}</small>{preciosDistintos(p) && <span className="insignia aviso-i">Precios distintos</span>}</td>
          {SUCURSALES.map((c) => <td key={c}>{p.sucursales[c] ? moneda(p.sucursales[c].pvp) : "—"}</td>)}
          <td className="acciones-fila"><button type="button" onClick={() => setVentana({ tipo: "precio", sku: p.sku })}>Cambiar precio</button></td></tr>)}
      </tbody></table></div>
      {!listaPrecios.length && <p className="panel-vacio">Ningún producto coincide con la búsqueda.</p>}
      <Paginas paginas={pagPrecios} etiqueta="precios" /></>)}

    {pestana === "inventario" && bloque("catalogo", () => <>
      <div className="barra-herramientas"><Buscador valor={buscar} cambiar={setBuscar} texto="Buscar producto por nombre o código" />
        <Filtros etiqueta="Filtrar inventario" valor={filtroInv} cambiar={setFiltroInv} opciones={[["todos", "Todos", productos.length], ["agotado", "Agotados", cuenta("agotado")], ["bajo", "Stock bajo", cuenta("bajo")], ["sin", "Sin control", cuenta("sin")]]} /></div>
      <div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Producto</th>{SUCURSALES.map((c) => <th key={c}>{c}</th>)}<th><span className="sr-only">Acciones</span></th></tr></thead><tbody>
        {pagInv.visibles.map((p) => <tr key={p.sku}><td><strong>{p.nombre}</strong><br /><small>{p.sku}</small></td>
          {SUCURSALES.map((c) => <td key={c}><EstadoStock dato={p.sucursales[c]} /></td>)}
          <td className="acciones-fila"><button type="button" onClick={() => setVentana({ tipo: "inventario", sku: p.sku })}>Ajustar</button></td></tr>)}
      </tbody></table></div>
      {!listaInv.length && <p className="panel-vacio">Ningún producto coincide con los filtros.</p>}
      <Paginas paginas={pagInv} etiqueta="inventario" /></>)}

    {pestana === "promociones" && bloque("promos", () => <>
      <div className="barra-herramientas"><Buscador valor={buscar} cambiar={setBuscar} texto="Buscar promoción" />
        <Filtros etiqueta="Filtrar promociones" valor={filtroPromo} cambiar={setFiltroPromo} opciones={[["todas", "Todas", promos.promociones.length], ["vigentes", "Vigentes", promos.promociones.filter((p) => p.sucursales.some((s) => s.vigente)).length], ["otras", "No vigentes"]]} />
        <button type="button" className="empujar" onClick={() => { if (!catalogo) cargar("catalogo"); setVentana({ tipo: "promocion" }); }}>+ Nueva promoción</button></div>
      {listaPromos.length ? <ul className="tarjetas-lista">{pagPromos.visibles.map((p) => { const todas = p.sucursales.every((s) => s.activa); return <li key={p.id} className="tarjeta-fila">
        <div><strong>{p.nombre} <span className="insignia buena">−{p.porcentaje}%</span></strong>
          <p>{formatearInstante(p.inicio, zonaHoraria)} → {formatearInstante(p.fin, zonaHoraria)}</p>
          <p className="chips-mini">{p.sucursales.map((s) => <span key={s.sucursal} className={`insignia ${s.vigente ? "buena" : s.activa ? "aviso-i" : "neutra"}`}>{s.sucursal}: {s.vigente ? "vigente" : s.activa ? "fuera de fecha" : "desactivada"}</span>)}</p>
          <p className="texto-suave">{p.skus.length} producto{p.skus.length === 1 ? "" : "s"}: {p.skus.slice(0, 6).join(", ")}{p.skus.length > 6 ? "…" : ""}</p></div>
        <button type="button" className="panel-boton-secundario" disabled={ocupadoPromo === p.id} onClick={() => cambiarPromo(p, !todas)}>{ocupadoPromo === p.id ? "Guardando…" : todas ? "Desactivar" : "Activar"}</button>
      </li>; })}</ul> : <div className="estado-vacio"><p>{promos.promociones.length ? "Ninguna promoción coincide con los filtros." : "Todavía no hay promociones. Crea la primera para ofrecer descuentos en las sucursales que elijas."}</p></div>}
      <Paginas paginas={pagPromos} etiqueta="promociones" /></>)}

    {pestana === "registro" && bloque("registro", () => <>
      <div className="barra-herramientas"><Filtros etiqueta="Filtrar registro" valor={filtroReg} cambiar={setFiltroReg} opciones={[["todos", "Todos", registro.length], ["ERROR", "Solo errores", registro.filter((r) => r.resultado === "ERROR").length]]} /></div>
      {listaReg.length ? <div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Fecha</th><th>Acción</th><th>Sucursal</th><th>Producto</th><th>Resultado</th><th>Detalle</th><th>Responsable</th></tr></thead><tbody>
        {pagReg.visibles.map((r, i) => <tr key={i}><td>{formatearInstante(r.creado, zonaHoraria)}</td><td>{r.accion}</td><td>{r.sucursal}</td><td>{r.sku || "—"}</td><td><span className={`insignia ${r.resultado === "OK" ? "buena" : "mala"}`}>{r.resultado}</span></td><td>{r.detalle}</td><td>{r.cuenta}</td></tr>)}
      </tbody></table></div> : <div className="estado-vacio"><p>No hay cambios registrados con ese filtro.</p></div>}
      <Paginas paginas={pagReg} etiqueta="registro" /></>)}

    {ventana?.tipo === "precio" && <ModalPrecio producto={productos.find((p) => p.sku === ventana.sku)} estado={estado} solicitar={solicitar} cerrar={() => setVentana(null)} alTerminar={alTerminar} />}
    {ventana?.tipo === "inventario" && <ModalInventario producto={productos.find((p) => p.sku === ventana.sku)} estado={estado} solicitar={solicitar} cerrar={() => setVentana(null)} alTerminar={alTerminar} />}
    {ventana?.tipo === "promocion" && (catalogo ? <ModalPromocion productos={productos} estado={estado} solicitar={solicitar} cerrar={() => setVentana(null)} alTerminar={alTerminar} /> : <Modal abierto titulo="Nueva promoción" cerrar={() => setVentana(null)}><p>Cargando productos…</p></Modal>)}
  </section>;
}
