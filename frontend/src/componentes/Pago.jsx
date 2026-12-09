import { useEffect, useRef, useState } from "react";
import QRCode from "qrcode";
import { Boton } from "./Elementos";
import { Campo } from "./Compra";
import { dinero } from "../api";
import { mensajeDocumento, mensajeNombre } from "../validaciones";

// Pagos simulados con tarjeta y con Deuna. Todo ocurre en pantalla: no se lee ninguna tarjeta ni se cobra dinero real.
// Al terminar la animación se registra el resultado con el mismo endpoint de siempre (pagar(resultado, tipoTarjeta, ganchos)).
// Nunca se pide el número completo ni el código de seguridad: eso se leería en el datáfono.

const esperar = (ms) => new Promise((resolver) => setTimeout(resolver, ms));

function useInicio(dependencia) {
  const ref = useRef(null);
  useEffect(() => { ref.current?.scrollIntoView({ block: "start", behavior: "smooth" }); }, [dependencia]);
  return ref;
}

function useVivo() {
  const vivo = useRef(true);
  useEffect(() => { vivo.current = true; return () => { vivo.current = false; }; }, []);
  return vivo;
}

const errorUltimos = (v) => (/^[0-9]{4}$/.test(v) ? "" : v ? "Escribe exactamente 4 números." : "Escribe los últimos 4 dígitos de tu tarjeta.");

/* ---------------------------------------------------------------- Tarjeta */

