import { useEffect, useRef, useState } from "react";
import { api, dinero, precioVigente, suma } from "./api";
import { mensajeCelular } from "./validaciones";
import { Boton, Modal } from "./componentes/Elementos";
import {
  Categorias,
  Catalogo,
  Carrito,
  ProductoDetalle,
} from "./componentes/Catalogo";
import {
  Aporte,
  FormularioFactura,
  Metodos,
  Terminal,
  Puntos,
  Campo,
} from "./componentes/Compra";
import { PagoTarjeta, PagoDeuna } from "./componentes/Pago";
import Ticket from "./componentes/Ticket";
import "./kiosco.css";

const claveSesion = "kfc-kiosco-flujo-v2";
const inicial = () => ({
  etapa: "inicio",
  modalidad: "LOCAL",
  socio: "",
  carrito: [],
  donacion: 0,
  id: null,
  token: null,
  ordenReq: null,
  facturaReq: null,
  pagoReq: null,
});
function sesionInicial() {
  try {
    const guardado = JSON.parse(sessionStorage.getItem(claveSesion));
    return guardado && Array.isArray(guardado.carrito) && guardado.etapa
      ? guardado
      : inicial();
  } catch {
    return inicial();
  }
}
const datosVacios = {
  tipo: "CONSUMIDOR_FINAL",
  documento: "",
  nombre: "",
  direccion: "",
  telefono: "",
  email: "",
};

