export default function Paginacion({ pagina, total, cambiar, etiqueta, ocupado = false, tamano = 7 }) {
  const paginas = Math.max(1, Math.ceil(total / tamano));
  const inicio = total ? (pagina - 1) * tamano + 1 : 0;
  const fin = Math.min(pagina * tamano, total);
  return <nav className="panel-paginacion" aria-label={`Paginación de ${etiqueta}`}>
    <span>{inicio}–{fin} de {total}</span>
    <div>
      <button type="button" className="panel-boton-secundario" disabled={ocupado || pagina <= 1} onClick={() => cambiar(pagina - 1)}>Anterior</button>
      <span aria-live="polite">Página {pagina} de {paginas}</span>
      <button type="button" className="panel-boton-secundario" disabled={ocupado || pagina >= paginas} onClick={() => cambiar(pagina + 1)}>Siguiente</button>
    </div>
  </nav>;
}
