import { useState } from "react";
import { Boton, Cantidad, Foto, Modal } from "./Elementos";
import { dinero, precioConExtras, precioVigente } from "../api";

function Promocion({ producto }) {
  if (!producto.promocion) return null;
  return (
    <span className="promo-etiqueta">
      -{producto.promocion.porcentaje}% {producto.promocion.nombre}
    </span>
  );
}

export function ProductoDetalle({ producto, anterior, guardar, cerrar }) {
  const [cantidad, setCantidad] = useState(anterior?.cantidad || 1);
  const [opciones, setOpciones] = useState(anterior?.opciones || {});
  const unitario = precioConExtras(producto, opciones);
  return (
    <Modal titulo={producto.nombre} cerrar={cerrar}>
      <div className="detalle-foto">
        <Foto src={producto.imagen} nombre={producto.nombre} />
      </div>
      <p className="descripcion">{producto.descripcion}</p>
      <p>
        Precio base por unidad: <strong>{dinero(precioVigente(producto))}</strong>
        {producto.promocion && <s className="precio-anterior">{dinero(producto.precio)}</s>} (IVA incluido).{" "}
        <Promocion producto={producto} />
      </p>
      {!!producto.extras?.length && (
        <fieldset className="extras">
          <legend>Personaliza tu producto</legend>
          <p>Los extras elegidos se aplican y cobran en cada unidad de esta línea.</p>
          {producto.extras.map((extra) => (
            <label className="check" key={extra.codigo}>
              <input
                type="checkbox"
                checked={Boolean(opciones[extra.codigo])}
                onChange={(e) =>
                  setOpciones({
                    ...opciones,
                    [extra.codigo]: e.target.checked ? 1 : 0,
                  })
                }
              />
              <span>{extra.nombre}</span>
              <strong>+{dinero(extra.precio)} por unidad</strong>
            </label>
          ))}
        </fieldset>
      )}
      <div className="detalle-total">
        <Cantidad cantidad={cantidad} cambiar={setCantidad} />
        <span>{dinero(unitario)} por unidad · <strong>{dinero((Math.round(unitario * 100) * cantidad) / 100)}</strong> en total</span>
      </div>
      <Boton
        className="ancho"
        onClick={() =>
          guardar({ sku: producto.sku, producto, cantidad, opciones, unitario })
        }
      >
        {anterior ? "Guardar cambios" : "Agregar al pedido"}
      </Boton>
    </Modal>
  );
}

export function Categorias({ categorias, elegir }) {
  return (
    <section className="seleccion-categorias">
      <div className="encabezado-pagina">
        <p className="eyebrow">Nuestro menú</p>
        <h1>¿Qué se te antoja?</h1>
        <p>Elige una categoría para descubrir sus productos.</p>
      </div>
      <div className="categoria-grid">
        {categorias.map((c) => (
          <button type="button" key={c.codigo} onClick={() => elegir(c.codigo)}>
            <div>
              <Foto src={c.imagen} nombre={c.nombre} />
            </div>
            <strong>{c.nombre}</strong>
            <span aria-hidden="true">↗</span>
          </button>
        ))}
      </div>
    </section>
  );
}

function TarjetaProducto({ producto, detalle }) {
  return (
    <button
      type="button"
      className="producto"
      onClick={() => detalle(producto)}
    >
      <div className="producto-foto">
        <Foto
          src={producto.imagen}
          nombre={producto.textoAlternativo || producto.nombre}
        />
      </div>
      <div className="producto-info">
        <h2>{producto.nombre}</h2>
        <p>{producto.descripcion}</p>
        <footer>
          <strong>
            {dinero(precioVigente(producto))}
            {producto.promocion && <s className="precio-anterior">{dinero(producto.precio)}</s>}
          </strong>
          <span className="mas" aria-hidden="true">
            +
          </span>
        </footer>
      </div>
    </button>
  );
}

