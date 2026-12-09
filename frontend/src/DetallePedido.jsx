import { useState } from "react";
import { formatearInstante } from "./horario";

const moneda = (valor) => Number(valor || 0).toLocaleString("es-EC", { style: "currency", currency: "USD" });

function Totales({ datos, total }) {
  return <dl className="detalle-totales">
    <div><dt>Subtotal</dt><dd>{moneda(datos.subtotal)}</dd></div>
    {Number(datos.descuento) > 0 && <div><dt>Descuento</dt><dd>−{moneda(datos.descuento)}</dd></div>}
    <div><dt>IVA</dt><dd>{moneda(datos.iva)}</dd></div>
    <div><dt>Aporte</dt><dd>{moneda(datos.donacion)}</dd></div>
    <div className="detalle-total"><dt>Total</dt><dd>{moneda(total)}</dd></div>
  </dl>;
}

function Factura({ datos, zonaHoraria }) {
  const { factura, lineas, extras, pago } = datos;
  return <article className="factura-imprimible" aria-label="Factura de prueba">
    <header className="factura-cabecera">
      <div><span className="factura-marca">KFC</span><h3>{factura.emisor_nombre}</h3><p>RUC {factura.emisor_ruc}</p><p>{factura.direccion_sucursal}</p></div>
      <div><strong>FACTURA DE PRUEBA</strong><p>N.º {factura.numero}</p><p>Emitida {formatearInstante(factura.fecha, zonaHoraria)}</p></div>
    </header>
    <div className="factura-seccion"><h4>Datos del cliente</h4>
      <p><strong>Nombre:</strong> {factura.nombre_cliente || "Consumidor final"}</p>
      {factura.documento && <p><strong>Documento:</strong> {factura.documento}</p>}
      {factura.direccion_cliente && <p><strong>Dirección:</strong> {factura.direccion_cliente}</p>}
      {factura.telefono_cliente && <p><strong>Teléfono:</strong> {factura.telefono_cliente}</p>}
      {factura.email_cliente && <p><strong>Correo:</strong> {factura.email_cliente}</p>}
    </div>
    <div className="factura-seccion"><h4>Detalle de la compra</h4>
      <div className="factura-tabla-scroll"><table className="factura-tabla"><thead><tr><th>Producto</th><th>Cant.</th><th>Precio unitario</th><th>Total</th></tr></thead><tbody>
        {lineas.map((linea) => <tr key={linea.linea}><td><strong>{linea.nombre}</strong><small>{linea.sku}</small>{extras.filter((extra) => extra.detalle === linea.linea).map((extra) => <small key={`${extra.detalle}-${extra.extra}`}>+ {extra.nombre} × {extra.unidades_por_producto} ({moneda(extra.pvp_unitario)} c/u)</small>)}</td><td>{linea.cantidad}</td><td>{moneda(Number(linea.pvp_unitario) + Number(linea.extra_por_unidad || 0))}</td><td>{moneda(linea.total_linea)}</td></tr>)}
      </tbody></table></div>
      <Totales datos={factura} total={factura.total_cobrado} />
    </div>
    <div className="factura-pie"><p>Pago de prueba: {pago?.metodo || "No disponible"} {pago && `· ${moneda(pago.monto)}`}</p><p>Pedido {factura.codigo_retiro || factura.pedido} · {factura.modalidad === "LOCAL" ? "Para comer aquí" : "Para llevar"}</p><strong>Documento de prueba sin autorización fiscal</strong></div>
  </article>;
}

