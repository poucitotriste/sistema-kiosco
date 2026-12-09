import { useState, useRef, useEffect } from "react";
import { dinero } from "../api";

export function Foto({ src, nombre, className = "" }) {
  const [error, setError] = useState(false);
  return error ? (
    <span className="foto-vacia">Imagen no disponible</span>
  ) : (
    <img
      className={className}
      src={src}
      alt={nombre}
      onError={() => setError(true)}
    />
  );
}
export function Boton({
  children,
  secundario = false,
  className = "",
  ...props
}) {
  return (
    <button
      type="button"
      className={`boton ${secundario ? "secundario" : ""} ${className}`}
      {...props}
    >
      {children}
    </button>
  );
}
export function Cantidad({ cantidad, cambiar, disabled = false }) {
  return (
    <div className="cantidad">
      <button
        type="button"
        aria-label="Reducir cantidad"
        disabled={disabled || cantidad <= 1}
        onClick={() => cambiar(cantidad - 1)}
      >
        −
      </button>
      <output aria-label="Cantidad">{cantidad}</output>
      <button
        type="button"
        aria-label="Aumentar cantidad"
        disabled={disabled || cantidad >= 99}
        onClick={() => cambiar(cantidad + 1)}
      >
        +
      </button>
    </div>
  );
}
export function Totales({ subtotal, iva, donacion = 0, total }) {
  return (
    <dl className="totales">
      {subtotal !== undefined && (
        <>
          <div>
            <dt>Subtotal</dt>
            <dd>{dinero(subtotal)}</dd>
          </div>
          <div>
            <dt>IVA</dt>
            <dd>{dinero(iva)}</dd>
          </div>
        </>
      )}
      {donacion > 0 && (
        <div>
          <dt>Aporte voluntario</dt>
          <dd>{dinero(donacion)}</dd>
        </div>
      )}
      <div className="total">
        <dt>Total</dt>
        <dd>{dinero(total)}</dd>
      </div>
    </dl>
  );
}
export function Modal({ titulo, cerrar, children }) {
  const contenedor = useRef(null);
  const cerrarActual = useRef(cerrar);
  cerrarActual.current = cerrar;
  useEffect(() => {
    const anterior = document.activeElement;
    const elemento = contenedor.current;
    elemento.querySelector("button")?.focus();
    function teclado(evento) {
      if (evento.key === "Escape") {
        evento.preventDefault();
        cerrarActual.current();
      }
      if (evento.key === "Tab") {
        const controles = [
          ...elemento.querySelectorAll(
            "button:not(:disabled),input:not(:disabled),select:not(:disabled),a[href]",
          ),
        ];
        const primero = controles[0],
          ultimo = controles.at(-1);
        if (evento.shiftKey && document.activeElement === primero) {
          evento.preventDefault();
          ultimo?.focus();
        } else if (!evento.shiftKey && document.activeElement === ultimo) {
          evento.preventDefault();
          primero?.focus();
        }
      }
    }
    elemento.addEventListener("keydown", teclado);
    return () => {
      elemento.removeEventListener("keydown", teclado);
      anterior?.focus();
    };
  }, []);
  return (
    <div className="velo" onClick={cerrar}>
      <section
        ref={contenedor}
        className="modal"
        role="dialog"
        aria-modal="true"
        aria-label={titulo}
        onClick={(e) => e.stopPropagation()}
      >
        <header>
          <h2>{titulo}</h2>
          <button
            type="button"
            className="icono"
            aria-label="Cerrar"
            onClick={cerrar}
          >
            ×
          </button>
        </header>
        {children}
      </section>
    </div>
  );
}
