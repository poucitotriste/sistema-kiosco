import { useEffect, useState } from "react";
import "./personal.css";
import PanelPersonal from "./PanelPersonal.jsx";

async function solicitar(ruta, datos) {
  const respuesta = await fetch(`/api/personal${ruta}`, {
    credentials: "same-origin",
    ...(datos && { method: "POST", headers: { "Content-Type": "application/json", "X-Kiosco-Request": "1" }, body: JSON.stringify(datos) }),
  });
  const contenido = await respuesta.json();
  if (!respuesta.ok) {
    const error = new Error(contenido.error || "No se pudo completar la operación.");
    error.status = respuesta.status;
    throw error;
  }
  return contenido;
}

export default function Personal() {
  const [cuenta, setCuenta] = useState(null);
  const [cargando, setCargando] = useState(true);
  const [ocupado, setOcupado] = useState(false);
  const [error, setError] = useState("");
  const [mensaje, setMensaje] = useState("");
  const [usuario, setUsuario] = useState("");
  const [clave, setClave] = useState("");
  const [nombre, setNombre] = useState("");
  const [nueva, setNueva] = useState("");
  const [confirmacion, setConfirmacion] = useState("");
  const [nuevoUsuario, setNuevoUsuario] = useState("");
  const [nuevoNombre, setNuevoNombre] = useState("");
  const [nuevoRol, setNuevoRol] = useState("EMPLEADO");
  const [versionCuentas, setVersionCuentas] = useState(0);

  async function cargar() {
    const datos = await solicitar("/sesion");
    if (!datos.actualizacion_pendiente) {
      await solicitar(datos.rol === "EMPLEADO" ? "/panel/empleado" : "/panel/administrador");
    }
    setCuenta(datos);
    setNombre(datos.nombre);
  }
  useEffect(() => {
    cargar().catch((fallo) => { if (fallo.status !== 401) setError(fallo.message); }).finally(() => setCargando(false));
  }, []);

  async function operar(accion) {
    setOcupado(true);
    setError("");
    setMensaje("");
    try { await accion(); } catch (fallo) { setError(fallo.message); }
    finally { setOcupado(false); }
  }

  async function entrar(evento) {
    evento.preventDefault();
    await operar(async () => {
      await solicitar("/entrar", { usuario, clave });
      setClave("");
      await cargar();
    });
  }

  async function actualizar(evento) {
    evento.preventDefault();
    await operar(async () => {
      if (!nombre.trim()) throw new Error("Escribe tu nombre.");
      if (nueva.length < 12 || nueva.length > 128 || nueva === "12345") throw new Error("La nueva contraseña debe tener entre 12 y 128 caracteres y ser distinta de la temporal.");
      if (nueva !== confirmacion) throw new Error("Las contraseñas no coinciden.");
      await solicitar("/primer-acceso", { nombre, clave: nueva, confirmacion });
      setNueva("");
      setConfirmacion("");
      await cargar();
      setMensaje("Datos actualizados correctamente.");
    });
  }

  async function crearCuenta(evento) {
    evento.preventDefault();
    await operar(async () => {
      if (!/^[a-z0-9._-]{3,64}$/.test(nuevoUsuario.trim().toLowerCase()) || !nuevoNombre.trim()) throw new Error("Revisa el usuario y el nombre.");
      await solicitar("/cuentas", { usuario: nuevoUsuario, nombre: nuevoNombre, rol: nuevoRol });
      setNuevoUsuario("");
      setNuevoNombre("");
      setVersionCuentas((version) => version + 1);
      setMensaje("Cuenta creada. La persona deberá actualizar sus datos al entrar.");
    });
  }

  return (
    <main className="personal">
      <header className="personal-cabecera"><a className="personal-marca" href="/"><span className="personal-marca-icono">K</span><span>KFC <small>Portal de personal</small></span></a><div className="personal-cabecera-acciones"><a href="/">Volver al kiosco</a>{cuenta && <button className="personal-salir" disabled={ocupado} onClick={() => operar(async () => { await solicitar("/salir", {}); Object.keys(sessionStorage).filter((clave) => clave.startsWith("kfc-clave-anterior-")).forEach((clave) => sessionStorage.removeItem(clave)); setCuenta(null); setMensaje("Sesión cerrada."); })}>Cerrar sesión</button>}</div></header>
      <section className={`personal-contenido ${cuenta && !cuenta.actualizacion_pendiente ? "personal-contenido-panel" : ""}`}>
        {cargando ? <p role="status">Comprobando sesión…</p> : !cuenta ? (
          <form className="personal-tarjeta" onSubmit={entrar}>
            <h1>Acceso del personal</h1>
            <p className="personal-ayuda">Ingresa con tu usuario y contraseña. Los administradores globales usan la misma cuenta en cualquier sucursal.</p>
            <label>Usuario<input autoComplete="username" required value={usuario} onChange={(e) => setUsuario(e.target.value)} /></label>
            <label>Contraseña<input type="password" autoComplete="current-password" required value={clave} onChange={(e) => setClave(e.target.value)} /></label>
            <button className="personal-enviar" disabled={ocupado}>{ocupado ? "Ingresando…" : "Iniciar sesión"}</button>
          </form>
        ) : cuenta.actualizacion_pendiente ? (
          <form className="personal-tarjeta" onSubmit={actualizar}>
            <h1>Actualiza tus datos</h1>
            <p>Antes de continuar, confirma tu nombre y establece una contraseña nueva.</p>
            <label>Nombre completo<input required maxLength={255} value={nombre} onChange={(e) => setNombre(e.target.value)} /></label>
            <label>Nueva contraseña<input type="password" autoComplete="new-password" required minLength={12} maxLength={128} value={nueva} onChange={(e) => setNueva(e.target.value)} /></label>
            <label>Confirmar contraseña<input type="password" autoComplete="new-password" required minLength={12} maxLength={128} value={confirmacion} onChange={(e) => setConfirmacion(e.target.value)} /></label>
            <button className="personal-enviar" disabled={ocupado}>Guardar y continuar</button>
          </form>
        ) : (
          <div className="personal-panel-contenedor">
            <PanelPersonal cuenta={cuenta} solicitar={solicitar} recargarCuenta={cargar} versionCuentas={versionCuentas}>
            {(cuenta.rol === "ADMINISTRADOR" || cuenta.rol === "ADMIN_GLOBAL") && <form onSubmit={crearCuenta}>
              <h2>Crear cuenta del personal</h2>
              <label>Usuario<input required minLength={3} maxLength={64} value={nuevoUsuario} onChange={(e) => setNuevoUsuario(e.target.value)} /></label>
              <label>Nombre inicial<input required maxLength={255} value={nuevoNombre} onChange={(e) => setNuevoNombre(e.target.value)} /></label>
              <label>Rol<select value={nuevoRol} onChange={(e) => setNuevoRol(e.target.value)}><option value="EMPLEADO">Empleado</option><option value="ADMINISTRADOR">Administrador</option></select></label>
              <button disabled={ocupado}>Crear cuenta</button>
              {error && <p className="personal-error" role="alert">{error}</p>}
              {mensaje && <p role="status">{mensaje}</p>}
            </form>}
            </PanelPersonal>
          </div>
        )}
        {(!cuenta || cuenta.actualizacion_pendiente) && error && <p className="personal-error" role="alert">{error}</p>}
        {(!cuenta || cuenta.actualizacion_pendiente) && mensaje && <p role="status">{mensaje}</p>}
      </section>
    </main>
  );
}
