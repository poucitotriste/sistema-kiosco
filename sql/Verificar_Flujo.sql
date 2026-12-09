USE [KFC_Local];
GO
SELECT TOP (50) pedido,creado,kiosco,modalidad,estado,codigo_retiro,factura,
 subtotal,iva,donacion,total_cobrado
FROM kfc.v_ventas_admin ORDER BY creado DESC;
GO
-- Todos los intentos, incluidos los rechazados.
SELECT TOP (50) pedido,metodo,estado,monto,fecha,referencia,proveedor
FROM kfc.pago ORDER BY fecha DESC;
GO
SELECT TOP (50) pedido,codigo_retiro,emitido,token_qr
FROM kfc.ticket ORDER BY emitido DESC;
GO
SELECT TOP (50) pedido,numero,ambiente,tipo_cliente,subtotal,iva,donacion,total_cobrado
FROM kfc.factura ORDER BY fecha DESC;
GO
-- Para revisar un pedido concreto, sustituye este identificador.
DECLARE @pedido uniqueidentifier='00000071-0000-4000-8000-000000000034';
SELECT * FROM kfc.v_linea WHERE pedido=@pedido;
GO
