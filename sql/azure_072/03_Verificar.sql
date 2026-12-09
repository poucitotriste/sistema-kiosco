-- Consultas de solo lectura para KFC_Azure, despues de 01 y 02.
SET NOCOUNT ON;
IF DB_NAME() <> N'KFC_Azure' OR CONVERT(int, SERVERPROPERTY('EngineEdition')) <> 5
 THROW 51020, 'Conecte directamente a Azure SQL Database KFC_Azure.', 1;
SELECT DB_NAME() AS base_actual, compatibility_level, collation_name
FROM sys.databases WHERE name=DB_NAME();
-- Debe devolver cero filas. Requiere visibilidad de metadatos de los objetos.
SELECT e.tipo,e.nombre AS objeto_faltante
FROM (VALUES
 ('U',N'detalle_extra'),
 ('U',N'detalle'),
 ('U',N'pedido'),
 ('U',N'categoria'),
 ('U',N'producto'),
 ('U',N'categoria_producto'),
 ('U',N'oferta'),
 ('U',N'pago'),
 ('U',N'ticket'),
 ('U',N'factura'),
 ('U',N'sucursal'),
 ('U',N'cliente'),
 ('U',N'grupo_extra'),
 ('U',N'metodo_pago'),
 ('U',N'empresa'),
 ('U',N'extra'),
 ('U',N'producto_extra'),
 ('U',N'cuenta_personal'),
 ('U',N'contador_turno'),
 ('U',N'kiosco'),
 ('U',N'sesion_personal'),
 ('U',N'contador_factura'),
 ('U',N'receptor_pedido'),
 ('U',N'acceso_pedido'),
 ('V',N'v_linea'),
 ('V',N'v_total'),
 ('V',N'v_menu'),
 ('V',N'v_ventas_admin'),
 ('V',N'v_detalle_factura'),
 ('V',N'v_voucher'),
 ('P',N'registrar_puntos'),
 ('P',N'identificar_socio'),
 ('P',N'abrir_pedido'),
 ('P',N'emitir_ticket'),
 ('P',N'puntos_simulacion'),
 ('P',N'cambiar_estado'),
 ('P',N'cancelar_kiosco'),
 ('P',N'agregar_linea'),
 ('P',N'fijar_descuento'),
 ('P',N'editar_cantidad'),
 ('P',N'registrar_pago'),
 ('P',N'preparar_cobro'),
 ('P',N'guardar_carrito'),
 ('P',N'emitir_factura'),
 ('P',N'consultar_pedido'),
 ('P',N'pagar_simulacion'),
 ('P',N'confirmar_facturacion')) e(tipo,nombre)
WHERE OBJECT_ID(N'kfc.'+e.nombre,e.tipo) IS NULL;
SELECT s.codigo,s.nodo,s.nombre,s.direccion,k.codigo AS kiosco,k.activo
FROM kfc.sucursal s LEFT JOIN kfc.kiosco k ON k.sucursal=s.codigo;
SELECT 'categorias' AS concepto,COUNT(*) AS cantidad FROM kfc.categoria
UNION ALL SELECT 'productos',COUNT(*) FROM kfc.producto
UNION ALL SELECT 'ofertas_072',COUNT(*) FROM kfc.oferta WHERE sucursal='072'
UNION ALL SELECT 'categoria_producto',COUNT(*) FROM kfc.categoria_producto
UNION ALL SELECT 'extras',COUNT(*) FROM kfc.extra
UNION ALL SELECT 'producto_extra',COUNT(*) FROM kfc.producto_extra
UNION ALL SELECT 'metodos_pago',COUNT(*) FROM kfc.metodo_pago
UNION ALL SELECT 'filas_menu_072',COUNT(*) FROM kfc.v_menu WHERE sucursal='072';
-- Todas estas cantidades deben ser cero en la instalacion inicial.
SELECT 'clientes' AS concepto,COUNT(*) AS cantidad FROM kfc.cliente
UNION ALL SELECT 'pedidos',COUNT(*) FROM kfc.pedido
UNION ALL SELECT 'pagos',COUNT(*) FROM kfc.pago
UNION ALL SELECT 'facturas',COUNT(*) FROM kfc.factura
UNION ALL SELECT 'sesiones_personal',COUNT(*) FROM kfc.sesion_personal
UNION ALL SELECT 'cuentas_personal',COUNT(*) FROM kfc.cuenta_personal
UNION ALL SELECT 'accesos_pedido',COUNT(*) FROM kfc.acceso_pedido;
-- Detecta productos ofrecidos que no aparecen en ninguna categoria activa.
SELECT o.sku FROM kfc.oferta o
WHERE o.sucursal='072' AND o.disponible=1 AND NOT EXISTS
 (SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.categoria c ON c.codigo=cp.categoria
  WHERE cp.sku=o.sku AND c.activa=1);
GO
