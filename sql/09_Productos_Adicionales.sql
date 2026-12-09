-- Productos de ejemplo. El precio, IVA, disponibilidad y extras iniciales se copian del producto de referencia.
USE [KFC_Local];
GO
SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRANSACTION;
 DECLARE @nuevos TABLE(categoria varchar(64),sku varchar(64),referencia varchar(64),nombre nvarchar(255),descripcion nvarchar(255),imagen varchar(255));
 INSERT @nuevos VALUES
(N'BOXES',N'NUEVO-BOX',N'BOX',N'Box crujiente',N'Pollo crujiente con papas y bebida.',N'menu/nuevo-00.png'),
(N'BURGERS',N'NUEVO-BURGER',N'CORONEL',N'Hamburguesa crujiente',N'Hamburguesa de pollo crujiente.',N'menu/nuevo-01.png'),
(N'CHICKY',N'NUEVO-CHICKY',N'CHICKY',N'Chicky crujiente',N'Combo infantil de pollo con papas.',N'menu/nuevo-02.png'),
(N'COMBOS',N'NUEVO-COMBO',N'COMBO',N'Combo crujiente',N'Pollo crujiente acompañado de papas.',N'menu/nuevo-03.png'),
(N'COMPARTIR',N'NUEVO-COMPARTIR',N'PRESAS',N'Pollo para compartir',N'Cubeta de pollo crujiente para compartir.',N'menu/nuevo-04.png'),
(N'COMPLEMENTOS',N'NUEVO-AROS',N'AROS',N'Aros crujientes',N'Porción de aros de cebolla crujientes.',N'menu/nuevo-05.png'),
(N'FESTINES',N'NUEVO-FESTIN',N'FESTIN',N'Festín familiar',N'Pollo crujiente con acompañamientos para compartir.',N'menu/nuevo-06.png'),
(N'HELADERIA',N'NUEVO-HELADO',N'CONO',N'Helado de chocolate',N'Helado de vainilla con chocolate.',N'menu/nuevo-07.png'),
(N'POSTRES',N'NUEVO-POSTRE',N'SUNDAE',N'Postre de galletas',N'Postre helado con galletas.',N'menu/nuevo-08.png'),
(N'SNACKS',N'NUEVO-TIRAS',N'POPCORN',N'Tiras de pollo',N'Tiras de pollo crujiente.',N'menu/nuevo-09.png'),
(N'TEMATICO',N'NUEVO-TEMATICO',N'TEMP',N'Combo especial crujiente',N'Combo de pollo crujiente.',N'menu/nuevo-10.png'),
(N'WOW',N'NUEVO-WOW',N'WOW',N'Box de hamburguesa y pollo',N'Hamburguesa y pollo crujiente en caja.',N'menu/nuevo-11.png'),
(N'MAS',N'NUEVO-WRAP',N'TWISTER',N'Wrap crujiente',N'Wrap de pollo crujiente.',N'menu/nuevo-12.png');
 IF EXISTS(SELECT 1 FROM @nuevos n WHERE NOT EXISTS(SELECT 1 FROM kfc.producto p WHERE p.sku=n.referencia)
   OR NOT EXISTS(SELECT 1 FROM kfc.categoria c WHERE c.codigo=n.categoria))
  THROW 51601,N'Falta una categoría o producto de referencia.',1;
 INSERT kfc.producto(sku,nombre,descripcion,imagen,alt_imagen,activo)
 SELECT n.sku,n.nombre,n.descripcion,n.imagen,n.nombre,1 FROM @nuevos n
 WHERE NOT EXISTS(SELECT 1 FROM kfc.producto p WHERE p.sku=n.sku);
 INSERT kfc.categoria_producto(categoria,sku,posicion)
 SELECT n.categoria,n.sku,
  COALESCE((SELECT MAX(cp.posicion) FROM kfc.categoria_producto cp WITH(UPDLOCK,HOLDLOCK) WHERE cp.categoria=n.categoria),0)
  + ROW_NUMBER() OVER(PARTITION BY n.categoria ORDER BY n.sku)
 FROM @nuevos n
 WHERE NOT EXISTS(SELECT 1 FROM kfc.categoria_producto cp WHERE cp.categoria=n.categoria AND cp.sku=n.sku);
 INSERT kfc.oferta(sucursal,sku,pvp,iva_pct,disponible)
 SELECT o.sucursal,n.sku,o.pvp,o.iva_pct,o.disponible FROM @nuevos n JOIN kfc.oferta o ON o.sku=n.referencia
 WHERE NOT EXISTS(SELECT 1 FROM kfc.oferta existente WHERE existente.sucursal=o.sucursal AND existente.sku=n.sku);
 INSERT kfc.producto_extra(sku,extra)
 SELECT n.sku,e.extra FROM @nuevos n JOIN kfc.producto_extra e ON e.sku=n.referencia
 WHERE NOT EXISTS(SELECT 1 FROM kfc.producto_extra x WHERE x.sku=n.sku AND x.extra=e.extra);
 COMMIT;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 THROW;
END CATCH;
GO
