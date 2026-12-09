import { useState } from "react";
import { Boton, Totales } from "./Elementos";
import { dinero } from "../api";
import { erroresFactura, mensajeCelular } from "../validaciones";

// Campo con mensaje de ayuda o error bajo el control; el error aparece al salir del campo o al confirmar.
export function Campo({ etiqueta, error, mostrar, ayuda, children }) {
  return (
    <label className={mostrar && error ? "campo-invalido" : ""}>
      {etiqueta}
      {children}
      {mostrar && error ? <small className="campo-mensaje" role="alert">{error}</small> : ayuda ? <small className="campo-ayuda">{ayuda}</small> : null}
    </label>
  );
}

export function Aporte({ pedido, valor, cambiar, continuar }) {
  return (
    <section className="pagina-corta">
      <div className="encabezado-pagina">
        <p className="eyebrow">Un gesto que suma</p>
        <h1>¿Quieres agregar un aporte?</h1>
        <p>
          El aporte es voluntario y se registra por separado.
        </p>
      </div>
      <div className="aporte-icono" aria-hidden="true">
        ♡
      </div>
      <h2>Detalle del pedido</h2>
      <ul className="resumen-extras">
        {pedido.lineas.map((linea) => <li key={linea.id}>
          <div><strong>{linea.cantidad} × {linea.nombre}</strong>
            {linea.extras.map((extra) => <small key={extra.extra}>+ {extra.nombre}: {dinero(extra.pvp_unitario)} × {extra.unidades_por_producto} por unidad</small>)}
          </div><strong>{dinero(linea.total_linea)}</strong>
        </li>)}
      </ul>
      <div className="montos">
        {[0, 0.5, 1, 1.5, 2].map((m) => (
          <button
            key={m}
            type="button"
            aria-pressed={valor === m}
            onClick={() => cambiar(m)}
          >
            {m ? dinero(m) : "Sin aporte"}
          </button>
        ))}
      </div>
      <Totales total={Number(pedido.total) + valor} donacion={valor} />
      <Boton className="ancho" onClick={continuar}>
        {valor ? "Continuar con mi aporte" : "Continuar sin aporte"}
      </Boton>
    </section>
  );
}