export function PagoTarjeta({ pedido, pagar, volver, bloqueado }) {
  const vivo = useVivo();
  const [fase, setFase] = useState("datos"); // datos | acercar | leyendo | clave | autorizando | aprobado | rechazado
  const [tipo, setTipo] = useState("DEBITO");
  const [cuenta, setCuenta] = useState("AHORROS");
  const [cuotas, setCuotas] = useState("0");
  const [d, setD] = useState({ titular: "", cedula: "", ultimos: "" });
  const [tocado, setTocado] = useState({});
  const inicio = useInicio(fase === "datos");
  const errores = {
    titular: d.titular.trim() ? mensajeNombre(d.titular) : "Escribe el nombre que aparece en la tarjeta.",
    cedula: mensajeDocumento("CEDULA", d.cedula),
    ultimos: errorUltimos(d.ultimos),
  };
  const ver = (k) => Boolean(tocado[k]);
  const cambiar = (e) => setD((a) => ({ ...a, [e.target.name]: e.target.name === "titular" ? e.target.value : e.target.value.replace(/\D/g, "") }));
  const tocar = (e) => setTocado((t) => ({ ...t, [e.target.name]: true }));
  const valido = !errores.titular && !errores.cedula && !errores.ultimos;

  function continuar(e) {
    e.preventDefault();
    setTocado({ titular: true, cedula: true, ultimos: true });
    if (valido) setFase("acercar");
  }

  async function procesar(resultado) {
    setFase("leyendo");
    await esperar(1400);
    if (!vivo.current) return;
    if (tipo === "DEBITO") { setFase("clave"); await esperar(2400); if (!vivo.current) return; }
    setFase("autorizando");
    await esperar(1500);
    if (!vivo.current) return;
    let resuelto = false;
    await pagar(resultado, tipo, {
      aprobado: async () => { resuelto = true; if (vivo.current) setFase("aprobado"); await esperar(1900); },
      rechazado: () => { resuelto = true; if (vivo.current) setFase("rechazado"); },
    });
    // Si no hubo ni aprobación ni rechazo, hubo un error de conexión y el aviso lo muestra la pantalla.
    if (!resuelto && vivo.current) setFase("acercar");
  }

  if (fase === "datos") {
    return (
      <section className="pagina-corta terminal" ref={inicio}>
        <div className="encabezado-pagina">
          <p className="eyebrow">Pago con tarjeta</p>
          <h1>Datos de tu tarjeta</h1>
          <p>Confirma estos datos para validar el pago. Después acercarás tu tarjeta al datáfono.</p>
        </div>
        <form className="formulario pg-form" onSubmit={continuar} noValidate>
          <fieldset>
            <legend>Tipo de tarjeta</legend>
            <div className="pg-opciones" role="group" aria-label="Tipo de tarjeta">
              {[["DEBITO", "Débito"], ["CREDITO", "Crédito"]].map(([v, t]) => (
                <button type="button" key={v} aria-pressed={tipo === v} onClick={() => setTipo(v)}>{t}</button>
              ))}
            </div>
            {tipo === "DEBITO" ? (
              <div className="pg-opciones" role="group" aria-label="Tipo de cuenta">
                {[["AHORROS", "Cuenta de ahorros"], ["CORRIENTE", "Cuenta corriente"]].map(([v, t]) => (
                  <button type="button" key={v} aria-pressed={cuenta === v} onClick={() => setCuenta(v)}>{t}</button>
                ))}
              </div>
            ) : (
              <label>
                ¿A cuántos meses quieres pagar?
                <select value={cuotas} onChange={(e) => setCuotas(e.target.value)}>
                  <option value="0">Corriente (sin intereses)</option>
                  <option value="3">Diferido a 3 meses</option>
                  <option value="6">Diferido a 6 meses</option>
                  <option value="12">Diferido a 12 meses</option>
                </select>
              </label>
            )}
          </fieldset>
          <Campo etiqueta="Nombre del titular" error={errores.titular} mostrar={ver("titular")}>
            <input name="titular" autoComplete="cc-name" maxLength={60} value={d.titular} onChange={cambiar} onBlur={tocar} aria-invalid={ver("titular") && !!errores.titular} />
          </Campo>
          <div className="dos-campos">
            <Campo etiqueta="Cédula del titular" error={errores.cedula} mostrar={ver("cedula")} ayuda="10 dígitos">
              <input name="cedula" inputMode="numeric" maxLength={10} value={d.cedula} onChange={cambiar} onBlur={tocar} aria-invalid={ver("cedula") && !!errores.cedula} />
            </Campo>
            <Campo etiqueta="Últimos 4 dígitos de la tarjeta" error={errores.ultimos} mostrar={ver("ultimos")} ayuda="Solo los 4 finales">
              <input name="ultimos" inputMode="numeric" maxLength={4} value={d.ultimos} onChange={cambiar} onBlur={tocar} aria-invalid={ver("ultimos") && !!errores.ultimos} />
            </Campo>
          </div>
          <p className="pg-seguro"><span aria-hidden="true">🔒</span> No pedimos el número completo ni el código de seguridad: la tarjeta se lee en el datáfono.</p>
          <div className="acciones">
            <Boton secundario onClick={volver} disabled={bloqueado}>Cambiar método</Boton>
            <button type="submit" className="boton">Continuar al datáfono</button>
          </div>
        </form>
      </section>
    );
  }

  const textos = {
    acercar: ["Acerca, inserta o desliza tu tarjeta", "Sigue las instrucciones del datáfono."],
    leyendo: ["Leyendo tarjeta…", "No retires la tarjeta."],
    clave: ["Digita tu clave en el datáfono", "Presiona ENTER para confirmar."],
    autorizando: ["Autorizando con tu banco…", "Esto toma unos segundos."],
    aprobado: ["Pago aprobado", "Puedes retirar tu tarjeta."],
    rechazado: ["Transacción rechazada", "Tu banco no autorizó el pago."],
  }[fase];
  const ocupado = ["leyendo", "clave", "autorizando", "aprobado"].includes(fase);
  const etiquetaTipo = tipo === "DEBITO" ? "DÉBITO" : "CRÉDITO";

  return (
    <section className="pagina-corta terminal" ref={inicio}>
      <div className="encabezado-pagina">
        <p className="eyebrow">Pago con tarjeta</p>
        <h1>{fase === "aprobado" ? "¡Pago aprobado!" : "Usa el datáfono"}</h1>
        <p>{tipo === "DEBITO" ? `Débito · cuenta ${cuenta === "AHORROS" ? "de ahorros" : "corriente"}` : cuotas === "0" ? "Crédito · corriente" : `Crédito · diferido a ${cuotas} meses`} · •••• {d.ultimos}</p>
      </div>
      <div className={`pg-escena pg-${fase}`}>
        <div className="datafono" aria-hidden="false">
          <div className="datafono-pantalla" role="status" aria-live="polite">
            <small>DATÁFONO · SIMULACIÓN</small>
            <strong>{dinero(pedido.total)}</strong>
            <span className="datafono-estado">
              {fase === "aprobado" && <i className="pg-check" aria-hidden="true">✓</i>}
              {fase === "rechazado" && <i className="pg-x" aria-hidden="true">✕</i>}
              {textos[0]}
            </span>
            {fase === "clave" && <span className="pg-pin" aria-hidden="true"><i /><i /><i /><i /></span>}
            {["leyendo", "autorizando"].includes(fase) && <span className="pg-barra" aria-hidden="true"><i /></span>}
            <small>{textos[1]}</small>
          </div>
          <div className="datafono-lector" aria-hidden="true"><i /><i /><i /></div>
          <div className="datafono-teclas" aria-hidden="true">{Array.from({ length: 12 }, (_, i) => <i key={i} />)}</div>
        </div>
        <div className="tarjeta-sim" aria-hidden="true">
          <span className="tarjeta-chip" />
          <span className="tarjeta-numero">•••• •••• •••• {d.ultimos}</span>
          <span className="tarjeta-pie"><b>{d.titular.trim().toUpperCase() || "TITULAR"}</b><em>{etiquetaTipo}</em></span>
        </div>
      </div>
      {fase === "rechazado" && <p role="alert" className="aviso-rechazo">Pago rechazado. El pedido sigue pendiente de cobro. Puedes intentar de nuevo con otra tarjeta o elegir otro método.</p>}
      <div className="acciones">
        {fase === "rechazado" ? (
          <Boton secundario onClick={() => setFase("datos")}>Usar otra tarjeta</Boton>
        ) : (
          <Boton secundario disabled={ocupado || bloqueado} onClick={() => setFase("datos")}>Editar mis datos</Boton>
        )}
        <Boton disabled={ocupado || bloqueado} onClick={() => (fase === "rechazado" ? setFase("acercar") : procesar("APROBADO"))}>
          {fase === "rechazado" ? "Intentar de nuevo" : ocupado ? "Procesando…" : "Acercar tarjeta al datáfono"}
        </Boton>
      </div>
      {fase === "acercar" && (
        <button type="button" className="texto-boton" disabled={bloqueado} onClick={() => procesar("RECHAZADO")}>
          Probar una tarjeta rechazada
        </button>
      )}
    </section>
  );
}

