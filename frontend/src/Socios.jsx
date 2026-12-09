import { useCallback, useEffect, useMemo, useState } from "react";
import { formatearInstante } from "./horario";
import { Avisos, Buscador, Filtros, Modal, Paginas, useAvisos, usePaginas } from "./componentes/panel.jsx";
import { nombreValido } from "./validaciones";

const normal = (t) => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
const formatoCelular = (c) => (c.length === 10 ? `${c.slice(0, 3)} ${c.slice(3, 6)} ${c.slice(6)}` : c);

function ModalSocio({ socio, solicitar, zonaHoraria, cerrar, alGuardar }) {
  const [movs, setMovs] = useState(null);
  const [error, setError] = useState("");
  const [nombre, setNombre] = useState(socio.nombre || "");
  const [guardando, setGuardando] = useState(false);
  const pag = usePaginas(movs ?? [], movs?.length);
  useEffect(() => { solicitar(`/socios/${socio.celular}/movimientos`).then(setMovs).catch((e) => setError(e.message)); }, [solicitar, socio.celular]);
  const nombreError = nombre.trim() && !nombreValido(nombre) ? "Escribe un nombre válido (mínimo 3 caracteres)." : "";
  async function guardar(e) {
    e.preventDefault();
    if (guardando || nombreError) return;
    setGuardando(true); setError("");
    try { await solicitar(`/socios/${socio.celular}`, { nombre }); alGuardar(); cerrar(); } catch (fallo) { setError(fallo.message); setGuardando(false); }
  }
  return <Modal abierto titulo={`Socio ${formatoCelular(socio.celular)}`} cerrar={cerrar} bloqueado={guardando} ancho="ancho">
    <div className="socio-resumen">
      <div><span>Saldo</span><strong>{socio.saldo}</strong></div>
      <div><span>Acumulados</span><strong>{socio.acumulados}</strong></div>
      <div><span>Canjeados</span><strong>{socio.canjeados}</strong></div>
      <div><span>Compras</span><strong>{socio.compras}</strong></div>
    </div>
    <form onSubmit={guardar} noValidate className="campos-fila">
      <label className="campo">Nombre del socio <small>(opcional)</small>
        <input value={nombre} maxLength={255} onChange={(e) => setNombre(e.target.value)} aria-invalid={!!nombreError} />
        {nombreError && <small role="alert" className="campo-error">{nombreError}</small>}</label>
      <div className="modal-pie sin-margen"><button disabled={guardando || !!nombreError}>{guardando ? "Guardando…" : "Guardar nombre"}</button></div>
    </form>
    {socio.cliente && <p className="modal-ayuda">Cliente de facturación asociado: {socio.cliente_nombre} ({socio.cliente}).</p>}
    {error && <p role="alert" className="campo-error">{error}</p>}
    <h4 className="subtitulo">Movimientos de puntos</h4>
    {!movs ? <div className="esqueleto" aria-busy="true">{[1, 2, 3].map((i) => <i key={i} />)}</div>
      : movs.length ? <><div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Fecha</th><th>Tipo</th><th>Puntos</th><th>Sucursal</th><th>Pedido</th><th>Detalle</th></tr></thead><tbody>
        {pag.visibles.map((m, i) => <tr key={i}><td>{formatearInstante(m.creado, zonaHoraria)}</td><td>{m.tipo === "ACUMULA" ? "Acumulación" : m.tipo === "CANJE" ? "Canje" : "Ajuste"}</td>
          <td className={m.puntos > 0 ? "res-ok-texto" : "texto-malo"}>{m.puntos > 0 ? `+${m.puntos}` : m.puntos}</td><td>{m.sucursal ? `Sucursal ${m.sucursal}` : "—"}</td><td>{m.codigo_retiro ? `Retiro ${m.codigo_retiro}` : "—"}</td><td>{m.motivo || "—"}</td></tr>)}
      </tbody></table></div><Paginas paginas={pag} etiqueta="movimientos del socio" /></> : <p className="panel-vacio">Este socio todavía no tiene movimientos.</p>}
  </Modal>;
}