export function Catalogo({
  categorias,
  seleccion,
  cambiar,
  detalle,
  lineas,
  total,
  revisar,
}) {
  const actual =
    categorias.find((c) => c.codigo === seleccion) || categorias[0];
  const yaMostrados = new Set(actual.productos.map((p) => p.sku));
  const sugerencias = [
    ...new Map(
      categorias
        .flatMap((c) => c.productos)
        .filter((p) => !yaMostrados.has(p.sku))
        .map((p) => [p.sku, p]),
    ).values(),
  ].slice(0, 3);
  const unidades = lineas.reduce((n, p) => n + p.cantidad, 0);
  return (
    <div className="catalogo">
      <nav className="rail" aria-label="Categorías">
        {categorias.map((c) => (
          <button
            type="button"
            aria-pressed={actual.codigo === c.codigo}
            key={c.codigo}
            onClick={() => cambiar(c.codigo)}
          >
            <Foto src={c.imagen} nombre="" />
            <span>{c.nombre}</span>
          </button>
        ))}
      </nav>
      <section className="listado">
        <div className="encabezado-pagina">
          <h1>{actual.nombre}</h1>
          <p>Precios con IVA incluido.</p>
        </div>
        <div
          className={`producto-grid ${actual.productos.length === 1 ? "una-opcion" : ""}`}
        >
          {actual.productos.map((p) => (
            <TarjetaProducto key={p.sku} producto={p} detalle={detalle} />
          ))}
        </div>
        {actual.productos.length < 3 && sugerencias.length > 0 && (
          <section className="mas-opciones">
            <h2>También puedes elegir</h2>
            <div className="producto-grid">
              {sugerencias.map((p) => (
                <TarjetaProducto key={p.sku} producto={p} detalle={detalle} />
              ))}
            </div>
          </section>
        )}
      </section>
      <aside className="pedido-lateral" aria-label="Resumen de tu pedido">
        <header>
          <h2>Tu pedido</h2>
          <span>{unidades}</span>
        </header>
        {lineas.length === 0 ? (
          <div className="pedido-vacio">
            <strong>¿Qué vas a pedir?</strong>
            <p>Elige un producto para comenzar.</p>
          </div>
        ) : (
          <ul>
            {lineas.map((l) => (
              <li key={l.id || l.sku}>
                <Foto src={l.producto.imagen} nombre="" />
                <span>
                  <strong>{l.producto.nombre}</strong>
                  <small>
                    {l.cantidad} × {dinero(l.unitario)}
                  </small>
                </span>
                <b>
                  {dinero((Math.round(l.unitario * 100) * l.cantidad) / 100)}
                </b>
              </li>
            ))}
          </ul>
        )}
        <div className="lateral-total">
          <span>Total</span>
          <strong>{dinero(total)}</strong>
        </div>
        <Boton disabled={!unidades} onClick={revisar}>
          Revisar pedido
        </Boton>
      </aside>
    </div>
  );
}

export function Carrito({
  lineas,
  editar,
  quitar,
  continuar,
  seguir,
  total,
  bloqueado,
}) {
  return (
    <section className="pagina-corta carrito-pagina">
      <div className="encabezado-pagina">
        <p className="eyebrow">Revisa tu selección</p>
        <h1>Tu pedido, a tu gusto.</h1>
      </div>
      {lineas.length === 0 ? (
        <p>Tu carrito está vacío. Elige algo del menú para comenzar.</p>
      ) : (
        <ul className="carrito-lineas">
          {lineas.map((l) => (
            <li key={l.id || l.sku}>
              <Foto src={l.producto.imagen} nombre={l.producto.nombre} />
              <div>
                <h2>{l.producto.nombre}</h2>
                <p>
                  {l.cantidad} × {dinero(l.unitario)}
                </p>
                <p className="extras-texto">Precio base: {dinero(l.producto.precio)} por unidad{l.producto.promocion ? ` · Promoción ${l.producto.promocion.nombre}: -${l.producto.promocion.porcentaje}%` : ""}.</p>
                {(l.producto.extras || []).filter((e) => l.opciones[e.codigo]).map((e) => (
                  <p className="extras-texto" key={e.codigo}>+ {e.nombre}: {dinero(e.precio)} por unidad{l.opciones[e.codigo] > 1 ? ` × ${l.opciones[e.codigo]}` : ""}</p>
                ))}
                <div className="acciones-linea">
                  <button
                    type="button"
                    disabled={bloqueado}
                    onClick={() => editar(l)}
                  >
                    Editar
                  </button>
                  <button
                    type="button"
                    disabled={bloqueado}
                    onClick={() => quitar(l)}
                  >
                    Eliminar
                  </button>
                </div>
              </div>
              <strong>
                {dinero((Math.round(l.unitario * 100) * l.cantidad) / 100)}
              </strong>
            </li>
          ))}
        </ul>
      )}
      <div className="resumen-carrito">
        <span>Total con IVA</span>
        <strong>{dinero(total)}</strong>
      </div>
      <div className="acciones">
        <Boton secundario disabled={bloqueado} onClick={seguir}>
          Seguir eligiendo
        </Boton>
        <Boton disabled={!lineas.length || bloqueado} onClick={continuar}>
          Continuar
        </Boton>
      </div>
    </section>
  );
}