export default function DetallePedido({ detalle, admin, ocupado, onEntregar, onCancelar, solicitar, zonaHoraria }) {
  const [factura, setFactura] = useState(null);
  const [cargandoFactura, setCargandoFactura] = useState(false);
  const [errorFactura, setErrorFactura] = useState("");
  const { pedido, lineas, extras, pagos = [] } = detalle;
  const claveSesion = `kfc-clave-anterior-${pedido.pedido.toLowerCase()}`;
  const [recuperacion, setRecuperacion] = useState(() => {
    try {
      const guardado = JSON.parse(sessionStorage.getItem(claveSesion));
      return guardado && /^[a-f0-9]{64}$/.test(guardado.clave) ? guardado : null;
    } catch { return null; }
  });
  const [preparandoClave, setPreparandoClave] = useState(false);
  const [errorClave, setErrorClave] = useState("");
  const [claveAsignada, setClaveAsignada] = useState(Boolean(pedido.tiene_clave_recuperacion));

  async function verFactura() {
    if (factura) { setFactura(null); return; }
    setCargandoFactura(true);
    setErrorFactura("");
    try { setFactura(await solicitar(`/pedidos/${pedido.pedido}/factura`)); }
    catch (error) { setErrorFactura(error.message); }
    finally { setCargandoFactura(false); }
  }

  async function habilitarRecuperacion() {
    if (!recuperacion && !window.confirm("¿Asignar una clave de recuperación a este pedido anterior?")) return;
    const clave = recuperacion?.clave || Array.from(crypto.getRandomValues(new Uint8Array(32)), (valor) => valor.toString(16).padStart(2, "0")).join("");
    const pendiente = { clave, confirmada: false };
    try {
      sessionStorage.setItem(claveSesion, JSON.stringify(pendiente));
      setRecuperacion(pendiente);
      setPreparandoClave(true);
      setErrorClave("");
      await solicitar(`/pedidos/${pedido.pedido}/clave-recuperacion`, { clave });
      setClaveAsignada(true);
      const confirmada = { clave, confirmada: true };
      sessionStorage.setItem(claveSesion, JSON.stringify(confirmada));
      setRecuperacion(confirmada);
    } catch (error) { setErrorClave(error.message); }
    finally { setPreparandoClave(false); }
  }

  return <div className="panel-detalle">
    <div className="detalle-encabezado"><div><h3>Detalle del pedido</h3><p>Identificador {pedido.pedido}</p></div><span className={`panel-estado estado-${pedido.estado.toLowerCase()}`}>{pedido.estado.replace("_", " ")}</span></div>
    <dl className="detalle-datos"><div><dt>Fecha</dt><dd>{formatearInstante(pedido.creado, zonaHoraria)}</dd></div><div><dt>Modalidad</dt><dd>{pedido.modalidad === "LOCAL" ? "Comer aquí" : "Para llevar"}</dd></div><div><dt>Número de retiro</dt><dd>{pedido.codigo_retiro || "Aún no asignado"}</dd></div><div><dt>Kiosco</dt><dd>{pedido.kiosco}</dd></div></dl>
    <h4>Productos</h4>
    <ul className="detalle-productos">{lineas.map((linea) => <li key={linea.id}><div><strong>{linea.cantidad} × {linea.nombre}</strong><small>{linea.sku} · {moneda(linea.pvp_unitario)} por unidad</small>{extras.filter((extra) => extra.detalle === linea.id).map((extra) => <small key={`${extra.detalle}-${extra.extra}`}>+ {extra.nombre} × {extra.unidades_por_producto} por unidad · {moneda(extra.pvp_unitario)} c/u</small>)}</div><strong>{moneda(linea.total_linea)}</strong></li>)}</ul>
    <Totales datos={pedido} total={pedido.total_cobrado} />
    <h4>Pagos</h4>
    {pagos.length ? <ul className="detalle-pagos">{pagos.map((pago, indice) => <li key={`${pago.fecha}-${indice}`}><span>{pago.metodo} {pago.tipo_tarjeta && `· ${pago.tipo_tarjeta}`} · {pago.estado}<small>{formatearInstante(pago.fecha, zonaHoraria)}{pago.referencia && ` · Ref. ${pago.referencia}`}</small></span><strong>{moneda(pago.monto)}</strong></li>)}</ul> : <p className="detalle-vacio">Sin pagos registrados.</p>}
    <div className="panel-acciones detalle-acciones">
      {pedido.estado === "PAGADO" && <button type="button" disabled={ocupado} onClick={onEntregar}>{admin ? "Cerrar pedido · entregado" : "Marcar entregado"}</button>}
      {admin && ["ABIERTO", "EN_COBRO"].includes(pedido.estado) && <button type="button" className="panel-boton-secundario" disabled={ocupado} onClick={onCancelar}>Cancelar pedido</button>}
      {admin && pedido.factura && <button type="button" className="panel-boton-secundario" disabled={cargandoFactura} aria-expanded={Boolean(factura)} aria-controls={`factura-${pedido.pedido}`} onClick={verFactura}>{cargandoFactura ? "Cargando factura…" : factura ? "Ocultar factura" : "Ver factura"}</button>}
      {admin && !pedido.factura && <span className="detalle-vacio">Aún no se ha emitido una factura.</span>}
      {admin && pedido.estado !== "CANCELADO" && (!claveAsignada || recuperacion) && !recuperacion?.confirmada && <button type="button" className="panel-boton-secundario" disabled={preparandoClave} onClick={habilitarRecuperacion}>{preparandoClave ? "Preparando clave…" : recuperacion ? "Reintentar clave de recuperación" : "Habilitar recuperación"}</button>}
    </div>
    {errorClave && <p role="alert" className="personal-error">{errorClave}</p>}
    {admin && recuperacion?.confirmada && <div className="recuperacion-credenciales"><p>Entrega estos datos de forma privada a la persona que recuperará el pedido.</p><p>Identificador <code>{pedido.pedido}</code></p><p>Clave de recuperación <code>{recuperacion.clave}</code></p><button type="button" className="panel-boton-secundario" onClick={() => { sessionStorage.removeItem(claveSesion); setRecuperacion(null); }}>Borrar clave de esta pestaña</button></div>}
    {errorFactura && <p role="alert" className="personal-error">{errorFactura}</p>}
    {factura && <div id={`factura-${pedido.pedido}`} className="factura-vista"><div className="factura-herramientas"><div><h4>Factura de prueba</h4><p>Documento generado para este pedido</p></div><button type="button" onClick={() => window.print()}>Imprimir factura</button></div><Factura datos={factura} zonaHoraria={zonaHoraria} /></div>}
  </div>;
}