/* ------------------------------------------------------------------ Deuna */

const DURACION_QR = 120;
const nuevaReferencia = (pedido) => `${pedido.id.slice(0, 8).toUpperCase()}-${Math.random().toString(36).slice(2, 6).toUpperCase()}`;
const reloj = (s) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;

export function PagoDeuna({ pedido, sucursal, pagar, volver, bloqueado }) {
  const vivo = useVivo();
  const [referencia, setReferencia] = useState(() => nuevaReferencia(pedido));
  const [qr, setQr] = useState("");
  const [segundos, setSegundos] = useState(DURACION_QR);
  const [fase, setFase] = useState("esperando"); // esperando | escaneando | confirmar | procesando | aprobado | rechazado | vencido
  const activo = ["esperando", "escaneando", "confirmar"].includes(fase);

  useEffect(() => {
    let cancelado = false;
    QRCode.toDataURL(`DEUNA-SIM|${referencia}|${Number(pedido.total).toFixed(2)}|KFC-${sucursal}`, { width: 240, margin: 1, color: { dark: "#1b1b1b" } })
      .then((url) => { if (!cancelado) setQr(url); }).catch(() => { if (!cancelado) setQr(""); });
    return () => { cancelado = true; };
  }, [referencia, pedido.total, sucursal]);

  useEffect(() => {
    if (!activo) return undefined;
    const t = setInterval(() => setSegundos((s) => s - 1), 1000);
    return () => clearInterval(t);
  }, [activo]);
  useEffect(() => { if (segundos <= 0 && activo) setFase("vencido"); }, [segundos, activo]);

  function regenerar() {
    setReferencia(nuevaReferencia(pedido));
    setSegundos(DURACION_QR);
    setFase("esperando");
  }

  async function escanear() {
    setFase("escaneando");
    await esperar(1600);
    if (vivo.current) setFase("confirmar");
  }

  async function confirmar(resultado) {
    setFase("procesando");
    await esperar(1500);
    if (!vivo.current) return;
    let resuelto = false;
    await pagar(resultado, undefined, {
      aprobado: async () => { resuelto = true; if (vivo.current) setFase("aprobado"); await esperar(1900); },
      rechazado: () => { resuelto = true; if (vivo.current) setFase("rechazado"); },
    });
    if (!resuelto && vivo.current) setFase("confirmar");
  }

  const kiosco = {
    esperando: ["Esperando el escaneo…", "Abre Deuna en tu teléfono y escanea el código."],
    escaneando: ["Código detectado", "Abriendo la confirmación en tu teléfono…"],
    confirmar: ["Esperando tu confirmación", "Confirma el pago desde tu teléfono."],
    procesando: ["Procesando el pago…", "No cierres Deuna."],
    aprobado: ["¡Pago recibido!", "Gracias. Estamos generando tu comprobante."],
    rechazado: ["Pago no completado", "Deuna no pudo completar el pago."],
    vencido: ["Código vencido", "Genera un código nuevo para continuar."],
  }[fase];

  return (
    <section className="pagina-corta terminal pg-deuna-pagina">
      <div className="encabezado-pagina">
        <p className="eyebrow">Pago con Deuna</p>
        <h1>{fase === "aprobado" ? "¡Pago recibido!" : "Escanea el código QR"}</h1>
        <p>Abre Deuna en tu teléfono, escanea el código y confirma el pago.</p>
      </div>
      <div className="pg-deuna">
        <div className={`pg-qr pg-qr-${fase}`}>
          <div className="pg-qr-marco">
            {qr ? <img src={qr} alt={`Código QR de pago por ${dinero(pedido.total)}`} width="220" height="220" /> : <span className="pg-qr-cargando" aria-busy="true" />}
            {fase === "vencido" && <div className="pg-qr-velo"><strong>Vencido</strong></div>}
            {fase === "aprobado" && <div className="pg-qr-velo pg-ok"><i>✓</i></div>}
          </div>
          <strong className="pg-monto">{dinero(pedido.total)}</strong>
          <span className="pg-ref">Referencia <code>{referencia}</code></span>
          {activo && (
            <span className="pg-cuenta" aria-label={`El código vence en ${reloj(Math.max(segundos, 0))}`}>
              <span className="pg-cuenta-barra"><i style={{ width: `${Math.max(segundos, 0) / DURACION_QR * 100}%` }} /></span>
              Vence en {reloj(Math.max(segundos, 0))}
            </span>
          )}
          <p className="pg-estado" role="status" aria-live="polite"><b>{kiosco[0]}</b><br />{kiosco[1]}</p>
          {fase === "vencido" && <Boton onClick={regenerar}>Generar nuevo código</Boton>}
          {fase === "rechazado" && <Boton onClick={regenerar}>Intentar de nuevo</Boton>}
        </div>
        <div className="pg-telefono" aria-label="Simulación de tu teléfono">
          <div className="pg-telefono-marco">
            <span className="pg-telefono-ranura" />
            <div className="pg-telefono-pantalla">
              {(fase === "esperando" || fase === "vencido") && (
                <div className="pg-app pg-app-camara">
                  <div className="pg-visor"><i /><i /><i /><i /></div>
                  <p>Apunta la cámara al código QR</p>
                  <button type="button" className="pg-app-boton" disabled={fase === "vencido" || bloqueado} onClick={escanear}>Escanear código</button>
                </div>
              )}
              {fase === "escaneando" && (
                <div className="pg-app pg-app-camara pg-escaneando">
                  <div className="pg-visor"><i /><i /><i /><i /><b /></div>
                  <p>Escaneando…</p>
                </div>
              )}
              {fase === "confirmar" && (
                <div className="pg-app pg-app-pagar">
                  <span className="pg-app-logo">deuna</span>
                  <small>Vas a pagar a</small>
                  <strong>KFC · Sucursal {sucursal}</strong>
                  <span className="pg-app-monto">{dinero(pedido.total)}</span>
                  <small>Desde tu cuenta Deuna</small>
                  <button type="button" className="pg-app-boton" disabled={bloqueado} onClick={() => confirmar("APROBADO")}>Confirmar pago</button>
                  <button type="button" className="pg-app-enlace" disabled={bloqueado} onClick={() => confirmar("RECHAZADO")}>Simular saldo insuficiente</button>
                </div>
              )}
              {fase === "procesando" && (
                <div className="pg-app pg-app-centro"><span className="pg-girar" aria-hidden="true" /><p>Procesando pago…</p></div>
              )}
              {fase === "aprobado" && (
                <div className="pg-app pg-app-centro pg-app-exito"><i className="pg-check" aria-hidden="true">✓</i><p><b>Pago exitoso</b><br />{dinero(pedido.total)} · KFC</p></div>
              )}
              {fase === "rechazado" && (
                <div className="pg-app pg-app-centro pg-app-error"><i className="pg-x" aria-hidden="true">✕</i><p><b>Saldo insuficiente</b><br />No se realizó ningún cobro.</p></div>
              )}
            </div>
          </div>
          <small className="pg-nota">Simulación del teléfono: en la vida real este paso ocurre en la app de Deuna.</small>
        </div>
      </div>
      <div className="acciones">
        <Boton secundario disabled={["procesando", "aprobado"].includes(fase) || bloqueado} onClick={volver}>Cambiar método</Boton>
      </div>
    </section>
  );
}