export default function App() {
  const [flujo, setFlujo] = useState(sesionInicial);
  const [menu, setMenu] = useState(null);
  const [pedido, setPedido] = useState(null);
  const [error, setError] = useState("");
  const [cargando, setCargando] = useState(true);
  const [trabajando, setTrabajando] = useState(false);
  const [categoria, setCategoria] = useState("MAS");
  const [detalle, setDetalle] = useState(null);
  const [acceso, setAcceso] = useState(false);
  const [beneficios, setBeneficios] = useState(false);
  const [formulario, setFormulario] = useState(
    () => flujo.facturaReq || flujo.facturacionLocal || datosVacios,
  );
  const [cancelar, setCancelar] = useState(false);
  const [rechazado, setRechazado] = useState(false);
  const [recuperacion, setRecuperacion] = useState(false);
  const [idAnterior, setIdAnterior] = useState("");
  const [tokenAnterior, setTokenAnterior] = useState("");
  const bloqueo = useRef(false);
  const etapa = flujo.etapa;
  const total = suma(flujo.carrito);
  const unidades = flujo.carrito.reduce((n, p) => n + p.cantidad, 0);

  function cambiar(parche) {
    setFlujo((anterior) => {
      const siguiente = { ...anterior, ...parche };
      sessionStorage.setItem(claveSesion, JSON.stringify(siguiente));
      return siguiente;
    });
  }
  function limpiar() {
    const vacio = inicial();
    sessionStorage.removeItem(claveSesion);
    setFlujo(vacio);
    setPedido(null);
    setError("");
    setFormulario(datosVacios);
    setDetalle(null);
    setCancelar(false);
    setBeneficios(false);
    setRechazado(false);
    setRecuperacion(false);
    setIdAnterior("");
    setTokenAnterior("");
  }
  async function operar(tarea) {
    if (bloqueo.current) return;
    bloqueo.current = true;
    setTrabajando(true);
    setError("");
    try {
      await tarea();
    } catch (fallo) {
      setError(
        ["TypeError", "TimeoutError", "SyntaxError"].includes(fallo.name)
          ? "No se pudo verificar la conexión. Recupera el pedido o reintenta la misma operación."
          : fallo.message,
      );
    } finally {
      bloqueo.current = false;
      setTrabajando(false);
    }
  }
  function aplicarPedido(datos, destino) {
    setPedido(datos);
    let siguiente = destino;
    if (datos.estado === "PAGADO" || datos.estado === "ENTREGADO")
      siguiente = "puntos";
    else if (datos.estado === "EN_COBRO")
      siguiente = flujo.pagoReq ? "terminal" : "pago";
    else if (datos.estado === "CANCELADO") {
      limpiar();
      return;
    } else siguiente = destino || "aporte";
    cambiar({
      id: datos.id,
      modalidad: datos.modalidad,
      etapa: siguiente,
      ordenReq: null,
      facturaReq: datos.estado === "ABIERTO" ? flujo.facturaReq : null,
      pagoReq: datos.estado === "PAGADO" ? null : flujo.pagoReq,
    });
  }
  async function recuperar() {
    if (flujo.id) aplicarPedido(await api("/api/pedidos/" + flujo.id, undefined, flujo.token));
  }

  useEffect(() => {
    let activo = true;
    async function iniciar() {
      try {
        const datos = await api("/api/menu");
        if (!Array.isArray(datos.categorias) || !datos.categorias.length)
          throw new Error("El menú no tiene productos disponibles.");
        if (!activo) return;
        setMenu(datos);
        const otraSucursal = flujo.sucursal && flujo.sucursal !== datos.sucursal;
        const sesionAnteriorSinSucursal = !flujo.sucursal && datos.sucursal !== "071" && (flujo.id || flujo.carrito.length);
        if (otraSucursal || sesionAnteriorSinSucursal) {
          sessionStorage.setItem(`${claveSesion}-respaldo-${flujo.sucursal || "anterior"}`, JSON.stringify(flujo));
          const nuevo = { ...inicial(), sucursal: datos.sucursal };
          sessionStorage.setItem(claveSesion, JSON.stringify(nuevo));
          setFlujo(nuevo);
          setError("La sesión anterior pertenece a otra instalación. Inicia un pedido para esta sucursal.");
          return;
        }
        cambiar({ sucursal: datos.sucursal });
        if (flujo.id && !flujo.token) {
          setError("Este pedido anterior no tiene clave de recuperación. Consulta su historial con el personal o inicia un pedido nuevo.");
          cambiar({ etapa: "inicio", id: null, ordenReq: null, facturaReq: null, pagoReq: null });
        } else if (flujo.id) {
          try {
            const orden = await api("/api/pedidos/" + flujo.id, undefined, flujo.token);
            if (activo) aplicarPedido(orden);
          } catch (fallo) {
            if (activo && !(fallo.status === 404 && flujo.ordenReq))
              setError(fallo.message);
            if (activo && fallo.status === 404 && flujo.ordenReq)
              cambiar({ etapa: "carrito" });
          }
        }
      } catch (fallo) {
        if (activo) setError(fallo.message);
      } finally {
        if (activo) setCargando(false);
      }
    }
    iniciar();
    return () => {
      activo = false;
    };
    // La recuperación se ejecuta una vez al abrir esta pestaña.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    document.querySelector("main")?.scrollTo(0, 0);
  }, [etapa]);

  function irMenu() {
    cambiar({ etapa: "catalogo" });
  }
  function elegirProducto(producto) {
    if (pendiente || ocupado) return;
    setDetalle({
      producto,
    });
  }
  function guardarLinea(linea) {
    const anterior = detalle?.anterior;
    const guardada = { ...linea, id: anterior?.id || crypto.randomUUID() };
    cambiar({
      carrito: anterior
        ? flujo.carrito.map((l) => (l === anterior ? guardada : l))
        : [...flujo.carrito, guardada],
    });
    setDetalle(null);
  }

  async function guardarCarrito() {
    const token = flujo.token || Array.from(crypto.getRandomValues(new Uint8Array(32)), (valor) => valor.toString(16).padStart(2, "0")).join("");
    const ordenReq = flujo.ordenReq || {
      id: crypto.randomUUID(),
      modalidad: flujo.modalidad,
      socio: flujo.socio || null,
      productos: flujo.carrito.map((l) => ({
        sku: l.sku,
        cantidad: l.cantidad,
        extras: Object.fromEntries(
          Object.entries(l.opciones).filter(([, n]) => n > 0),
        ),
      })),
    };
    cambiar({ id: ordenReq.id, token, ordenReq });
    try {
      await api("/api/pedidos", ordenReq, token);
      aplicarPedido(await api("/api/pedidos/" + ordenReq.id, undefined, token), "aporte");
    } catch (fallo) {
      if ([400, 422].includes(fallo.status))
        cambiar({ id: null, token: null, ordenReq: null });
      throw fallo;
    }
  }
  async function confirmarFactura() {
    const solicitud = flujo.facturaReq || {
      ...formulario,
      donacion: flujo.donacion,
    };
    cambiar({ facturaReq: solicitud });
    try {
      await api("/api/pedidos/" + flujo.id + "/facturacion", solicitud, flujo.token);
      cambiar({ facturacionLocal: solicitud });
      aplicarPedido(await api("/api/pedidos/" + flujo.id, undefined, flujo.token));
    } catch (fallo) {
      if (fallo.status === 400) cambiar({ facturaReq: null });
      throw fallo;
    }
  }
  async function pagar(resultado, tipoTarjeta, ganchos = {}) {
    const solicitud = flujo.pagoReq || {
      solicitud: crypto.randomUUID(),
      metodo: flujo.metodo,
      resultado,
      tipoTarjeta,
    };
    cambiar({ pagoReq: solicitud });
    const respuesta = await api(
      "/api/pedidos/" + flujo.id + "/pago",
      solicitud,
      flujo.token,
    );
    cambiar({ pagoReq: null });
    if (respuesta.resultado === "RECHAZADO") {
      setRechazado(true);
      ganchos.rechazado?.();
    } else {
      await ganchos.aprobado?.();
      aplicarPedido(await api("/api/pedidos/" + flujo.id, undefined, flujo.token));
    }
  }
  async function registrarPuntos() {
    const m = mensajeCelular(flujo.socio);
    if (m) throw new Error(m);
    const r = await api("/api/pedidos/" + flujo.id + "/puntos", { socio: flujo.socio }, flujo.token);
    setPedido(await api("/api/pedidos/" + flujo.id, undefined, flujo.token));
    cambiar({ etapa: "ticket", saldoPuntos: r?.saldo ?? null, puntosPendientes: r?.pendientes ?? [] });
  }
  async function abandonar() {
    if (flujo.id) {
      try {
        await api("/api/pedidos/" + flujo.id + "/cancelar", {}, flujo.token);
      } catch (fallo) {
        if (fallo.status !== 404) throw fallo;
      }
    }
    limpiar();
  }

  const etapasCompra = ["categorias", "catalogo", "carrito"];
  const avanzado = !["inicio", "identificacion"].includes(etapa);
  const pendiente = Boolean(
    flujo.ordenReq || flujo.facturaReq || flujo.pagoReq,
  );
  const ocupado = trabajando || cargando;
  const pedir = (tarea) => () => operar(tarea);
  return (
    <div
      className={`kiosco ${acceso ? "accesible" : ""} ${etapa === "catalogo" ? "viendo-catalogo" : ""}`}
    >
      <header className="barra-superior">
        <a
          className="identidad"
          href="#inicio"
          onClick={(e) => {
            e.preventDefault();
            if (!avanzado) limpiar();
          }}
        >
          <span className="sello" aria-hidden="true">
            K
          </span>
          <span>
            Kiosco<span className="submarca">Autoservicio · proyecto KFC</span>
          </span>
        </a>
        <span className="local">Sucursal {menu?.sucursal || "—"}</span>
        <button
          type="button"
          className="acceso"
          aria-pressed={acceso}
          onClick={() => setAcceso(!acceso)}
        >
          Aa<span>Accesibilidad</span>
        </button>
      </header>
      <div className="cuerpo-kiosco">
        {avanzado && (
          <aside className="progreso" aria-label="Progreso del pedido">
            <span className={etapasCompra.includes(etapa) ? "actual" : ""}>
              Menú
            </span>
            <span
              className={["aporte", "factura"].includes(etapa) ? "actual" : ""}
            >
              Tu factura
            </span>
            <span
              className={["pago", "terminal"].includes(etapa) ? "actual" : ""}
            >
              Pago
            </span>
            <span
              className={["puntos", "ticket"].includes(etapa) ? "actual" : ""}
            >
              Tu pedido
            </span>
            <div className="progreso-pie">
              {flujo.modalidad === "LOCAL" ? "Para comer aquí" : "Para llevar"}
              {!(
                pedido?.estado === "PAGADO" || pedido?.estado === "ENTREGADO"
              ) && (
                <button
                  type="button"
                  onClick={() => setCancelar(true)}
                  disabled={ocupado}
                >
                  Cancelar pedido
                </button>
              )}
            </div>
          </aside>
        )}
        <main id="contenido">
          {menu && flujo.sucursal === menu.sucursal && flujo.id && flujo.token && <details className="recuperacion-credenciales">
            <summary>Datos para recuperar este pedido</summary>
            <p>Guarda ambos datos en un lugar privado. Los necesitarás para recuperar el pedido en otra pestaña.</p>
            <p>Identificador <code>{flujo.id}</code></p>
            <p>Clave de recuperación <code>{flujo.token}</code></p>
          </details>}
          {error && (
            <div className="error-global" role="alert">
              <strong>Revisa este paso</strong>
              <p>{error}</p>
              <div>
                <Boton
                  secundario
                  disabled={ocupado}
                  onClick={() => setError("")}
                >
                  Cerrar aviso
                </Boton>
                {flujo.id && (
                  <Boton disabled={ocupado} onClick={pedir(recuperar)}>
                    Recuperar pedido
                  </Boton>
                )}
                {!menu && (
                  <Boton onClick={() => window.location.reload()}>
                    Volver a conectar
                  </Boton>
                )}
              </div>
            </div>
          )}
          {cargando ? (
            <div className="cargando" role="status">
              <div className="rueda" />
              Estamos preparando el menú…
            </div>
          ) : (
            menu && (
              <>
                {etapa === "inicio" && (
                  <section className="bienvenida">
                    <div className="hero-texto">
                      <p className="eyebrow">Hecho a tu gusto</p>
                      <h1>
                        Hoy se pide
                        <br />
                        <em>sin prisa.</em>
                      </h1>
                      <p>
                        Explora el menú, personaliza tu selección y arma tu
                        pedido en pocos pasos.
                      </p>
                      <h2>¿Dónde quieres disfrutarlo?</h2>
                      <div className="modos">
                        <button
                          type="button"
                          onClick={() =>
                            cambiar({
                              modalidad: "LOCAL",
                              etapa: "identificacion",
                            })
                          }
                        >
                          <span aria-hidden="true">⌑</span>
                          <strong>Comer aquí</strong>
                          <small>Disfruta tu pedido en el local</small>
                        </button>
                        <button
                          type="button"
                          onClick={() =>
                            cambiar({
                              modalidad: "LLEVAR",
                              etapa: "identificacion",
                            })
                          }
                        >
                          <span aria-hidden="true">▱</span>
                          <strong>Para llevar</strong>
                          <small>Lo preparamos para tu camino</small>
                        </button>
                      </div>
                      <button
                        type="button"
                        className="texto-boton recuperar-anterior"
                        onClick={() => setRecuperacion(!recuperacion)}
                      >
                        Recuperar un pedido anterior
                      </button>
                      {recuperacion && (
                        <form
                          className="formulario"
                          onSubmit={(e) => {
                            e.preventDefault();
                            operar(async () => {
                              const token = tokenAnterior.trim().toLowerCase();
                              const orden = await api("/api/pedidos/" + idAnterior.trim(), undefined, token);
                              cambiar({ token });
                              aplicarPedido(orden);
                            });
                          }}
                        >
                          <label>
                            Identificador del pedido
                            <input
                              required
                              value={idAnterior}
                              onChange={(e) => setIdAnterior(e.target.value)}
                              pattern="[0-9a-fA-F-]{36}"
                              maxLength={36}
                              autoComplete="off"
                            />
                          </label>
                          <label>
                            Clave de recuperación
                            <input required value={tokenAnterior} onChange={(e) => setTokenAnterior(e.target.value)} pattern="[0-9a-fA-F]{64}" minLength={64} maxLength={64} autoComplete="off" />
                          </label>
                          <button
                            type="submit"
                            className="boton"
                            disabled={ocupado}
                          >
                            Recuperar
                          </button>
                        </form>
                      )}
                    </div>
                    <div className="hero-imagenes">
                      <img
                        className="hero-comida"
                        src="/menu/portada_comida.png"
                        alt="Hamburguesa de pollo, papas y tiras de pollo"
                      />
                    </div>
                  </section>
                )}
                {etapa === "identificacion" && (
                  <section className="pagina-corta">
                    <div className="encabezado-pagina">
                      <p className="eyebrow">
                        Bienvenido a la sucursal {menu.sucursal}
                      </p>
                      <h1>Tu pedido empieza aquí.</h1>
                      <p>
                        Puedes asociar un número para registrar puntos o
                        continuar directamente al menú.
                      </p>
                    </div>
                    <div className="identificacion-opciones">
                      <button
                        type="button"
                        aria-pressed={beneficios}
                        onClick={() => setBeneficios(true)}
                      >
                        <span aria-hidden="true">✦</span>
                        <strong>Con mis beneficios</strong>
                        <small>Identificación de socio</small>
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          cambiar({ socio: "", etapa: "categorias" });
                          setBeneficios(false);
                        }}
                      >
                        <span aria-hidden="true">→</span>
                        <strong>Continuar al menú</strong>
                        <small>Sin asociar un número</small>
                      </button>
                    </div>
                    {beneficios && (
                      <form
                        className="formulario identificar"
                        onSubmit={(e) => {
                          e.preventDefault();
                          cambiar({ etapa: "categorias" });
                        }}
                      >
                        <Campo etiqueta="Número de celular" error={mensajeCelular(flujo.socio)} mostrar={flujo.socio.length > 0} ayuda="Ej. 0991234567">
                          <input
                            autoFocus
                            inputMode="tel"
                            maxLength={16}
                            value={flujo.socio}
                            onChange={(e) => cambiar({ socio: e.target.value.replace(/[^0-9+\s-]/g, "") })}
                            aria-invalid={flujo.socio.length > 0 && !!mensajeCelular(flujo.socio)}
                          />
                        </Campo>
                        <button className="boton" type="submit" disabled={!!mensajeCelular(flujo.socio)}>
                          Identificarme y continuar
                        </button>
                      </form>
                    )}
                    <button
                      type="button"
                      className="texto-boton"
                      onClick={limpiar}
                    >
                      Volver al inicio
                    </button>
                  </section>
                )}
                {etapa === "categorias" && (
                  <Categorias
                    categorias={menu.categorias}
                    elegir={(c) => {
                      setCategoria(c);
                      cambiar({ etapa: "catalogo" });
                    }}
                  />
                )}
                {etapa === "catalogo" && (
                  <Catalogo
                    categorias={menu.categorias}
                    seleccion={categoria}
                    cambiar={setCategoria}
                    detalle={elegirProducto}
                    lineas={flujo.carrito}
                    total={total}
                    revisar={() => cambiar({ etapa: "carrito" })}
                  />
                )}
                {etapa === "carrito" && (
                  <>
                    <Carrito
                      lineas={flujo.carrito}
                      editar={(l) =>
                        setDetalle({ producto: l.producto, anterior: l })
                      }
                      quitar={(linea) =>
                        cambiar({
                          carrito: flujo.carrito.filter((l) => l !== linea),
                        })
                      }
                      continuar={pedir(guardarCarrito)}
                      seguir={irMenu}
                      total={total}
                      bloqueado={ocupado || pendiente}
                    />
                    {flujo.ordenReq && (
                      <div className="pagina-corta">
                        <Boton
                          disabled={ocupado}
                          onClick={pedir(guardarCarrito)}
                        >
                          Reintentar guardado
                        </Boton>
                      </div>
                    )}
                    {!pendiente && (
                      <div className="recomendaciones pagina-corta">
                        <h2>¿Algo más para acompañar?</h2>
                        {menu.categorias
                          .find((c) => c.codigo === "COMPLEMENTOS")
                          ?.productos.slice(0, 3)
                          .map((p) => (
                            <button
                              type="button"
                              key={p.sku}
                              onClick={() => elegirProducto(p)}
                            >
                              {p.nombre}
                              <strong>{dinero(precioVigente(p))} +</strong>
                            </button>
                          ))}
                      </div>
                    )}
                  </>
                )}
                {etapa === "aporte" && pedido && (
                  <Aporte
                    pedido={pedido}
                    valor={flujo.donacion}
                    cambiar={(valor) => cambiar({ donacion: valor })}
                    continuar={() => cambiar({ etapa: "factura" })}
                  />
                )}
                {etapa === "factura" && pedido && (
                  <FormularioFactura
                    datos={{ ...formulario, donacion: flujo.donacion }}
                    cambiar={setFormulario}
                    pedido={pedido}
                    confirmar={pedir(confirmarFactura)}
                    atras={() => cambiar({ etapa: "aporte" })}
                    bloqueado={ocupado || Boolean(flujo.facturaReq)}
                  />
                )}
                {etapa === "factura" && flujo.facturaReq && !ocupado && (
                  <div className="pagina-corta">
                    <Boton onClick={pedir(confirmarFactura)}>
                      Reintentar confirmación
                    </Boton>
                  </div>
                )}
                {etapa === "pago" && pedido && (
                  <Metodos
                    pedido={pedido}
                    disponibles={menu.metodos || []}
                    elegir={(metodo) => {
                      cambiar({ metodo, etapa: "terminal" });
                      setRechazado(false);
                    }}
                  />
                )}
                {etapa === "terminal" && pedido && flujo.metodo === "TARJETA" && (
                  <PagoTarjeta
                    pedido={pedido}
                    pagar={(resultado, tipo, ganchos) => operar(() => pagar(resultado, tipo, ganchos))}
                    volver={() => cambiar({ etapa: "pago" })}
                    bloqueado={ocupado || Boolean(flujo.pagoReq)}
                  />
                )}
                {etapa === "terminal" && pedido && flujo.metodo === "DEUNA" && (
                  <PagoDeuna
                    pedido={pedido}
                    sucursal={menu.sucursal}
                    pagar={(resultado, tipo, ganchos) => operar(() => pagar(resultado, tipo, ganchos))}
                    volver={() => cambiar({ etapa: "pago" })}
                    bloqueado={ocupado || Boolean(flujo.pagoReq)}
                  />
                )}
                {etapa === "terminal" && pedido && flujo.metodo !== "TARJETA" && flujo.metodo !== "DEUNA" && (
                  <Terminal
                    key={flujo.metodo}
                    metodo={flujo.metodo}
                    pedido={pedido}
                    pagar={(resultado, tipo) =>
                      operar(() => pagar(resultado, tipo))
                    }
                    volver={() => cambiar({ etapa: "pago" })}
                    bloqueado={ocupado || Boolean(flujo.pagoReq)}
                    fallo={rechazado}
                  />
                )}
                {etapa === "terminal" && flujo.pagoReq && !ocupado && (
                  <div className="pagina-corta">
                    <Boton onClick={pedir(() => pagar())}>
                      Reintentar el mismo pago
                    </Boton>
                  </div>
                )}
                {etapa === "puntos" && pedido && (
                  <Puntos
                    pedido={pedido}
                    socio={flujo.socio}
                    cambiar={(socio) => cambiar({ socio })}
                    guardar={pedir(registrarPuntos)}
                    terminar={() => cambiar({ etapa: "ticket" })}
                    bloqueado={ocupado}
                  />
                )}
                {etapa === "ticket" && pedido?.documentos && (
                  <Ticket pedido={pedido} nuevo={limpiar} facturacionLocal={flujo.facturacionLocal} token={flujo.token} zonaHoraria={menu.zonaHoraria} saldoPuntos={flujo.saldoPuntos} puntosPendientes={flujo.puntosPendientes} />
                )}
              </>
            )
          )}
        </main>
      </div>
      {etapasCompra.includes(etapa) && etapa !== "carrito" && (
        <div className="barra-carrito">
          <div>
            <span>Tu pedido</span>
            <strong>
              {unidades} {unidades === 1 ? "producto" : "productos"} ·{" "}
              {dinero(total)}
            </strong>
          </div>
          <Boton
            secundario
            disabled={ocupado || pendiente}
            onClick={() => cambiar({ etapa: "categorias" })}
          >
            Categorías
          </Boton>
          <Boton
            disabled={!unidades || ocupado}
            onClick={() => cambiar({ etapa: "carrito" })}
          >
            Revisar pedido →
          </Boton>
        </div>
      )}
      <footer className="nota-simulacion">
        <span>Pagos de prueba · puntos registrados localmente</span>
        <span>Español · USD</span>
      </footer>
      {trabajando && (
        <div className="trabajando" role="status">
          <span className="rueda" />
          Guardando en la sucursal…
        </div>
      )}
      {detalle && (
        <ProductoDetalle
          producto={detalle.producto}
          anterior={detalle.anterior}
          guardar={guardarLinea}
          cerrar={() => setDetalle(null)}
        />
      )}
      {cancelar && (
        <Modal
          titulo="¿Cancelar este pedido?"
          cerrar={() => setCancelar(false)}
        >
          <p>Se cancelará el pedido pendiente y podrás comenzar uno nuevo.</p>
          <div className="acciones">
            <Boton secundario onClick={() => setCancelar(false)}>
              Seguir con mi pedido
            </Boton>
            <Boton disabled={ocupado} onClick={pedir(abandonar)}>
              Sí, cancelar
            </Boton>
          </div>
        </Modal>
      )}
    </div>
  );
}
