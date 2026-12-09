import { useRef, useState } from 'react';

const moneda = new Intl.NumberFormat('es-EC', { style: 'currency', currency: 'USD' });

export default function Facturacion({ pedido, nuevoPedido }) {
  const [tipo, setTipo] = useState('CONSUMIDOR_FINAL');
  const [donacion, setDonacion] = useState(0);
  const [enviando, setEnviando] = useState(false);
  const [pendiente, setPendiente] = useState(null);
  const [confirmado, setConfirmado] = useState(null);
  const [error, setError] = useState('');
  const enCurso = useRef(false);

  async function guardar(evento) {
    evento.preventDefault();
    if (enCurso.current) return;
    const campos = new FormData(evento.currentTarget);
    const solicitud = pendiente ?? {
      tipo, donacion,
      ...(tipo !== 'CONSUMIDOR_FINAL' && {
        documento: campos.get('documento').trim(),
        nombre: campos.get('nombre').trim(),
        telefono: campos.get('telefono').trim(),
        direccion: campos.get('direccion').trim(),
        email: campos.get('email').trim(),
      }),
    };
    enCurso.current = true;
    setPendiente(solicitud);
    setEnviando(true);
    setError('');
    try {
      const respuesta = await fetch(`/api/pedidos/${pedido.id}/facturacion`, {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(solicitud), signal: AbortSignal.timeout(20000),
      });
      const datos = await respuesta.json();
      if (!respuesta.ok) {
        if (respuesta.status >= 400 && respuesta.status < 500) setPendiente(null);
        throw new Error(datos.error || 'No se pudo confirmar la facturación.');
      }
      if (datos.id?.toLowerCase() !== pedido.id.toLowerCase() || datos.estado !== 'EN_COBRO') {
        throw new Error('La respuesta no pudo verificarse. Reintenta con los mismos datos.');
      }
      setConfirmado(datos);
      setPendiente(null);
    } catch (fallo) {
      setError(['TypeError', 'SyntaxError', 'TimeoutError'].includes(fallo.name)
        ? 'No se pudo verificar el guardado. Pulsa Reintentar con los mismos datos.'
        : fallo.message);
    } finally {
      setEnviando(false);
      enCurso.current = false;
    }
  }

  return (
    <section className="estado resumen" aria-labelledby="titulo-guardado">
      <h2 id="titulo-guardado" className="titulo-seccion">
        {confirmado ? 'Datos confirmados' : 'Datos de facturación'}
      </h2>
      <p>{pedido.modalidad === 'LOCAL' ? 'Para comer aquí' : 'Para llevar'} · Pendiente de pago</p>
      <dl>
        <div><dt>Subtotal</dt><dd>{moneda.format(pedido.subtotal)}</dd></div>
        <div><dt>IVA</dt><dd>{moneda.format(pedido.iva)}</dd></div>
        <div><dt>Aporte voluntario</dt><dd>{moneda.format(confirmado?.donacion ?? donacion)}</dd></div>
        <div className="resumen-total"><dt>Total</dt><dd>{moneda.format(confirmado?.total ?? (pedido.total + donacion))}</dd></div>
      </dl>
      {confirmado ? (
        <div role="status">
          <p>{confirmado.tipo_cliente === 'CONSUMIDOR_FINAL' ? 'Consumidor final' : 'Facturación con datos del cliente'}</p>
          <p>El pedido está listo para el siguiente paso de pago.</p>
          <button type="button" className="agregar" onClick={nuevoPedido}>Nuevo pedido</button>
        </div>
      ) : (
        <form className="formulario-factura" onSubmit={guardar}>
          <fieldset disabled={Boolean(pendiente)}>
            <legend>¿A nombre de quién se factura?</legend>
            <label htmlFor="tipo-documento">Tipo de identificación</label>
            <select id="tipo-documento" value={tipo} onChange={(evento) => setTipo(evento.target.value)}>
              <option value="CONSUMIDOR_FINAL">Consumidor final</option>
              <option value="CEDULA">Cédula</option>
              <option value="RUC">RUC</option>
            </select>
            {tipo !== 'CONSUMIDOR_FINAL' && (
              <>
                <label htmlFor="documento">{tipo === 'CEDULA' ? 'Cédula' : 'RUC'}</label>
                <input key={tipo} id="documento" name="documento" inputMode="numeric" required
                  pattern={tipo === 'CEDULA' ? '[0-9]{10}' : '[0-9]{13}'}
                  minLength={tipo === 'CEDULA' ? 10 : 13} maxLength={tipo === 'CEDULA' ? 10 : 13} />
                <label htmlFor="nombre-cliente">Nombre o razón social</label>
                <input id="nombre-cliente" name="nombre" required pattern=".*\S.*" maxLength={255} autoComplete="name" />
                <label htmlFor="direccion-cliente">Dirección (opcional)</label>
                <input id="direccion-cliente" name="direccion" maxLength={255} autoComplete="street-address" />
                <label htmlFor="telefono-cliente">Teléfono (opcional)</label>
                <input id="telefono-cliente" name="telefono" type="tel" maxLength={16}
                  pattern="\+?[0-9]{7,15}" autoComplete="tel" />
                <label htmlFor="email-cliente">Correo electrónico (opcional)</label>
                <input id="email-cliente" name="email" type="email" maxLength={150} autoComplete="email" />
              </>
            )}
            <label htmlFor="donacion">Aporte voluntario</label>
            <select id="donacion" value={donacion} onChange={(evento) => setDonacion(Number(evento.target.value))}>
              <option value="0">Sin aporte</option>
              {[0.5, 1, 1.5, 2].map((aporte) => <option key={aporte} value={aporte}>{moneda.format(aporte)}</option>)}
            </select>
          </fieldset>
          {error && <p role="alert" className="error-pedido">{error}</p>}
          <button type="submit" className="agregar" disabled={enviando}>
            {enviando ? 'Guardando…' : pendiente ? 'Reintentar' : 'Confirmar datos'}
          </button>
        </form>
      )}
      <p className="id-pedido">Identificador <code>{pedido.id}</code></p>
    </section>
  );
}
