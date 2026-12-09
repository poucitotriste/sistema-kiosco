import { useEffect, useState } from "react";
import DetallePedido from "./DetallePedido.jsx";
import Paginacion from "./Paginacion.jsx";
import Inventario from "./Inventario.jsx";
import Socios from "./Socios.jsx";
import PanelGlobal from "./PanelGlobal.jsx";
import { formatearInstante } from "./horario";

const vacio = { sku: "", nombre: "", descripcion: "", categorias: [], precio: "", imagen: "", disponible: true, nuevo: true };
const categoriaVacia = { codigo: "", nombre: "", imagen: "", nuevo: true };
const moneda = (n) => Number(n || 0).toLocaleString("es-EC", { style: "currency", currency: "USD" });

export default function PanelPersonal({ cuenta, solicitar, recargarCuenta, versionCuentas, children }) {
  const global = cuenta.rol === "ADMIN_GLOBAL";
  const admin = cuenta.rol === "ADMINISTRADOR" || global;
  const nombreRol = global ? "Administrador global" : admin ? "Administrador" : "Empleado";
  const [seccion, setSeccion] = useState(admin ? "resumen" : "pedidos");
  const [pedidos, setPedidos] = useState([]);
  const [recientes, setRecientes] = useState([]);
  const [paginaPedidos, setPaginaPedidos] = useState(1);
  const [totalPedidos, setTotalPedidos] = useState(0);
  const [paginaProductos, setPaginaProductos] = useState(1);
  const [paginaCategorias, setPaginaCategorias] = useState(1);
  const [paginaCategoriasFormulario, setPaginaCategoriasFormulario] = useState(1);
  const [detalle, setDetalle] = useState(null);
  const [pedidoAbierto, setPedidoAbierto] = useState(null);
  const [filtros, setFiltros] = useState({ desde: "", hasta: "", estado: "", buscar: "" });
  const [filtrosAplicados, setFiltrosAplicados] = useState({ desde: "", hasta: "", estado: "", buscar: "" });
  const [resumen, setResumen] = useState(null);
  const [estadisticas, setEstadisticas] = useState(null);
  const [productos, setProductos] = useState([]);
  const [categorias, setCategorias] = useState([]);
  const [cuentas, setCuentas] = useState([]);
  const [busqueda, setBusqueda] = useState("");
  const [categoriaFiltro, setCategoriaFiltro] = useState("");
  const [estadoProducto, setEstadoProducto] = useState("");
  const [producto, setProducto] = useState(vacio);
  const [mostrarFormulario, setMostrarFormulario] = useState(false);
  const [categoriaForm, setCategoriaForm] = useState(null);
  const [perfil, setPerfil] = useState({ nombre: cuenta.nombre, claveActual: "", claveNueva: "", confirmacion: "" });
  const [ocupado, setOcupado] = useState(false);
  const [error, setError] = useState("");
  const [mensaje, setMensaje] = useState("");

  async function operar(fn) {
    setOcupado(true); setError(""); setMensaje("");
    try { await fn(); } catch (fallo) { setError(fallo.message); }
    finally { setOcupado(false); }
  }
  async function cargarPedidos(f = filtrosAplicados, pagina = 1) {
    const consultar = (numero) => solicitar(`/pedidos?${new URLSearchParams({ ...f, pagina: numero })}`);
    let datos = await consultar(pagina);
    const ultima = Math.max(1, Math.ceil(datos.total / 7));
    if (pagina > ultima) {
      pagina = ultima;
      datos = await consultar(pagina);
    }
    setPedidos(datos.pedidos);
    setTotalPedidos(datos.total);
    setPaginaPedidos(pagina);
  }
  async function cargarResumen() {
    const [totales, datos, recientes] = await Promise.all([
      solicitar("/resumen"), solicitar("/estadisticas"), solicitar("/pedidos"),
    ]);
    setResumen(totales); setEstadisticas(datos); setRecientes(recientes);
  }
  async function cargarCatalogo() {
    const [p, c] = await Promise.all([solicitar("/productos"), solicitar("/categorias")]);
    setProductos(p); setCategorias(c);
  }
  async function cargarCuentas() { setCuentas(await solicitar("/cuentas")); }
  useEffect(() => { operar(admin ? cargarResumen : cargarPedidos); }, []);
  useEffect(() => { if (admin && versionCuentas > 0) operar(cargarCuentas); }, [versionCuentas]);

  async function subirImagen(archivo, destino = "producto") {
    if (!archivo) return;
    await operar(async () => {
      if (!["image/jpeg", "image/png", "image/webp"].includes(archivo.type) || archivo.size > 3 * 1024 * 1024) throw new Error("Usa una imagen PNG, JPEG o WebP de hasta 3 MB.");
      const r = await fetch("/api/personal/imagenes", { method: "POST", credentials: "same-origin", headers: { "Content-Type": archivo.type, "X-Kiosco-Request": "1" }, body: archivo });
      const datos = await r.json();
      if (!r.ok) throw new Error(datos.error || "No se pudo cargar la imagen.");
      if (destino === "categoria") setCategoriaForm((c) => ({ ...c, imagen: datos.imagen }));
      else setProducto((p) => ({ ...p, imagen: datos.imagen }));
      setMensaje("Imagen cargada. Guarda los cambios para aplicarla.");
    });
  }

  async function guardarProducto(e) {
    e.preventDefault();
    await operar(async () => {
      if (!producto.categorias.length || !producto.imagen || !Number.isFinite(Number(producto.precio)) || Number(producto.precio) <= 0) throw new Error("Selecciona categorías, imagen y un precio válido.");
      if (!producto.disponible && !window.confirm("¿Desactivar la disponibilidad de este producto?")) return;
      await solicitar("/productos", { ...producto, precio: Number(producto.precio) });
      setProducto(vacio); setMostrarFormulario(false); await cargarCatalogo(); setMensaje("Producto guardado.");
    });
  }

  async function cambiarCategoria(c) {
    if (!window.confirm(`¿${c.activa ? "Desactivar" : "Activar"} la categoría ${c.nombre}?`)) return;
    await operar(async () => { await solicitar(`/categorias/${c.codigo}/estado`, { activa: !c.activa }); await cargarCatalogo(); setMensaje("Categoría actualizada."); });
  }

  async function guardarCategoria(evento) {
    evento.preventDefault();
    await operar(async () => {
      if (!categoriaForm.imagen) throw new Error("Selecciona una imagen para la categoría.");
      await solicitar("/categorias", categoriaForm);
      setCategoriaForm(null);
      await cargarCatalogo();
      setMensaje("Categoría guardada.");
    });
  }

  async function cambiarCuenta(c) {
    if (!window.confirm(`¿${c.activa ? "Desactivar" : "Activar"} la cuenta de ${c.nombre}?`)) return;
    await operar(async () => { await solicitar(`/cuentas/${c.id}/estado`, { activa: !c.activa }); await cargarCuentas(); setMensaje("Cuenta actualizada."); });
  }

  async function guardarPerfil(e) {
    e.preventDefault();
    await operar(async () => {
      if (!perfil.nombre.trim() || perfil.claveNueva.length < 12 || perfil.claveNueva !== perfil.confirmacion || perfil.claveNueva === "12345") throw new Error("Revisa el nombre y las contraseñas. La nueva debe tener al menos 12 caracteres y coincidir con la confirmación.");
      await solicitar("/perfil", perfil); await recargarCuenta();
      setPerfil({ nombre: perfil.nombre.trim(), claveActual: "", claveNueva: "", confirmacion: "" }); setMensaje("Datos actualizados.");
    });
  }

  const filtrados = productos.filter((p) => (!categoriaFiltro || p.categorias?.split(",").includes(categoriaFiltro)) && (!estadoProducto || Boolean(p.disponible && p.activo) === (estadoProducto === "disponible")) && `${p.sku} ${p.nombre}`.toLowerCase().includes(busqueda.toLowerCase()));
  const paginaProductosActual = Math.min(paginaProductos, Math.max(1, Math.ceil(filtrados.length / 7)));
  const paginaCategoriasActual = Math.min(paginaCategorias, Math.max(1, Math.ceil(categorias.length / 7)));
  const productosVisibles = filtrados.slice((paginaProductosActual - 1) * 7, paginaProductosActual * 7);
  const categoriasVisibles = categorias.slice((paginaCategoriasActual - 1) * 7, paginaCategoriasActual * 7);
  const paginaFormularioActual = Math.min(paginaCategoriasFormulario, Math.max(1, Math.ceil(categorias.length / 7)));
  const categoriasFormularioVisibles = categorias.slice((paginaFormularioActual - 1) * 7, paginaFormularioActual * 7);
  const dias = estadisticas ? Array.from({ length: 7 }, (_, indice) => {
    const fecha = new Date(`${estadisticas.hoy}T00:00:00Z`);
    fecha.setUTCDate(fecha.getUTCDate() - 6 + indice);
    const clave = fecha.toISOString().slice(0, 10);
    return { fecha: clave, etiqueta: new Intl.DateTimeFormat("es-EC", { weekday: "short", day: "numeric", timeZone: "UTC" }).format(fecha), ...estadisticas.dias.find((dia) => dia.fecha === clave) };
  }) : [];
  const maximo = Math.max(0, ...dias.map((dia) => Number(dia.ventas || 0)));
  const totalSemana = dias.reduce((total, dia) => total + Number(dia.ventas || 0), 0);
  const cobradosSemana = dias.reduce((total, dia) => total + Number(dia.cobrados || 0), 0);
  const hoy = dias[dias.length - 1];
  const titulos = { resumen: "Resumen", pedidos: "Pedidos", catalogo: "Productos y categorías", inventario: "Inventario", socios: "Socios y puntos", global: "Administración global", cuentas: "Personal", perfil: "Mi cuenta" };
  function navegar(destino, carga) {
    setSeccion(destino); setDetalle(null); setPedidoAbierto(null); setError(""); setMensaje("");
    if (carga) operar(carga);
  }
  function abrirPedido(id) {
    if (pedidoAbierto === id) {
      setPedidoAbierto(null);
      setDetalle(null);
      return;
    }
    setPedidoAbierto(id);
    setDetalle(null);
    operar(async () => setDetalle(await solicitar(`/pedidos/${id}`)));
  }
  return <div className="panel-personal">
    <aside className="panel-lateral">
      <div className="panel-sucursal"><span className="panel-sucursal-icono">K</span><div><strong>Sucursal {cuenta.sucursal}</strong><small>{cuenta.nombre} · {nombreRol}</small></div></div>
      <nav aria-label="Opciones del personal" className="panel-nav">
        {admin && <button type="button" aria-current={seccion === "resumen" ? "page" : undefined} onClick={() => navegar("resumen", cargarResumen)}><span aria-hidden="true">▦</span> Resumen</button>}
        <button type="button" aria-current={seccion === "pedidos" ? "page" : undefined} onClick={() => navegar("pedidos", () => cargarPedidos())}><span aria-hidden="true">☷</span> Pedidos</button>
        {admin && <button type="button" aria-current={seccion === "catalogo" ? "page" : undefined} onClick={() => navegar("catalogo", cargarCatalogo)}><span aria-hidden="true">▧</span> Productos y categorías</button>}
        {admin && <button type="button" aria-current={seccion === "inventario" ? "page" : undefined} onClick={() => navegar("inventario")}><span aria-hidden="true">▤</span> Inventario</button>}
        {admin && <button type="button" aria-current={seccion === "socios" ? "page" : undefined} onClick={() => navegar("socios")}><span aria-hidden="true">★</span> Socios</button>}
        {global && <button type="button" aria-current={seccion === "global" ? "page" : undefined} onClick={() => navegar("global")}><span aria-hidden="true">◎</span> Global</button>}
        {admin && <button type="button" aria-current={seccion === "cuentas" ? "page" : undefined} onClick={() => navegar("cuentas", cargarCuentas)}><span aria-hidden="true">♙</span> Personal</button>}
        <button type="button" aria-current={seccion === "perfil" ? "page" : undefined} onClick={() => navegar("perfil")}><span aria-hidden="true">◉</span> Mi cuenta</button>
      </nav>
      <div className="panel-usuario"><span>{cuenta.nombre.trim().charAt(0).toUpperCase()}</span><div><strong>{cuenta.nombre}</strong><small>{nombreRol}</small></div></div>
    </aside>
    <div className="panel-contenido">
    <div className="panel-titulo"><div><p>Panel de {admin ? "administración" : "personal"} <span> / </span> {titulos[seccion]}</p><h1>{titulos[seccion]}</h1><span>{seccion === "resumen" ? `Hola, ${cuenta.nombre}. Aquí tienes la actividad de tu sucursal.` : `Sucursal ${cuenta.sucursal}`}</span></div>{seccion === "resumen" && <button className="panel-boton-secundario" type="button" disabled={ocupado} onClick={() => operar(cargarResumen)}>↻ &nbsp; Actualizar</button>}</div>
    {ocupado && <p role="status" className="panel-aviso">Cargando…</p>}{error && <p role="alert" className="personal-error panel-aviso">{error}</p>}{mensaje && <p role="status" className="panel-exito panel-aviso">{mensaje}</p>}
    {admin && seccion === "resumen" && resumen && estadisticas && <section aria-label="Resumen de ventas">
      <div className="panel-metricas">
        <article className="panel-metrica"><div><span>Ventas de pedidos de hoy</span><span className="panel-metrica-icono">$</span></div><strong>{moneda(hoy?.ventas)}</strong><small>{hoy?.cobrados || 0} pedidos de hoy cobrados</small></article>
        <article className="panel-metrica"><div><span>Ventas de pedidos de 7 días</span><span className="panel-metrica-icono">↗</span></div><strong>{moneda(totalSemana)}</strong><small>{cobradosSemana} pedidos cobrados</small></article>
        <article className="panel-metrica"><div><span>Pedidos de hoy</span><span className="panel-metrica-icono">☷</span></div><strong>{hoy?.pedidos || 0}</strong><small>Todos los estados</small></article>
        <article className="panel-metrica"><div><span>Productos</span><span className="panel-metrica-icono">▧</span></div><strong>{resumen.productos}</strong><small>En el catálogo de la sucursal</small></article>
      </div>
      <div className="panel-resumen-grid">
        <article className="panel-superficie panel-grafica-card"><div className="panel-seccion-cabecera"><div><h2>Ventas de la semana</h2><p>Pedidos cobrados por fecha de creación</p></div><span className="panel-periodo">Últimos 7 días</span></div>
          <div className="panel-grafica-total"><strong>{moneda(totalSemana)}</strong><span>Total del período</span></div>
          <div className="panel-grafica" aria-label="Ventas de los últimos siete días">
            {dias.map((dia) => <div className="panel-barra-columna" key={dia.fecha}><span className="panel-barra-valor">{moneda(dia.ventas)}</span><div className="panel-barra-pista"><div className={`panel-barra ${dia.fecha === estadisticas.hoy ? "panel-barra-hoy" : ""}`} style={{ height: `${maximo ? (Number(dia.ventas || 0) / maximo) * 100 : 0}%` }} title={`${dia.fecha}: ${moneda(dia.ventas)}`} /></div><span className="panel-barra-dia">{dia.etiqueta.replace(".", "")}</span></div>)}
          </div>
          {maximo === 0 && <p className="panel-grafica-vacia">Aún no hay ventas cobradas en este período.</p>}
        </article>
        <article className="panel-superficie"><div className="panel-seccion-cabecera"><div><h2>Más vendidos</h2><p>Por unidades · pedidos de los últimos 7 días</p></div></div>
          {estadisticas.productos.length ? <ol className="panel-mas-vendidos">{estadisticas.productos.map((p, i) => <li key={`${p.nombre}-${i}`}><span className="panel-rango">{i + 1}</span><div><strong>{p.nombre}</strong><small>{p.unidades} unidades</small></div><b>{moneda(p.importe)}</b></li>)}</ol> : <p className="panel-vacio">Todavía no hay productos vendidos en este período.</p>}
        </article>
      </div>
      <article className="panel-superficie panel-recientes"><div className="panel-seccion-cabecera"><div><h2>Pedidos recientes</h2><p>Últimos movimientos de la sucursal</p></div><button type="button" className="panel-enlace" onClick={() => { const limpios = { desde: "", hasta: "", estado: "", buscar: "" }; setFiltros(limpios); setFiltrosAplicados(limpios); navegar("pedidos", () => cargarPedidos(limpios)); }}>Ver todos →</button></div>
        {recientes.length ? <div className="panel-tabla-scroll"><table className="panel-tabla"><thead><tr><th>Pedido</th><th>Fecha</th><th>Estado</th><th>Total</th><th /></tr></thead><tbody>{recientes.slice(0, 5).map((p) => <tr key={p.pedido}><td><strong>{p.codigo_retiro || p.pedido.slice(0, 8)}</strong></td><td>{formatearInstante(p.creado, cuenta.zonaHoraria)}</td><td><span className={`panel-estado estado-${p.estado.toLowerCase()}`}>{p.estado.replace("_", " ")}</span></td><td>{moneda(p.total_cobrado)}</td><td><button type="button" className="panel-enlace" onClick={() => { const f = { desde: "", hasta: "", estado: "", buscar: p.pedido }; setFiltros(f); setFiltrosAplicados(f); setSeccion("pedidos"); setPedidoAbierto(p.pedido); setDetalle(null); operar(async () => { await cargarPedidos(f); setDetalle(await solicitar(`/pedidos/${p.pedido}`)); }); }}>Detalle</button></td></tr>)}</tbody></table></div> : <p className="panel-vacio">Todavía no hay pedidos registrados.</p>}
      </article>
    </section>}
    {seccion === "pedidos" && <section className="panel-superficie panel-consulta">
      <div className="panel-seccion-cabecera"><div><h2>Pedidos de la sucursal</h2><p>Busca pedidos y consulta su detalle</p></div></div>
      <form className="panel-filtro-form" onSubmit={(e) => { e.preventDefault(); setDetalle(null); setPedidoAbierto(null); setFiltrosAplicados(filtros); operar(() => cargarPedidos(filtros)); }}>
        <div className="panel-filtros">
          <label>Desde<input type="date" value={filtros.desde} onChange={(e) => setFiltros({ ...filtros, desde: e.target.value })} /></label>
          <label>Hasta<input type="date" value={filtros.hasta} onChange={(e) => setFiltros({ ...filtros, hasta: e.target.value })} /></label>
          <label>Estado<select value={filtros.estado} onChange={(e) => setFiltros({ ...filtros, estado: e.target.value })}><option value="">Todos</option>{["ABIERTO", "EN_COBRO", "PAGADO", "ENTREGADO", "CANCELADO"].map((x) => <option key={x}>{x}</option>)}</select></label>
          <label>Identificador o retiro<input value={filtros.buscar} maxLength={64} onChange={(e) => setFiltros({ ...filtros, buscar: e.target.value })} /></label>
        </div><div className="panel-acciones"><button disabled={ocupado}>Aplicar filtros</button><button type="button" className="panel-boton-secundario" onClick={() => { const limpios = { desde: "", hasta: "", estado: "", buscar: "" }; setFiltros(limpios); setFiltrosAplicados(limpios); setDetalle(null); setPedidoAbierto(null); operar(() => cargarPedidos(limpios)); }}>Limpiar</button></div>
      </form>
      <div className="panel-resultados"><strong>Resultados</strong><span>{totalPedidos} pedidos</span></div>
      <ul className="panel-lista panel-lista-pedidos">{pedidos.map((p) => <li key={p.pedido}>
        <div className="pedido-fila"><div><strong>{p.codigo_retiro || p.pedido}</strong><p>{formatearInstante(p.creado, cuenta.zonaHoraria, { dateStyle: "medium", timeStyle: "medium" })} · {p.estado.replace("_", " ")} · {moneda(p.total_cobrado)}</p></div><button type="button" className="panel-boton-secundario" disabled={ocupado} aria-expanded={pedidoAbierto === p.pedido} aria-controls={`detalle-${p.pedido}`} onClick={() => abrirPedido(p.pedido)}>{pedidoAbierto === p.pedido ? "Ocultar detalle" : "Ver detalle"}</button></div>
        {pedidoAbierto === p.pedido && <div id={`detalle-${p.pedido}`} className="pedido-expansion">{detalle && detalle.pedido.pedido.toLowerCase() === p.pedido.toLowerCase() ? <DetallePedido key={p.pedido} zonaHoraria={cuenta.zonaHoraria} detalle={detalle} admin={admin} ocupado={ocupado} solicitar={solicitar} onEntregar={() => { if (window.confirm("¿Marcar este pedido como entregado?")) operar(async () => { await solicitar(`/pedidos/${p.pedido}/entregar`, {}); setDetalle(null); setPedidoAbierto(null); await cargarPedidos(filtrosAplicados, paginaPedidos); setMensaje("Pedido entregado."); }); }} onCancelar={() => { if (window.confirm("¿Cancelar este pedido? Esta acción no se puede deshacer.")) operar(async () => { await solicitar(`/pedidos/${p.pedido}/cancelar`, {}); setDetalle(null); setPedidoAbierto(null); await cargarPedidos(filtrosAplicados, paginaPedidos); setMensaje("Pedido cancelado."); }); }} /> : ocupado ? <p role="status">Cargando detalle…</p> : <p>No se pudo cargar el detalle. Cierra y vuelve a intentarlo.</p>}</div>}
      </li>)}</ul>
      {!pedidos.length && <p>No hay pedidos para estos filtros.</p>}
      <Paginacion etiqueta="pedidos" pagina={paginaPedidos} total={totalPedidos} ocupado={ocupado} cambiar={(pagina) => { setDetalle(null); setPedidoAbierto(null); operar(() => cargarPedidos(filtrosAplicados, pagina)); }} />
    </section>}
    {admin && seccion === "catalogo" && <section className="panel-superficie panel-consulta">
      <div className="panel-seccion-cabecera"><div><h2>Catálogo de productos</h2><p>Consulta y administra la oferta de la sucursal</p></div><button type="button" onClick={() => { setProducto(vacio); setPaginaCategoriasFormulario(1); setMostrarFormulario(true); setTimeout(() => document.getElementById("editar-producto")?.scrollIntoView({ behavior: "smooth", block: "start" }), 0); }}>+ Añadir producto</button></div><div className="panel-filtros"><label>Buscar<input placeholder="Nombre o SKU" value={busqueda} onChange={(e) => { setBusqueda(e.target.value); setPaginaProductos(1); }} /></label><label>Categoría<select value={categoriaFiltro} onChange={(e) => { setCategoriaFiltro(e.target.value); setPaginaProductos(1); }}><option value="">Todas</option>{categorias.map((c) => <option key={c.codigo} value={c.codigo}>{c.nombre}</option>)}</select></label><label>Disponibilidad<select value={estadoProducto} onChange={(e) => { setEstadoProducto(e.target.value); setPaginaProductos(1); }}><option value="">Todas</option><option value="disponible">Disponible</option><option value="inactivo">No disponible</option></select></label></div>
      <div className="panel-resultados"><strong>Productos</strong><span>{filtrados.length} resultados</span></div>
      <ul className="panel-lista panel-productos">{productosVisibles.map((p) => <li key={p.sku}><img src={`/${p.imagen}`} alt="" /><div><strong>{p.nombre}</strong><p>{p.sku} · {moneda(p.pvp)} · {p.disponible && p.activo ? "Disponible" : "No disponible"}</p></div><button className="panel-boton-secundario" type="button" onClick={() => { setProducto({ ...p, categorias: p.categorias ? p.categorias.split(",") : [], precio: String(p.pvp), disponible: Boolean(p.disponible), nuevo: false }); setPaginaCategoriasFormulario(1); setMostrarFormulario(true); setTimeout(() => document.getElementById("editar-producto")?.scrollIntoView({ behavior: "smooth", block: "start" }), 0); }}>Editar</button></li>)}</ul>
      {!filtrados.length && <p className="panel-vacio">No se encontraron productos para estos filtros.</p>}
      <Paginacion etiqueta="productos" pagina={paginaProductosActual} total={filtrados.length} cambiar={setPaginaProductos} />
      {mostrarFormulario && <form id="editar-producto" className="panel-formulario" onSubmit={guardarProducto}><h3>{producto.nuevo ? "Añadir producto" : `Editar ${producto.sku}`}</h3>
        <label>SKU<input required disabled={!producto.nuevo} maxLength={64} pattern="[A-Z0-9_-]+" value={producto.sku} onChange={(e) => setProducto({ ...producto, sku: e.target.value.toUpperCase() })} /></label>
        <label>Nombre<input required maxLength={255} value={producto.nombre} onChange={(e) => setProducto({ ...producto, nombre: e.target.value })} /></label>
        <label>Descripción<input required maxLength={255} value={producto.descripcion} onChange={(e) => setProducto({ ...producto, descripcion: e.target.value })} /></label>
        <label>Precio con IVA<input type="number" min="0.01" max="999999" step="0.01" required disabled={!producto.nuevo && !global} value={producto.precio} onChange={(e) => setProducto({ ...producto, precio: e.target.value })} />{!producto.nuevo && !global && <small>El precio lo define el administrador global.</small>}</label>
        <fieldset><legend>Categorías</legend>{categoriasFormularioVisibles.map((c) => <label className="panel-check" key={c.codigo}><input type="checkbox" checked={producto.categorias.includes(c.codigo)} onChange={(e) => setProducto({ ...producto, categorias: e.target.checked ? [...producto.categorias, c.codigo] : producto.categorias.filter((x) => x !== c.codigo) })} />{c.nombre}</label>)}<Paginacion etiqueta="categorías del producto" pagina={paginaFormularioActual} total={categorias.length} cambiar={setPaginaCategoriasFormulario} /></fieldset>
        <label>Imagen PNG, JPEG o WebP, máximo 3 MB<input type="file" accept="image/png,image/jpeg,image/webp" onChange={(e) => subirImagen(e.target.files[0])} /></label>
        {producto.imagen && <img className="panel-imagen" src={`/${producto.imagen}`} alt="Vista previa del producto" />}
        <label className="panel-check"><input type="checkbox" checked={producto.disponible} onChange={(e) => setProducto({ ...producto, disponible: e.target.checked })} />Disponible en la sucursal</label>
        <div className="panel-acciones"><button disabled={ocupado}>Guardar producto</button><button className="panel-boton-secundario" type="button" onClick={() => { setProducto(vacio); setMostrarFormulario(false); }}>Cancelar</button></div>
      </form>}
      <details className="panel-categorias"><summary>Gestionar categorías <span>{categorias.length}</span></summary>
        <button type="button" onClick={() => setCategoriaForm(categoriaVacia)}>Añadir categoría</button>
        <ul className="panel-lista">{categoriasVisibles.map((c) => <li key={c.codigo}><span>{c.nombre} · {c.activa ? "Activa" : "Inactiva"}</span><div className="panel-acciones"><button className="panel-boton-secundario" type="button" onClick={() => setCategoriaForm({ codigo: c.codigo, nombre: c.nombre, imagen: c.imagen, nuevo: false })}>Editar</button><button className="panel-boton-secundario" type="button" disabled={ocupado} onClick={() => cambiarCategoria(c)}>{c.activa ? "Desactivar" : "Activar"}</button></div></li>)}</ul><Paginacion etiqueta="categorías" pagina={paginaCategoriasActual} total={categorias.length} cambiar={setPaginaCategorias} />
        {categoriaForm && <form className="panel-formulario" onSubmit={guardarCategoria}>
          <h3>{categoriaForm.nuevo ? "Nueva categoría" : "Editar categoría"}</h3>
          <label>Código<input required disabled={!categoriaForm.nuevo} pattern="[A-Z0-9_-]+" maxLength={64} value={categoriaForm.codigo} onChange={(e) => setCategoriaForm({ ...categoriaForm, codigo: e.target.value.toUpperCase() })} /></label>
          <label>Nombre<input required maxLength={255} value={categoriaForm.nombre} onChange={(e) => setCategoriaForm({ ...categoriaForm, nombre: e.target.value })} /></label>
          <label>Imagen PNG, JPEG o WebP, máximo 3 MB<input type="file" accept="image/png,image/jpeg,image/webp" onChange={(e) => subirImagen(e.target.files[0], "categoria")} /></label>
          {categoriaForm.imagen && <img className="panel-imagen" src={`/${categoriaForm.imagen}`} alt="Vista previa de la categoría" />}
          <div className="panel-acciones"><button disabled={ocupado}>Guardar categoría</button><button type="button" className="panel-boton-secundario" onClick={() => setCategoriaForm(null)}>Cancelar</button></div>
        </form>}
      </details>
    </section>}
    {admin && seccion === "inventario" && <Inventario solicitar={solicitar} zonaHoraria={cuenta.zonaHoraria} />}
    {admin && seccion === "socios" && <Socios solicitar={solicitar} zonaHoraria={cuenta.zonaHoraria} />}
    {global && seccion === "global" && <PanelGlobal solicitar={solicitar} zonaHoraria={cuenta.zonaHoraria} />}
    {admin && seccion === "cuentas" && <section className="panel-superficie panel-consulta"><div className="panel-seccion-cabecera"><div><h2>Personal de la sucursal</h2><p>Consulta el estado de las cuentas y gestiona el acceso</p></div><button className="panel-boton-secundario" type="button" onClick={() => operar(cargarCuentas)}>Actualizar lista</button></div><ul className="panel-lista">{cuentas.map((c) => <li key={c.id}><div><strong>{c.nombre}</strong><p>{c.usuario} · {c.rol} · {c.activa ? "Activa" : "Inactiva"}{c.actualizacion_pendiente ? " · Actualización pendiente" : ""}</p></div><button className="panel-boton-secundario" type="button" disabled={ocupado || c.id === cuenta.id} onClick={() => cambiarCuenta(c)}>{c.activa ? "Desactivar" : "Activar"}</button></li>)}</ul><details className="panel-categorias"><summary>Crear cuenta del personal</summary><div className="panel-formulario">{children}</div></details></section>}
    {seccion === "perfil" && <form className="panel-superficie panel-consulta panel-perfil" onSubmit={guardarPerfil}><h2>Datos de acceso</h2><p>Actualiza tu nombre y contraseña.</p><label>Nombre<input required maxLength={255} value={perfil.nombre} onChange={(e) => setPerfil({ ...perfil, nombre: e.target.value })} /></label><label>Contraseña actual<input type="password" required autoComplete="current-password" value={perfil.claveActual} onChange={(e) => setPerfil({ ...perfil, claveActual: e.target.value })} /></label><label>Nueva contraseña<input type="password" required minLength={12} maxLength={128} autoComplete="new-password" value={perfil.claveNueva} onChange={(e) => setPerfil({ ...perfil, claveNueva: e.target.value })} /></label><label>Confirmar nueva contraseña<input type="password" required minLength={12} maxLength={128} autoComplete="new-password" value={perfil.confirmacion} onChange={(e) => setPerfil({ ...perfil, confirmacion: e.target.value })} /></label><button disabled={ocupado}>Actualizar datos</button></form>}
    </div>
  </div>;
}