export function FormularioFactura({
  datos,
  cambiar,
  confirmar,
  atras,
  bloqueado,
  pedido,
}) {
  const tipo = datos.tipo;
  const [tocados, setTocados] = useState({});
  const errores = tipo === "CONSUMIDOR_FINAL" ? {} : erroresFactura(datos);
  const tocar = (e) => setTocados((t) => ({ ...t, [e.target.name]: true }));
  const ver = (n) => !!tocados[n];
  function campo(evento) {
    cambiar({ ...datos, [evento.target.name]: evento.target.value });
  }
  function enviar(e) {
    e.preventDefault();
    const primero = Object.keys(errores)[0];
    if (primero) {
      setTocados({ documento: true, nombre: true, direccion: true, telefono: true, email: true });
      e.currentTarget.elements[primero]?.focus();
      return;
    }
    confirmar();
  }
  return (
    <section className="pagina-corta">
      <div className="encabezado-pagina">
        <p className="eyebrow">Antes de pagar</p>
        <h1>Tu factura</h1>
        <p>Revisa tus datos antes de confirmarlos.</p>
      </div>
      <form className="formulario" onSubmit={enviar} noValidate>
        <fieldset disabled={bloqueado}>
          <legend>Datos de facturación</legend>
          <div className="tipo-factura">
            {[
              ["CONSUMIDOR_FINAL", "Consumidor final"],
              ["CEDULA", "Cédula"],
              ["RUC", "RUC"],
            ].map(([valor, texto]) => (
              <button
                type="button"
                key={valor}
                aria-pressed={tipo === valor}
                onClick={() => { setTocados({}); cambiar({ ...datos, tipo: valor, documento: "" }); }}
              >
                {texto}
              </button>
            ))}
          </div>
          {tipo !== "CONSUMIDOR_FINAL" && (
            <>
              <Campo etiqueta={tipo === "RUC" ? "RUC · 13 dígitos" : "Cédula · 10 dígitos"} error={errores.documento} mostrar={ver("documento")}>
                <input name="documento" key={tipo} inputMode="numeric" value={datos.documento}
                  onChange={(e) => campo({ target: { name: "documento", value: e.target.value.replace(/\D/g, "") } })} onBlur={tocar}
                  maxLength={tipo === "RUC" ? 13 : 10} autoComplete="off" aria-invalid={ver("documento") && !!errores.documento} />
              </Campo>
              <Campo etiqueta="Nombre o razón social" error={errores.nombre} mostrar={ver("nombre")}>
                <input name="nombre" maxLength={255} value={datos.nombre} onChange={campo} onBlur={tocar} autoComplete="off" aria-invalid={ver("nombre") && !!errores.nombre} />
              </Campo>
              <Campo etiqueta="Dirección (opcional)" error={errores.direccion} mostrar={ver("direccion")}>
                <input name="direccion" maxLength={255} value={datos.direccion} onChange={campo} onBlur={tocar} aria-invalid={ver("direccion") && !!errores.direccion} />
              </Campo>
              <div className="dos-campos">
                <Campo etiqueta="Teléfono (opcional)" error={errores.telefono} mostrar={ver("telefono")} ayuda="Ej. 0991234567">
                  <input name="telefono" type="tel" maxLength={16} value={datos.telefono} onChange={campo} onBlur={tocar} aria-invalid={ver("telefono") && !!errores.telefono} />
                </Campo>
                <Campo etiqueta="Correo (opcional)" error={errores.email} mostrar={ver("email")} ayuda="Ej. nombre@correo.com">
                  <input name="email" type="email" maxLength={150} value={datos.email} onChange={campo} onBlur={tocar} aria-invalid={ver("email") && !!errores.email} />
                </Campo>
              </div>
            </>
          )}
          <label className="check acuerdo">
            <input type="checkbox" required />
            <span>He revisado los datos de facturación.</span>
          </label>
        </fieldset>
        <Totales
          subtotal={pedido.subtotal}
          iva={pedido.iva}
          donacion={datos.donacion}
          total={Number(pedido.total) + datos.donacion}
        />
        <div className="acciones">
          <Boton secundario onClick={atras} disabled={bloqueado}>
            Volver al aporte
          </Boton>
          <button className="boton" type="submit" disabled={bloqueado}>
            Confirmar datos
          </button>
        </div>
      </form>
    </section>
  );
}

export function Metodos({ pedido, disponibles, elegir }) {
  const opciones = [
    ["TARJETA", "Tarjeta", "Crédito o débito", "▤"],
    ["DEUNA", "Deuna", "Billetera digital", "▦"],
    ["EFECTIVO", "Efectivo", "Pago en caja", "$"],
  ].filter(([codigo]) => disponibles.some((m) => m.codigo === codigo));
  return (
    <section className="pagina-corta">
      <div className="encabezado-pagina">
        <p className="eyebrow">Ya casi está</p>
        <h1>¿Cómo vas a pagar?</h1>
        <p>
          {pedido.receptor
            ? "Factura con datos del cliente"
            : "Factura a consumidor final"}
        </p>
        <p>Los pagos son de prueba y no realizan cobros reales.</p>
      </div>
      <Totales
        subtotal={pedido.subtotal}
        iva={pedido.iva}
        donacion={pedido.donacion}
        total={pedido.total}
      />
      <div className="metodos">
        {opciones.map(([codigo, titulo, texto, icono]) => (
          <button type="button" key={codigo} onClick={() => elegir(codigo)}>
            <span className="metodo-icono" aria-hidden="true">
              {icono}
            </span>
            <span>
              <strong>{titulo}</strong>
              <small>{texto}</small>
            </span>
            <span aria-hidden="true">→</span>
          </button>
        ))}
      </div>
    </section>
  );
}

