-- Sucursal y catalogo de EJEMPLO. Todos los precios e IVA son valores de prueba.
-- Ejecutar completo una sola vez despues del esquema, en una ventana conectada a KFC_AWS.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() <> N'KFC_AWS' OR (CONVERT(int, SERVERPROPERTY('EngineEdition')) <> 4 OR CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) <> 16)
    THROW 51010, 'Seleccione KFC_AWS en SQL Server 2022 Express.', 1;
IF SCHEMA_ID(N'kfc') IS NULL OR OBJECT_ID(N'kfc.producto_extra',N'U') IS NULL
    THROW 51011, 'Falta el esquema inicial completo.', 1;
IF EXISTS (SELECT 1 FROM kfc.empresa) OR EXISTS (SELECT 1 FROM kfc.sucursal)
 OR EXISTS (SELECT 1 FROM kfc.kiosco) OR EXISTS (SELECT 1 FROM kfc.producto)
 OR EXISTS (SELECT 1 FROM kfc.categoria) OR EXISTS (SELECT 1 FROM kfc.extra)
 OR EXISTS (SELECT 1 FROM kfc.metodo_pago) OR EXISTS (SELECT 1 FROM kfc.grupo_extra)
    THROW 51012, 'El catalogo no esta vacio; no se aplicara la carga inicial.', 1;
BEGIN TRY
 BEGIN TRANSACTION;
