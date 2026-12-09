import { useCallback, useEffect, useMemo, useState } from "react";
import { formatearInstante } from "./horario";
import { Avisos, Buscador, Filtros, Modal, Paginas, useAvisos, usePaginas } from "./componentes/panel.jsx";

const normal = (t) => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
const estadoDe = (p) => !p.controlado ? "sin" : p.existencias === 0 ? "agotado" : p.existencias <= p.minimo ? "bajo" : "ok";
const ETIQUETA = { sin: ["Sin control", "neutra"], agotado: ["Agotado", "mala"], bajo: ["Stock bajo", "aviso-i"], ok: ["Disponible", "buena"] };

function ModalMovimiento({ producto, solicitar, cerrar, alTerminar }) {
  const [f, setF] = useState({ tipo: "ENTRADA", cantidad: "", minimo: producto.controlado ? String(producto.minimo) : "", motivo: "" });
  const [enviando, setEnviando] = useState(false);
  const [error, setError] = useState("");
  async function enviar(e) {
    e.preventDefault();
    if (enviando) return;
    const cantidad = Number(f.cantidad);
    if (f.cantidad === "" || !Number.isInteger(cantidad) || cantidad < (f.tipo === "ENTRADA" ? 1 : 0) || cantidad > 100000) { setError(f.tipo === "ENTRADA" ? "La entrada debe ser un número entero entre 1 y 100000." : "Las existencias deben ser un número entero entre 0 y 100000."); return; }
    if (f.minimo !== "" && (!Number.isInteger(Number(f.minimo)) || Number(f.minimo) < 0)) { setError("El mínimo debe ser un entero de 0 o más."); return; }
    setEnviando(true); setError("");
    try {
      const r = await solicitar("/inventario", { sku: producto.sku, tipo: f.tipo, cantidad, ...(f.minimo !== "" && { minimo: Number(f.minimo) }), ...(f.motivo.trim() && { motivo: f.motivo.trim() }) });
      alTerminar(`Inventario de ${producto.nombre} actualizado. Existencias: ${r.existencias}.`); cerrar();
    } catch (fallo) { setError(fallo.message); setEnviando(false); }
  }
  return <Modal abierto titulo={`Inventario · ${producto.nombre}`} cerrar={cerrar} bloqueado={enviando}>
    <p className="modal-ayuda">{producto.controlado ? `Existencias actuales: ${producto.existencias} · mínimo ${producto.minimo}` : "Este producto todavía no tiene control de existencias. Al registrar el primer movimiento empezará a controlarse."}</p>
    <form onSubmit={enviar} noValidate>
      <div className="segmentos" role="radiogroup" aria-label="Tipo de movimiento">
        {[["ENTRADA", "Entrada", "suma unidades"], ["AJUSTE", "Ajuste", "fija el total"]].map(([id, t, s]) => <label key={id} className={f.tipo === id ? "marcada" : ""}>
          <input type="radio" name="tipo" checked={f.tipo === id} onChange={() => { setF({ ...f, tipo: id }); setError(""); }} /><strong>{t}</strong><small>{s}</small></label>)}
      </div>
      <label className="campo">{f.tipo === "ENTRADA" ? "Unidades que ingresan" : "Existencias totales"}
        <input autoFocus type="number" inputMode="numeric" min={f.tipo === "ENTRADA" ? 1 : 0} max="100000" step="1" value={f.cantidad} onChange={(e) => { setF({ ...f, cantidad: e.target.value }); setError(""); }} /></label>
      <div className="campos-fila">
        <label className="campo">Mínimo para alertar <small>(opcional)</small><input type="number" min="0" step="1" value={f.minimo} onChange={(e) => setF({ ...f, minimo: e.target.value })} /></label>
        <label className="campo">Motivo <small>(opcional)</small><input maxLength={255} value={f.motivo} onChange={(e) => setF({ ...f, motivo: e.target.value })} /></label>
      </div>
      {error && <p role="alert" className="campo-error">{error}</p>}
      <div className="modal-pie">
        <button type="button" className="panel-boton-secundario" onClick={cerrar} disabled={enviando}>Cancelar</button>
        <button disabled={enviando}>{enviando ? "Guardando…" : "Guardar movimiento"}</button>
      </div>
    </form>
  </Modal>;
}

