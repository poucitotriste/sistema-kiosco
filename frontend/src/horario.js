// Solo admite instantes con Z o desplazamiento; las fechas sin zona son ambiguas.
export function formatearInstante(valor, zonaHoraria, opciones = { dateStyle: "medium", timeStyle: "short" }) {
  if (typeof valor !== "string" || !/(?:Z|[+-]\d{2}:\d{2})$/i.test(valor) || !zonaHoraria) return "—";
  const instante = new Date(valor);
  if (Number.isNaN(instante.getTime())) return "—";
  return new Intl.DateTimeFormat("es-EC", { ...opciones, timeZone: zonaHoraria }).format(instante);
}