export function Terminal({ metodo, pedido, pagar, volver, bloqueado, fallo }) {
  const [tipo, setTipo] = useState("DEBITO");
  const [cuenta, setCuenta] = useState("AHORROS");
  return (
    <section className="pagina-corta terminal">
      <div className="encabezado-pagina">
        <p className="eyebrow">Pago</p>
        <h1>
          {metodo === "TARJETA"
            ? "Terminal de pago"
            : metodo === "DEUNA"
              ? "Billetera digital"
              : "Pago en caja"}
        </h1>
        <p>
          {metodo === "TARJETA"
            ? "Elige el tipo de tarjeta y registra el resultado del pago de prueba."
            : metodo === "DEUNA"
              ? "Registra el resultado del pago de prueba con billetera digital."
              : "Registra el resultado del pago de prueba en caja."}
        </p>
      </div>
      <div className="terminal-pantalla">
        <span className="terminal-estado">PAGO DE PRUEBA</span>
        <span>Importe a pagar</span>
        <strong>{dinero(pedido.total)}</strong>
        {metodo === "TARJETA" && (
          <>
            <label>
              Tipo de tarjeta
              <select
                disabled={bloqueado}
                value={tipo}
                onChange={(e) => setTipo(e.target.value)}
              >
                <option value="DEBITO">Débito</option>
                <option value="CREDITO">Crédito</option>
              </select>
            </label>
            {tipo === "DEBITO" && (
              <label>
                Tipo de cuenta
                <select
                  disabled={bloqueado}
                  value={cuenta}
                  onChange={(e) => setCuenta(e.target.value)}
                >
                  <option value="AHORROS">Ahorros</option>
                  <option value="CORRIENTE">Corriente</option>
                </select>
              </label>
            )}
          </>
        )}
        {metodo === "DEUNA" && (
          <div className="billetera-token">
            <span>Referencia del pedido</span>
            <code>{pedido.id.slice(0, 8).toUpperCase()}</code>
          </div>
        )}
        <p>Esta operación utiliza dinero ficticio.</p>
      </div>
      {fallo && (
        <p role="alert" className="aviso-rechazo">
          Pago rechazado. El pedido sigue pendiente de cobro. Puedes intentar de
          nuevo o elegir otro método.
        </p>
      )}
      <div className="acciones">
        <Boton secundario disabled={bloqueado} onClick={volver}>
          Cambiar método
        </Boton>
        <Boton disabled={bloqueado} onClick={() => pagar("APROBADO", tipo)}>
          Registrar pago de prueba aprobado
        </Boton>
      </div>
      <button
        type="button"
        className="texto-boton"
        disabled={bloqueado}
        onClick={() => pagar("RECHAZADO", tipo)}
      >
        Probar un pago rechazado
      </button>
    </section>
  );
}

export function Puntos({
  pedido,
  socio,
  cambiar,
  guardar,
  terminar,
  bloqueado,
}) {
  return (
    <section className="pagina-corta">
      <div className="encabezado-pagina">
        <p className="eyebrow">Pago de prueba aprobado</p>
        <h1>Tu compra suma.</h1>
        <p>
          Registra {pedido.puntos_ofrecidos || 0} puntos locales con tu número.
          Estos puntos no están vinculados a un programa de fidelidad externo.
        </p>
      </div>
      <div className="puntos-valor">
        {pedido.puntos_ofrecidos || 0}
        <small>puntos</small>
      </div>
      {pedido.puntos_acreditados > 0 ? (
        <p role="status">
          Ya se registraron {pedido.puntos_acreditados} puntos en este pedido.
        </p>
      ) : (
        <form
          className="formulario"
          onSubmit={(e) => {
            e.preventDefault();
            guardar();
          }}
        >
          <Campo etiqueta="Número de celular" error={mensajeCelular(socio)} mostrar={socio.length > 0} ayuda="Ej. 0991234567">
            <input
              value={socio}
              onChange={(e) => cambiar(e.target.value.replace(/[^0-9+\s-]/g, ""))}
              inputMode="tel"
              maxLength={16}
              disabled={bloqueado}
              aria-invalid={socio.length > 0 && !!mensajeCelular(socio)}
            />
          </Campo>
          <button type="submit" className="boton ancho" disabled={bloqueado || !!mensajeCelular(socio)}>
            Registrar puntos
          </button>
        </form>
      )}
      <Boton
        className="ancho"
        secundario
        disabled={bloqueado}
        onClick={terminar}
      >
        {pedido.puntos_acreditados
          ? "Ver mi ticket"
          : "Continuar sin registrar puntos"}
      </Boton>
    </section>
  );
}