// Inventario de la sucursal de la cuenta. Las ventas descuentan solas cuando se aprueba el pago.
export default function Inventario({ solicitar, zonaHoraria }) {
  const { avisar, avisos, cerrar: cerrarAviso } = useAvisos();
  const [productos, setProductos] = useState(null);
  const [movimientos, setMovimientos] = useState([]);
  const [promos, setPromos] = useState([]);
  const [error, setError] = useState("");
  const [cargando, setCargando] = useState(false);
  const [buscar, setBuscar] = useState("");
  const [filtro, setFiltro] = useState("todos");
  const [editando, setEditando] = useState(null);
  const [verMov, setVerMov] = useState(false);

  const cargar = useCallback(async () => {
    setCargando(true); setError("");
    try {
      const [p, m, pr] = await Promise.all([solicitar("/inventario"), solicitar("/inventario/movimientos"), solicitar("/promociones")]);
      setProductos(p); setMovimientos(m); setPromos(pr);
    } catch (fallo) { setError(fallo.message); } finally { setCargando(false); }
  }, [solicitar]);
  useEffect(() => { cargar(); }, [cargar]);

  const lista = useMemo(() => (productos ?? []).filter((p) => (!buscar || normal(`${p.sku} ${p.nombre}`).includes(normal(buscar))) && (filtro === "todos" || estadoDe(p) === filtro)), [productos, buscar, filtro]);
  const pag = usePaginas(lista, `${buscar}|${filtro}`);
  const pagMov = usePaginas(movimientos, movimientos.length);
  const cuenta = (e) => (productos ?? []).filter((p) => estadoDe(p) === e).length;
  const vigentes = promos.filter((p) => p.vigente);

  return <section className="panel-superficie panel-consulta" aria-label="Inventario de la sucursal">
    <Avisos avisos={avisos} cerrar={cerrarAviso} />
    <div className="panel-seccion-cabecera"><div><h2>Inventario</h2><p>Existencias por producto. Se descuentan al aprobarse el pago y los productos agotados dejan de mostrarse en el kiosco.</p></div>
      <button type="button" className="panel-boton-secundario" onClick={cargar} disabled={cargando}>{cargando ? "Actualizando…" : "↻ Actualizar"}</button></div>
    {vigentes.length > 0 && <p className="panel-aviso">Promociones vigentes: {vigentes.map((p) => `${p.nombre} (${p.porcentaje}%)`).join(", ")}. Los precios y las promociones los define el administrador global.</p>}
    {error ? <div className="estado-vacio" role="alert"><p>{error}</p><button type="button" onClick={cargar}>Reintentar</button></div>
      : !productos ? <div className="esqueleto" aria-busy="true" aria-label="Cargando">{[1, 2, 3, 4, 5].map((i) => <i key={i} />)}</div> : <>
      <div className="barra-herramientas"><Buscador valor={buscar} cambiar={setBuscar} texto="Buscar producto por nombre o código" />
        <Filtros etiqueta="Filtrar inventario" valor={filtro} cambiar={setFiltro} opciones={[["todos", "Todos", productos.length], ["agotado", "Agotados", cuenta("agotado")], ["bajo", "Stock bajo", cuenta("bajo")], ["sin", "Sin control", cuenta("sin")]]} /></div>
      <div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Producto</th><th>Existencias</th><th>Mínimo</th><th>Estado</th><th><span className="sr-only">Acciones</span></th></tr></thead><tbody>
        {pag.visibles.map((p) => { const [texto, clase] = ETIQUETA[estadoDe(p)]; return <tr key={p.sku}>
          <td><strong>{p.nombre}</strong><br /><small>{p.sku}</small></td>
          <td>{p.controlado ? p.existencias : "—"}</td><td>{p.controlado ? p.minimo : "—"}</td>
          <td><span className={`insignia ${clase}`}>{texto}</span>{!p.disponible && <span className="insignia neutra">Desactivado</span>}</td>
          <td className="acciones-fila"><button type="button" onClick={() => setEditando(p.sku)}>Ajustar</button></td></tr>; })}
      </tbody></table></div>
      {!lista.length && <p className="panel-vacio">Ningún producto coincide con los filtros.</p>}
      <Paginas paginas={pag} etiqueta="inventario" />
      <div className="panel-categorias"><button type="button" className="enlace" aria-expanded={verMov} onClick={() => setVerMov(!verMov)}>{verMov ? "Ocultar" : "Ver"} últimos movimientos ({movimientos.length})</button>
        {verMov && (movimientos.length ? <><div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Fecha</th><th>Producto</th><th>Tipo</th><th>Cantidad</th><th>Motivo</th></tr></thead><tbody>
          {pagMov.visibles.map((m, i) => <tr key={i}><td>{formatearInstante(m.creado, zonaHoraria)}</td><td>{m.nombre}</td><td>{m.tipo}</td><td>{m.cantidad > 0 ? `+${m.cantidad}` : m.cantidad}</td><td>{m.motivo}</td></tr>)}
        </tbody></table></div><Paginas paginas={pagMov} etiqueta="movimientos" /></> : <p className="panel-vacio">Todavía no hay movimientos.</p>)}
      </div></>}
    {editando && productos?.find((p) => p.sku === editando) && <ModalMovimiento producto={productos.find((p) => p.sku === editando)} solicitar={solicitar} cerrar={() => setEditando(null)} alTerminar={(m) => { avisar(m); cargar(); }} />}
  </section>;
}
