import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Paginacion from "../Paginacion.jsx";

export const TAMANO_PAGINA = 5;

// Devuelve los elementos de la página actual y vuelve a la primera cuando cambian los datos o los filtros.
export function usePaginas(items, clave = "", tamano = TAMANO_PAGINA) {
  const [pagina, setPagina] = useState(1);
  useEffect(() => { setPagina(1); }, [clave]);
  const paginas = Math.max(1, Math.ceil(items.length / tamano));
  const actual = Math.min(pagina, paginas);
  const visibles = useMemo(() => items.slice((actual - 1) * tamano, actual * tamano), [items, actual, tamano]);
  return { visibles, pagina: actual, total: items.length, cambiar: setPagina, tamano };
}

export function Paginas({ paginas, etiqueta, ocupado }) {
  if (!paginas.total) return null;
  return <Paginacion etiqueta={etiqueta} pagina={paginas.pagina} total={paginas.total} tamano={paginas.tamano} cambiar={paginas.cambiar} ocupado={ocupado} />;
}

// Avisos breves (éxito o error) que se cierran solos y se anuncian a lector de pantalla.
export function useAvisos() {
  const [avisos, setAvisos] = useState([]);
  const cerrar = useCallback((id) => setAvisos((a) => a.filter((x) => x.id !== id)), []);
  const avisar = useCallback((texto, tipo = "ok") => {
    const id = Math.random().toString(36).slice(2);
    setAvisos((a) => [...a.slice(-3), { id, texto, tipo }]);
    setTimeout(() => cerrar(id), tipo === "error" ? 8000 : 4500);
  }, [cerrar]);
  return { avisar, avisos, cerrar };
}

export function Avisos({ avisos, cerrar }) {
  return <div className="avisos" role="status" aria-live="polite">
    {avisos.map((a) => <div key={a.id} className={`aviso aviso-${a.tipo}`}>
      <span>{a.texto}</span><button type="button" aria-label="Cerrar aviso" onClick={() => cerrar(a.id)}>×</button>
    </div>)}
  </div>;
}

// Ventana de diálogo nativa: Escape la cierra, el foco queda dentro y vuelve al botón que la abrió.
export function Modal({ titulo, abierto, cerrar, bloqueado = false, children, ancho = "" }) {
  const ref = useRef(null);
  useEffect(() => {
    const d = ref.current;
    if (!d) return;
    if (abierto && !d.open) d.showModal();
    if (!abierto && d.open) d.close();
  }, [abierto]);
  useEffect(() => {
    if (!abierto) return undefined;
    const previo = document.activeElement;
    return () => previo?.focus?.();
  }, [abierto]);
  if (!abierto) return null;
  return <dialog ref={ref} className={`modal ${ancho}`} aria-labelledby="modal-titulo"
    onCancel={(e) => { e.preventDefault(); if (!bloqueado) cerrar(); }}
    onClick={(e) => { if (e.target === ref.current && !bloqueado) cerrar(); }}>
    <div className="modal-cuerpo">
      <header><h3 id="modal-titulo">{titulo}</h3><button type="button" className="modal-x" aria-label="Cerrar" disabled={bloqueado} onClick={cerrar}>×</button></header>
      {children}
    </div>
  </dialog>;
}

export function Filtros({ opciones, valor, cambiar, etiqueta }) {
  return <div className="chips" role="group" aria-label={etiqueta}>
    {opciones.map(([id, texto, n]) => <button key={id} type="button" className={`chip ${valor === id ? "activo" : ""}`} aria-pressed={valor === id} onClick={() => cambiar(id)}>{texto}{n !== undefined && <span>{n}</span>}</button>)}
  </div>;
}

export function Buscador({ valor, cambiar, texto = "Buscar por nombre o código" }) {
  return <label className="buscador"><span className="sr-only">{texto}</span>
    <input type="search" placeholder={texto} value={valor} onChange={(e) => cambiar(e.target.value)} onKeyDown={(e) => { if (e.key === "Escape") cambiar(""); }} />
  </label>;
}

export function SelectorSucursales({ valor, cambiar, estado = [], deshabilitado = false }) {
  const codigos = ["071", "072", "073"];
  const caida = (c) => estado.some((e) => e.sucursal === c && e.conectada === false);
  return <fieldset className="selector-sucursales" disabled={deshabilitado}>
    <legend>Sucursales a modificar</legend>
    <div>{codigos.map((c) => <label key={c} className={`sucursal-opcion ${valor.includes(c) ? "marcada" : ""}`}>
      <input type="checkbox" checked={valor.includes(c)} onChange={(e) => cambiar(e.target.checked ? [...valor, c].sort() : valor.filter((x) => x !== c))} />
      <strong>{c}</strong><small>{caida(c) ? "sin conexión" : "conectada"}</small>
    </label>)}</div>
    <button type="button" className="enlace" onClick={() => cambiar(valor.length === codigos.length ? [] : [...codigos])}>{valor.length === codigos.length ? "Quitar todas" : "Seleccionar todas"}</button>
  </fieldset>;
}

export function ResultadosSucursales({ resultados }) {
  return <ul className="resultados" aria-label="Resultado por sucursal">
    {resultados.map((r) => <li key={r.sucursal} className={r.ok ? "res-ok" : "res-error"}>
      <strong>Sucursal {r.sucursal}</strong><span>{r.ok ? "Aplicado" : r.error}</span>
    </li>)}
  </ul>;
}

export const moneda = (n) => Number(n || 0).toLocaleString("es-EC", { style: "currency", currency: "USD" });

export function EstadoStock({ dato }) {
  if (!dato) return <span className="insignia neutra">—</span>;
  if (!dato.controlado) return <span className="insignia neutra">Sin control</span>;
  if (dato.existencias === 0) return <span className="insignia mala">Agotado</span>;
  if (dato.existencias <= dato.minimo) return <span className="insignia aviso-i">{dato.existencias} · bajo</span>;
  return <span className="insignia buena">{dato.existencias}</span>;
}