export default function Socios({ solicitar, zonaHoraria }) {
  const { avisar, avisos, cerrar: cerrarAviso } = useAvisos();
  const [socios, setSocios] = useState(null);
  const [error, setError] = useState("");
  const [cargando, setCargando] = useState(false);
  const [buscar, setBuscar] = useState("");
  const [filtro, setFiltro] = useState("todos");
  const [abierto, setAbierto] = useState(null);
  const cargar = useCallback(async () => {
    setCargando(true); setError("");
    try { setSocios(await solicitar("/socios")); } catch (f) { setError(f.message); } finally { setCargando(false); }
  }, [solicitar]);
  useEffect(() => { cargar(); }, [cargar]);
  async function sincronizar() {
    setCargando(true);
    try { const r = await solicitar("/socios/sincronizar", {}); avisar(r.mensaje); } catch (f) { avisar(f.message, "error"); }
    await cargar();
  }
  const lista = useMemo(() => (socios ?? []).filter((s) => (!buscar || normal(`${s.celular} ${s.nombre ?? ""} ${s.cliente_nombre ?? ""}`).includes(normal(buscar)))
    && (filtro === "todos" || (filtro === "saldo" ? s.saldo > 0 : s.compras === 0))), [socios, buscar, filtro]);
  const pag = usePaginas(lista, `${buscar}|${filtro}`);
  const totalSaldo = (socios ?? []).reduce((t, s) => t + s.saldo, 0);
  return <section className="panel-superficie panel-consulta" aria-label="Socios y puntos">
    <Avisos avisos={avisos} cerrar={cerrarAviso} />
    <div className="panel-seccion-cabecera"><div><h2>Socios y puntos</h2><p>Quienes registraron su celular al comprar. Los puntos se acreditan al aprobarse el pago y son del socio: se suman entre todas las sucursales.</p></div>
      <div className="socio-acciones"><button type="button" className="panel-boton-secundario" onClick={sincronizar} disabled={cargando}>⇄ Sincronizar sucursales</button>
      <button type="button" className="panel-boton-secundario" onClick={cargar} disabled={cargando}>{cargando ? "Actualizando…" : "↻ Actualizar"}</button></div></div>
    {error ? <div className="estado-vacio" role="alert"><p>{error}</p><button type="button" onClick={cargar}>Reintentar</button></div>
      : !socios ? <div className="esqueleto" aria-busy="true" aria-label="Cargando">{[1, 2, 3, 4, 5].map((i) => <i key={i} />)}</div> : <>
      <div className="socio-resumen">
        <div><span>Socios</span><strong>{socios.length}</strong></div>
        <div><span>Puntos en circulación</span><strong>{totalSaldo}</strong></div>
        <div><span>Con compras</span><strong>{socios.filter((s) => s.compras > 0).length}</strong></div>
      </div>
      <div className="barra-herramientas"><Buscador valor={buscar} cambiar={setBuscar} texto="Buscar por celular o nombre" />
        <Filtros etiqueta="Filtrar socios" valor={filtro} cambiar={setFiltro} opciones={[["todos", "Todos", socios.length], ["saldo", "Con saldo", socios.filter((s) => s.saldo > 0).length], ["sin", "Sin compras", socios.filter((s) => s.compras === 0).length]]} /></div>
      {lista.length ? <div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Socio</th><th>Compras</th><th>Saldo</th><th>Última compra</th><th><span className="sr-only">Acciones</span></th></tr></thead><tbody>
        {pag.visibles.map((s) => <tr key={s.celular}><td><strong>{formatoCelular(s.celular)}</strong><br /><small>{s.nombre || s.cliente_nombre || "Sin nombre"}</small></td>
          <td>{s.compras}</td><td><span className={`insignia ${s.saldo > 0 ? "buena" : "neutra"}`}>{s.saldo} pts</span></td>
          <td>{s.ultima_compra ? formatearInstante(s.ultima_compra, zonaHoraria) : "—"}</td>
          <td className="acciones-fila"><button type="button" onClick={() => setAbierto(s.celular)}>Ver detalle</button></td></tr>)}
      </tbody></table></div> : <div className="estado-vacio"><p>{socios.length ? "Ningún socio coincide con la búsqueda." : "Todavía no hay socios. Aparecerán cuando un cliente registre sus puntos al pagar."}</p></div>}
      <Paginas paginas={pag} etiqueta="socios" /></>}
    {abierto && socios?.find((s) => s.celular === abierto) && <ModalSocio socio={socios.find((s) => s.celular === abierto)} solicitar={solicitar} zonaHoraria={zonaHoraria} cerrar={() => setAbierto(null)} alGuardar={() => { avisar("Socio actualizado."); cargar(); }} />}
  </section>;
}
