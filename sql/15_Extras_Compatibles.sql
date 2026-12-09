USE [KFC_Local];
GO
-- Amplía compatibilidades usando los extras y precios ya existentes.
-- No cambia precios ni detalles históricos. Se puede ejecutar más de una vez.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @opciones TABLE(sku varchar(64) NOT NULL, extra varchar(64) NOT NULL, PRIMARY KEY(sku,extra));
INSERT @opciones(sku,extra) VALUES
 ('CORONEL','TOMATE'),('NUEVO-BURGER','TOMATE'),
 ('TWISTER','TOMATE'),('NUEVO-WRAP','TOMATE'),
 ('AROS','TOMATE'),('NUEVO-AROS','TOMATE'),('PAPA-CHED','TOMATE'),
 ('POPCORN','TOMATE'),('NUEVO-TIRAS','TOMATE');
INSERT kfc.producto_extra(sku,extra)
SELECT o.sku,o.extra FROM @opciones o
JOIN kfc.producto p ON p.sku=o.sku
JOIN kfc.extra e ON e.codigo=o.extra
WHERE NOT EXISTS (SELECT 1 FROM kfc.producto_extra pe WHERE pe.sku=o.sku AND pe.extra=o.extra);
COMMIT;
GO
