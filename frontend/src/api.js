export async function api(ruta, datos, token) {
  const respuesta = await fetch(ruta, {
    ...(datos !== undefined && {
      method: "POST",
      body: JSON.stringify(datos),
    }),
    headers: {
      ...(datos !== undefined && { "Content-Type": "application/json" }),
      ...(token && { "X-Pedido-Token": token }),
    },
    signal: AbortSignal.timeout(25000),
  });
  const contenido = await respuesta.json();
  if (!respuesta.ok) {
    const error = new Error(
      contenido.error || "No se pudo completar la operación.",
    );
    error.status = respuesta.status;
    throw error;
  }
  return contenido;
}
export const dinero = (valor) =>
  new Intl.NumberFormat("es-EC", { style: "currency", currency: "USD" }).format(
    valor,
  );
export const centavos = (valor) => Math.round(Number(valor) * 100);
export const suma = (lineas) =>
  lineas.reduce((total, l) => total + centavos(l.unitario) * l.cantidad, 0) /
  100;
// El servidor redondea el descuento por unidad: ROUND((precio + extras) * porcentaje / 100, 2).
// Aqui se hace igual, en centavos enteros, para que el carrito coincida con el total guardado.
export const descuentoUnidad = (brutoCentavos, promocion) =>
  promocion
    ? Math.round((brutoCentavos * Math.round(promocion.porcentaje * 100)) / 10000)
    : 0;
export function precioConExtras(producto, opciones = {}) {
  const bruto =
    centavos(producto.precio) +
    (producto.extras || []).reduce(
      (total, e) => total + centavos(e.precio) * (opciones[e.codigo] || 0),
      0,
    );
  return (bruto - descuentoUnidad(bruto, producto.promocion)) / 100;
}
export const precioVigente = (producto) => precioConExtras(producto, {});