INSERT kfc.empresa(ruc,razon_social,direccion_matriz,obligado_contabilidad) VALUES('0000000000000',N'EMISOR DE PRUEBA',N'DIRECCION DE PRUEBA',0);
INSERT kfc.sucursal(codigo,nodo,unica,ruc,nombre,provincia,ciudad,direccion,establecimiento,moneda) VALUES('073','AWS',1,'0000000000000',N'Sucursal 073 - EJEMPLO',N'Provincia de ejemplo',N'Ciudad de ejemplo',N'Direccion de ejemplo','073','USD');
INSERT kfc.kiosco(codigo,sucursal,punto_emision,version_app,activo) VALUES('K073KIOSK01','073','001',N'EJEMPLO',1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'TEMATICO',N'Menú temático',N'menu/cat_tematico.jpg',1,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'MAS',N'Los más vendidos',N'menu/cat_mas.jpg',2,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'BOXES',N'Boxes',N'menu/cat_boxes.jpg',3,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'COMBOS',N'Combos',N'menu/cat_combos.jpg',4,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'FESTINES',N'Festines',N'menu/cat_festines.jpg',5,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'COMPARTIR',N'Para compartir',N'menu/cat_compartir.jpg',6,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'SNACKS',N'Alitas, popcorn y strips',N'menu/cat_snacks.jpg',7,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'BURGERS',N'Hamburguesas y twisters',N'menu/cat_burgers.jpg',8,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'WOW',N'Wow Boxes',N'menu/cat_wow.jpg',9,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'HELADERIA',N'Heladería',N'menu/cat_heladeria.jpg',10,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'POSTRES',N'Postres y helados',N'menu/cat_postres.jpg',11,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'COMPLEMENTOS',N'Complementos',N'menu/cat_complementos.jpg',12,1);
INSERT kfc.[categoria] ([codigo],[nombre],[imagen],[orden],[activa]) VALUES (N'CHICKY',N'Chicky Combo',N'menu/cat_chicky.jpg',13,1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'AROS',N'Aros de cebolla',N'Una porción de aros.',N'menu/aros.jpg',N'Aros de cebolla',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'BOX',N'Box de pollo',N'Caja individual con pollo y acompañante.',N'menu/box.png',N'Box de pollo',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'CHICKY',N'Chicky Combo',N'Menú infantil con acompañante.',N'menu/chicky.png',N'Chicky Combo',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'COMBO',N'Combo de pollo',N'Pollo, papas y bebida.',N'menu/combo.png',N'Combo de pollo',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'CONO',N'Cono de vainilla',N'Una porción de helado de vainilla.',N'menu/cono.png',N'Cono de vainilla',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'CORONEL',N'Coronel Burger',N'Hamburguesa de pollo con vegetales.',N'menu/coronel.png',N'Coronel Burger',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'FESTIN',N'Festín XL',N'Pollo y acompañantes para compartir.',N'menu/festin.png',N'Festín XL',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-AROS',N'Aros crujientes',N'Porción de aros de cebolla crujientes.',N'menu/nuevo-05.png',N'Aros crujientes',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-BOX',N'Box crujiente',N'Pollo crujiente con papas y bebida.',N'menu/nuevo-00.png',N'Box crujiente',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-BURGER',N'Hamburguesa crujiente',N'Hamburguesa de pollo crujiente.',N'menu/nuevo-01.png',N'Hamburguesa crujiente',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-CHICKY',N'Chicky crujiente',N'Combo infantil de pollo con papas.',N'menu/nuevo-02.png',N'Chicky crujiente',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-COMBO',N'Combo crujiente',N'Pollo crujiente acompañado de papas.',N'menu/nuevo-03.png',N'Combo crujiente',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-COMPARTIR',N'Pollo para compartir',N'Cubeta de pollo crujiente para compartir.',N'menu/nuevo-04.png',N'Pollo para compartir',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-FESTIN',N'Festín familiar',N'Pollo crujiente con acompañamientos para compartir.',N'menu/nuevo-06.png',N'Festín familiar',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-HELADO',N'Helado de chocolate',N'Helado de vainilla con chocolate.',N'menu/nuevo-07.png',N'Helado de chocolate',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-POSTRE',N'Postre de galletas',N'Postre helado con galletas.',N'menu/nuevo-08.png',N'Postre de galletas',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-TEMATICO',N'Combo especial crujiente',N'Combo de pollo crujiente.',N'menu/nuevo-10.png',N'Combo especial crujiente',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-TIRAS',N'Tiras de pollo',N'Tiras de pollo crujiente.',N'menu/nuevo-09.png',N'Tiras de pollo',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-WOW',N'Box de hamburguesa y pollo',N'Hamburguesa y pollo crujiente en caja.',N'menu/nuevo-11.png',N'Box de hamburguesa y pollo',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'NUEVO-WRAP',N'Wrap crujiente',N'Wrap de pollo crujiente.',N'menu/nuevo-12.png',N'Wrap crujiente',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'PAPA-CHED',N'Papas queso cheddar',N'Papas con salsa de queso.',N'menu/papa_ched.jpg',N'Papas queso cheddar',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'PAPA-G',N'Papa frita grande',N'Porción grande de papas fritas.',N'menu/papa_g.jpg',N'Papa frita grande',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'PAPA-M',N'Papa frita mediana',N'Porción mediana de papas fritas.',N'menu/papa_m.jpg',N'Papa frita mediana',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'POPCORN',N'Popcorn de pollo',N'Bocados de pollo.',N'menu/popcorn.png',N'Popcorn de pollo',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'PRESAS',N'Dúo de presas',N'Dos presas de pollo para compartir.',N'menu/presas.png',N'Dúo de presas',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'SALSA',N'Salsa individual',N'Una porción de salsa.',N'menu/salsa.jpg',N'Salsa individual',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'SUNDAE',N'Sundae de fresa',N'Helado con salsa de fresa.',N'menu/sundae.png',N'Sundae de fresa',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'TEMP',N'Combo de temporada',N'Combo de muestra de la categoría temática.',N'menu/temp.png',N'Combo de temporada',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'TWISTER',N'Twister tradicional',N'Tortilla rellena de pollo.',N'menu/twister.png',N'Twister tradicional',1);
INSERT kfc.[producto] ([sku],[nombre],[descripcion],[imagen],[alt_imagen],[activo]) VALUES (N'WOW',N'Wow Box de pollo',N'Caja individual con hamburguesa de pollo.',N'menu/wow.png',N'Wow Box de pollo',1);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'BOXES',N'BOX',13);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'BOXES',N'NUEVO-BOX',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'BURGERS',N'TWISTER',6);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'BURGERS',N'CORONEL',7);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'BURGERS',N'NUEVO-BURGER',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'CHICKY',N'CHICKY',15);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'CHICKY',N'NUEVO-CHICKY',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMBOS',N'COMBO',12);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMBOS',N'NUEVO-COMBO',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPARTIR',N'PRESAS',9);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPARTIR',N'NUEVO-COMPARTIR',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPLEMENTOS',N'PAPA-G',1);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPLEMENTOS',N'PAPA-M',2);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPLEMENTOS',N'PAPA-CHED',3);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPLEMENTOS',N'SALSA',4);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPLEMENTOS',N'AROS',5);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'COMPLEMENTOS',N'NUEVO-AROS',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'FESTINES',N'FESTIN',8);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'FESTINES',N'NUEVO-FESTIN',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'HELADERIA',N'CONO',11);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'HELADERIA',N'NUEVO-HELADO',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'MAS',N'PAPA-G',1);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'MAS',N'CORONEL',2);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'MAS',N'COMBO',3);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'MAS',N'NUEVO-WRAP',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'POSTRES',N'SUNDAE',10);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'POSTRES',N'NUEVO-POSTRE',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'SNACKS',N'POPCORN',16);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'SNACKS',N'NUEVO-TIRAS',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'TEMATICO',N'TEMP',17);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'TEMATICO',N'NUEVO-TEMATICO',100);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'WOW',N'WOW',14);
INSERT kfc.[categoria_producto] ([categoria],[sku],[posicion]) VALUES (N'WOW',N'NUEVO-WOW',100);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'AROS',1.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'BOX',5.49,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'CHICKY',4.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'COMBO',5.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'CONO',0.9,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'CORONEL',5.5,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'FESTIN',20.86,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-AROS',1.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-BOX',5.49,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-BURGER',5.5,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-CHICKY',4.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-COMBO',5.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-COMPARTIR',4.5,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-FESTIN',20.86,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-HELADO',0.9,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-POSTRE',1.5,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-TEMATICO',6.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-TIRAS',3.75,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-WOW',4.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'NUEVO-WRAP',4.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'PAPA-CHED',3.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'PAPA-G',2.99,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'PAPA-M',2.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'POPCORN',3.75,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'PRESAS',4.5,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'SALSA',1.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'SUNDAE',1.5,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'TEMP',6.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'TWISTER',4.25,15,1);
INSERT kfc.[oferta] ([sucursal],[sku],[pvp],[iva_pct],[disponible]) VALUES (N'073',N'WOW',4.99,15,1);
INSERT kfc.[grupo_extra] ([codigo],[nombre]) VALUES (N'ADICIONAL',N'Adicionales');
INSERT kfc.[grupo_extra] ([codigo],[nombre]) VALUES (N'SALSA',N'Salsas');
INSERT kfc.[extra] ([codigo],[grupo],[nombre],[pvp_adicional],[activo]) VALUES (N'QUESO',N'ADICIONAL',N'Porción de queso',0.5,1);
INSERT kfc.[extra] ([codigo],[grupo],[nombre],[pvp_adicional],[activo]) VALUES (N'TOMATE',N'SALSA',N'Salsa de tomate extra',0.25,1);
INSERT kfc.[producto_extra] ([sku],[extra]) VALUES (N'CORONEL',N'QUESO');
INSERT kfc.[producto_extra] ([sku],[extra]) VALUES (N'NUEVO-BURGER',N'QUESO');
INSERT kfc.[producto_extra] ([sku],[extra]) VALUES (N'NUEVO-WRAP',N'QUESO');
INSERT kfc.[producto_extra] ([sku],[extra]) VALUES (N'PAPA-G',N'TOMATE');
INSERT kfc.[producto_extra] ([sku],[extra]) VALUES (N'PAPA-M',N'TOMATE');
INSERT kfc.[producto_extra] ([sku],[extra]) VALUES (N'TWISTER',N'QUESO');
INSERT kfc.[metodo_pago] ([codigo],[nombre],[activo]) VALUES (N'DEUNA',N'Deuna',1);
INSERT kfc.[metodo_pago] ([codigo],[nombre],[activo]) VALUES (N'EFECTIVO',N'Efectivo en caja',1);
INSERT kfc.[metodo_pago] ([codigo],[nombre],[activo]) VALUES (N'TARJETA',N'Tarjeta (Medianet)',1);

-- Compatibilidades adicionales del script local 15.
-- Igualar la intercalacion de las columnas del catalogo aunque la base use otra.
DECLARE @opciones TABLE(
 sku varchar(64) COLLATE Modern_Spanish_CI_AS NOT NULL,
 extra varchar(64) COLLATE Modern_Spanish_CI_AS NOT NULL,
 PRIMARY KEY(sku,extra)
);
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

 COMMIT TRANSACTION;
 PRINT 'Catalogo de ejemplo 073 cargado.';
END TRY
BEGIN CATCH
 IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
GO
