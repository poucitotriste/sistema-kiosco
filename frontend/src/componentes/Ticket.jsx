import { useEffect, useState } from "react";
import QRCode from "qrcode";
import { Boton, Totales } from "./Elementos";
import { dinero } from "../api";
import { formatearInstante } from "../horario";

export default function Ticket({ pedido, nuevo, facturacionLocal, token, zonaHoraria, saldoPuntos, puntosPendientes = [] }) {
  const [qr, setQr] = useState("");
  const doc = pedido.documentos;
  useEffect(() => {
    let activo = true;
    QRCode.toDataURL("KIOSCO-SIM:" + doc.token_qr, { width: 180, margin: 1 })
      .then((dato) => {
        if (activo) setQr(dato);
      })
      .catch(() => {});
    return () => {
      activo = false;
    };
  }, [doc.token_qr]);
  const pago = pedido.pagos.find((p) => p.estado === "APROBADO");
  return (
    <section className="pagina-corta pagina-ticket">
      <div className="encabezado-pagina">
        <p className="eyebrow">Todo listo</p>
        <h1>Gracias por tu pedido.</h1>
        <p>Conserva este número para retirar tu compra.</p>
      </div>
      <div className="retiro-grande">{doc.codigo_retiro}</div>
      <article className="ticket" aria-label="Comprobante de prueba">
        <header>
          <strong>COMPROBANTE DE PRUEBA</strong>
          <span>
            Sucursal {pedido.sucursal} · {pedido.kiosco}
          </span>
        </header>
        <p>
          {formatearInstante(doc.emitido, zonaHoraria, { dateStyle: "medium", timeStyle: "medium" })}
        </p>
        <p>
          {pedido.modalidad === "LOCAL" ? "Para comer aquí" : "Para llevar"}
        </p>
        <h2>Orden {doc.codigo_retiro}</h2>
        {pedido.puntos_acreditados > 0 && (
          <p className="ticket-puntos">
            ★ +{pedido.puntos_acreditados} puntos acreditados{typeof saldoPuntos === "number" ? ` · Saldo en todas las sucursales: ${saldoPuntos} puntos` : ""}
          </p>
        )}
        {pedido.puntos_acreditados > 0 && puntosPendientes.length > 0 && (
          <p className="campo-ayuda">No hubo conexión con la sucursal {puntosPendientes.join(", ")}; su saldo se sumará cuando vuelva a conectarse.</p>
        )}
        {qr && (
          <img className="qr" src={qr} alt="Código QR del comprobante" />
        )}
        <ul>
          {pedido.lineas.map((l) => (
            <li key={l.id}>
              <div>
                <span>
                  {l.cantidad} × {l.nombre}
                </span>
                <strong>{dinero(l.total_linea)}</strong>
              </div>
              {l.extras.map((e) => (
                <small key={e.extra}>+ {e.nombre}: {dinero(e.pvp_unitario)} × {e.unidades_por_producto} por unidad</small>
              ))}
            </li>
          ))}
        </ul>
        <Totales
          subtotal={pedido.subtotal}
          iva={pedido.iva}
          donacion={pedido.donacion}
          total={pedido.total}
        />
        <p>Pago de prueba {pago?.metodo} · aprobado</p>
        <p>Número de factura de prueba {doc.factura}</p>
        <p>Identificador del pedido <code>{pedido.id}</code></p>
        <p>Clave de recuperación <code>{token}</code></p>
        <p>
          {doc.emisor_nombre}
          <br />
          {doc.direccion_sucursal}
        </p>
        {facturacionLocal && <p>
          {facturacionLocal.tipo === "CONSUMIDOR_FINAL" ? "Consumidor final" : facturacionLocal.nombre}
          {facturacionLocal.documento && <><br />{facturacionLocal.documento}</>}
        </p>}
        <footer>Documento sin autorización fiscal</footer>
      </article>
      <div className="acciones">
        <Boton secundario onClick={() => window.print()}>
          Imprimir comprobante
        </Boton>
        <Boton onClick={nuevo}>Finalizar</Boton>
      </div>
    </section>
  );
}
