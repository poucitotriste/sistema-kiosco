USE [KFC_Local];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;
UPDATE kfc.producto SET descripcion=N'Pollo crujiente acompañado de papas.'
 WHERE sku='NUEVO-COMBO' AND descripcion=N'Pollo crujiente acompa?ado de papas.';
UPDATE kfc.producto SET descripcion=N'Porción de aros de cebolla crujientes.'
 WHERE sku='NUEVO-AROS' AND descripcion=N'Porci?n de aros de cebolla crujientes.';
UPDATE kfc.producto SET nombre=N'Festín familiar'
 WHERE sku='NUEVO-FESTIN' AND nombre=N'Fest?n familiar';
UPDATE kfc.producto SET alt_imagen=N'Festín familiar'
 WHERE sku='NUEVO-FESTIN' AND alt_imagen=N'Fest?n familiar';
UPDATE kfc.producto SET descripcion=N'Pollo crujiente con acompañamientos para compartir.'
 WHERE sku='NUEVO-FESTIN' AND descripcion=N'Pollo crujiente con acompa?amientos para compartir.';
COMMIT;
GO
