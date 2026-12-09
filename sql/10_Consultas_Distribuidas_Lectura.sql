-- DIEZ CONSULTAS DISTRIBUIDAS DE LECTURA: KFC_Local, KFC_AZURE y KFC_AWS.
-- Ejecutar desde el SQL Server local, conectado a KFC_Local, en SSMS.
-- No cambia datos ni configuracion. Cada bloque termina con GO.
-- Cada OPENQUERY usa el catalogo predeterminado de su vinculo ya configurado.
-- Antes de usarlo, confirme que KFC_AZURE y KFC_AWS apuntan a sus bases homonimas.
-- Las tres bases deben estar disponibles: una desconexion puede hacer fallar el bloque.
-- Comparaciones de texto normalizadas con Modern_Spanish_CI_AS.
-- Ventas simuladas: solo estados PAGADO o ENTREGADO; fecha de creacion en UTC-05:00.
-- Resultados agregados sin clientes, claves, numeros de pedido, referencias ni tarjetas.

-- 01. Productos registrados y activos por sucursal.
-- Una fila por base; 0 significa que no hay productos que cumplan la condicion.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.productos AS productos, x.activos AS activos
    FROM (SELECT COUNT_BIG(*) AS productos, COALESCE(SUM(CONVERT(bigint, CASE WHEN activo=1 THEN 1 ELSE 0 END)),0) AS activos FROM [KFC_Local].[kfc].producto) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.productos AS productos, x.activos AS activos
    FROM OPENQUERY([KFC_AZURE], 'SELECT COUNT_BIG(*) AS productos, COALESCE(SUM(CONVERT(bigint, CASE WHEN activo=1 THEN 1 ELSE 0 END)),0) AS activos FROM kfc.producto') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.productos AS productos, x.activos AS activos
    FROM OPENQUERY([KFC_AWS], 'SELECT COUNT_BIG(*) AS productos, COALESCE(SUM(CONVERT(bigint, CASE WHEN activo=1 THEN 1 ELSE 0 END)),0) AS activos FROM kfc.producto') AS x
)
SELECT sucursal, productos, activos FROM fuentes ORDER BY sucursal;
GO

-- 02. Presencia de SKU en las tres bases.
-- 1 indica que existe el producto; 0 indica que no existe en esa base.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku
    FROM (SELECT sku FROM [KFC_Local].[kfc].producto) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku
    FROM OPENQUERY([KFC_AZURE], 'SELECT sku FROM kfc.producto') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku
    FROM OPENQUERY([KFC_AWS], 'SELECT sku FROM kfc.producto') AS x
)
SELECT sku,
 MAX(CASE WHEN sucursal='071' THEN 1 ELSE 0 END) AS existe_071,
 MAX(CASE WHEN sucursal='072' THEN 1 ELSE 0 END) AS existe_072,
 MAX(CASE WHEN sucursal='073' THEN 1 ELSE 0 END) AS existe_073
FROM fuentes GROUP BY sku ORDER BY sku;
GO

-- 03. Comparar precio, IVA y disponibilidad por SKU.
-- NULL indica que no existe una oferta para el SKU en esa sucursal; 0 en disponible indica inactiva.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.pvp AS pvp, x.iva_pct AS iva_pct, x.disponible AS disponible
    FROM (SELECT sku,pvp,iva_pct,CONVERT(int,disponible) AS disponible FROM [KFC_Local].[kfc].oferta WHERE sucursal='071') AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.pvp AS pvp, x.iva_pct AS iva_pct, x.disponible AS disponible
    FROM OPENQUERY([KFC_AZURE], 'SELECT sku,pvp,iva_pct,CONVERT(int,disponible) AS disponible FROM kfc.oferta WHERE sucursal=''072''') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.pvp AS pvp, x.iva_pct AS iva_pct, x.disponible AS disponible
    FROM OPENQUERY([KFC_AWS], 'SELECT sku,pvp,iva_pct,CONVERT(int,disponible) AS disponible FROM kfc.oferta WHERE sucursal=''073''') AS x
)
SELECT sku,
 MAX(CASE WHEN sucursal='071' THEN pvp END) AS pvp_071,
 MAX(CASE WHEN sucursal='072' THEN pvp END) AS pvp_072,
 MAX(CASE WHEN sucursal='073' THEN pvp END) AS pvp_073,
 MAX(CASE WHEN sucursal='071' THEN iva_pct END) AS iva_071,
 MAX(CASE WHEN sucursal='072' THEN iva_pct END) AS iva_072,
 MAX(CASE WHEN sucursal='073' THEN iva_pct END) AS iva_073,
 MAX(CASE WHEN sucursal='071' THEN disponible END) AS disponible_071,
 MAX(CASE WHEN sucursal='072' THEN disponible END) AS disponible_072,
 MAX(CASE WHEN sucursal='073' THEN disponible END) AS disponible_073
FROM fuentes GROUP BY sku ORDER BY sku;
GO

-- 04. Productos ofertados en cada categoria.
-- 0 significa que la categoria no tiene productos ofertados en esa sucursal; NULL que no se encontro la categoria.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.codigo COLLATE Modern_Spanish_CI_AS AS codigo, x.productos AS productos
    FROM (SELECT c.codigo,COUNT_BIG(DISTINCT o.sku) AS productos FROM [KFC_Local].[kfc].categoria c LEFT JOIN [KFC_Local].[kfc].categoria_producto cp ON cp.categoria=c.codigo LEFT JOIN [KFC_Local].[kfc].oferta o ON o.sku=cp.sku AND o.sucursal='071' GROUP BY c.codigo) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.codigo COLLATE Modern_Spanish_CI_AS AS codigo, x.productos AS productos
    FROM OPENQUERY([KFC_AZURE], 'SELECT c.codigo,COUNT_BIG(DISTINCT o.sku) AS productos FROM kfc.categoria c LEFT JOIN kfc.categoria_producto cp ON cp.categoria=c.codigo LEFT JOIN kfc.oferta o ON o.sku=cp.sku AND o.sucursal=''072'' GROUP BY c.codigo') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.codigo COLLATE Modern_Spanish_CI_AS AS codigo, x.productos AS productos
    FROM OPENQUERY([KFC_AWS], 'SELECT c.codigo,COUNT_BIG(DISTINCT o.sku) AS productos FROM kfc.categoria c LEFT JOIN kfc.categoria_producto cp ON cp.categoria=c.codigo LEFT JOIN kfc.oferta o ON o.sku=cp.sku AND o.sucursal=''073'' GROUP BY c.codigo') AS x
)
SELECT codigo AS categoria,
 MAX(CASE WHEN sucursal='071' THEN productos END) AS productos_071,
 MAX(CASE WHEN sucursal='072' THEN productos END) AS productos_072,
 MAX(CASE WHEN sucursal='073' THEN productos END) AS productos_073
FROM fuentes GROUP BY codigo ORDER BY codigo;
GO

-- 05. Diferencias en relaciones categoria-producto ofertado.
-- Cada fila indica una relacion que falta en al menos una base; cero filas indica que coinciden.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.categoria COLLATE Modern_Spanish_CI_AS AS categoria, x.sku COLLATE Modern_Spanish_CI_AS AS sku
    FROM (SELECT cp.categoria,cp.sku FROM [KFC_Local].[kfc].categoria_producto cp JOIN [KFC_Local].[kfc].oferta o ON o.sku=cp.sku WHERE o.sucursal='071') AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.categoria COLLATE Modern_Spanish_CI_AS AS categoria, x.sku COLLATE Modern_Spanish_CI_AS AS sku
    FROM OPENQUERY([KFC_AZURE], 'SELECT cp.categoria,cp.sku FROM kfc.categoria_producto cp JOIN kfc.oferta o ON o.sku=cp.sku WHERE o.sucursal=''072''') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.categoria COLLATE Modern_Spanish_CI_AS AS categoria, x.sku COLLATE Modern_Spanish_CI_AS AS sku
    FROM OPENQUERY([KFC_AWS], 'SELECT cp.categoria,cp.sku FROM kfc.categoria_producto cp JOIN kfc.oferta o ON o.sku=cp.sku WHERE o.sucursal=''073''') AS x
)
SELECT categoria,sku,
 MAX(CASE WHEN sucursal='071' THEN 1 ELSE 0 END) AS existe_071,
 MAX(CASE WHEN sucursal='072' THEN 1 ELSE 0 END) AS existe_072,
 MAX(CASE WHEN sucursal='073' THEN 1 ELSE 0 END) AS existe_073
FROM fuentes GROUP BY categoria,sku HAVING COUNT(DISTINCT sucursal)<3 ORDER BY categoria,sku;
GO

-- 06. Diferencias de extras compatibles y precio adicional.
-- Muestra relaciones ausentes o precios distintos; cero filas indica que coinciden.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.extra COLLATE Modern_Spanish_CI_AS AS extra, x.pvp_adicional AS pvp_adicional
    FROM (SELECT pe.sku,pe.extra,e.pvp_adicional FROM [KFC_Local].[kfc].producto_extra pe JOIN [KFC_Local].[kfc].extra e ON e.codigo=pe.extra) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.extra COLLATE Modern_Spanish_CI_AS AS extra, x.pvp_adicional AS pvp_adicional
    FROM OPENQUERY([KFC_AZURE], 'SELECT pe.sku,pe.extra,e.pvp_adicional FROM kfc.producto_extra pe JOIN kfc.extra e ON e.codigo=pe.extra') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.extra COLLATE Modern_Spanish_CI_AS AS extra, x.pvp_adicional AS pvp_adicional
    FROM OPENQUERY([KFC_AWS], 'SELECT pe.sku,pe.extra,e.pvp_adicional FROM kfc.producto_extra pe JOIN kfc.extra e ON e.codigo=pe.extra') AS x
)
SELECT sku,extra,
 MAX(CASE WHEN sucursal='071' THEN pvp_adicional END) AS precio_071,
 MAX(CASE WHEN sucursal='072' THEN pvp_adicional END) AS precio_072,
 MAX(CASE WHEN sucursal='073' THEN pvp_adicional END) AS precio_073
FROM fuentes GROUP BY sku,extra
HAVING COUNT(DISTINCT sucursal)<3 OR MIN(pvp_adicional)<>MAX(pvp_adicional)
ORDER BY sku,extra;
GO

-- 07. Resumen del menu visible por sucursal.
-- Filas de menu cuenta relaciones categoria-producto; SKU y categorias son cantidades distintas.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.filas_menu AS filas_menu, x.sku_visibles AS sku_visibles, x.categorias_visibles AS categorias_visibles
    FROM (SELECT COUNT_BIG(*) AS filas_menu,COUNT_BIG(DISTINCT sku) AS sku_visibles,COUNT_BIG(DISTINCT categoria) AS categorias_visibles FROM [KFC_Local].[kfc].v_menu WHERE sucursal='071') AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.filas_menu AS filas_menu, x.sku_visibles AS sku_visibles, x.categorias_visibles AS categorias_visibles
    FROM OPENQUERY([KFC_AZURE], 'SELECT COUNT_BIG(*) AS filas_menu,COUNT_BIG(DISTINCT sku) AS sku_visibles,COUNT_BIG(DISTINCT categoria) AS categorias_visibles FROM kfc.v_menu WHERE sucursal=''072''') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.filas_menu AS filas_menu, x.sku_visibles AS sku_visibles, x.categorias_visibles AS categorias_visibles
    FROM OPENQUERY([KFC_AWS], 'SELECT COUNT_BIG(*) AS filas_menu,COUNT_BIG(DISTINCT sku) AS sku_visibles,COUNT_BIG(DISTINCT categoria) AS categorias_visibles FROM kfc.v_menu WHERE sucursal=''073''') AS x
)
SELECT sucursal,filas_menu,sku_visibles,categorias_visibles FROM fuentes ORDER BY sucursal;
GO

-- 08. Pedidos por estado y sucursal.
-- 0 significa que no hay pedidos de ese estado en esa sucursal; cero filas indica que no hay pedidos.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.estado COLLATE Modern_Spanish_CI_AS AS estado, x.cantidad AS cantidad
    FROM (SELECT estado,COUNT_BIG(*) AS cantidad FROM [KFC_Local].[kfc].pedido WHERE sucursal='071' GROUP BY estado) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.estado COLLATE Modern_Spanish_CI_AS AS estado, x.cantidad AS cantidad
    FROM OPENQUERY([KFC_AZURE], 'SELECT estado,COUNT_BIG(*) AS cantidad FROM kfc.pedido WHERE sucursal=''072'' GROUP BY estado') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.estado COLLATE Modern_Spanish_CI_AS AS estado, x.cantidad AS cantidad
    FROM OPENQUERY([KFC_AWS], 'SELECT estado,COUNT_BIG(*) AS cantidad FROM kfc.pedido WHERE sucursal=''073'' GROUP BY estado') AS x
)
SELECT estado,
 SUM(CASE WHEN sucursal='071' THEN cantidad ELSE 0 END) AS pedidos_071,
 SUM(CASE WHEN sucursal='072' THEN cantidad ELSE 0 END) AS pedidos_072,
 SUM(CASE WHEN sucursal='073' THEN cantidad ELSE 0 END) AS pedidos_073
FROM fuentes GROUP BY estado ORDER BY estado;
GO

-- 09. Ventas simuladas por dia y sucursal.
-- Se agrupan por fecha de creacion en UTC-05:00; 0 indica que no hubo ventas en esa sucursal ese dia.
-- Quito, Guayaquil y Morona Santiago usan provisionalmente America/Guayaquil.
-- Esta consulta no filtra un rango; para agregar filtros por dia, usar limites
-- locales convertidos a instantes [inicio, inicio del dia siguiente), no CAST(creado AS date).
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.dia AS dia, x.pedidos AS pedidos, x.venta AS venta
    FROM (SELECT CONVERT(date,SWITCHOFFSET(creado,'-05:00')) AS dia,COUNT_BIG(*) AS pedidos,SUM(CONVERT(decimal(19,2),total_cobrado)) AS venta FROM [KFC_Local].[kfc].v_ventas_admin WHERE sucursal='071' AND estado IN ('PAGADO','ENTREGADO') GROUP BY CONVERT(date,SWITCHOFFSET(creado,'-05:00'))) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.dia AS dia, x.pedidos AS pedidos, x.venta AS venta
    FROM OPENQUERY([KFC_AZURE], 'SELECT CONVERT(date,SWITCHOFFSET(creado,''-05:00'')) AS dia,COUNT_BIG(*) AS pedidos,SUM(CONVERT(decimal(19,2),total_cobrado)) AS venta FROM kfc.v_ventas_admin WHERE sucursal=''072'' AND estado IN (''PAGADO'',''ENTREGADO'') GROUP BY CONVERT(date,SWITCHOFFSET(creado,''-05:00''))') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.dia AS dia, x.pedidos AS pedidos, x.venta AS venta
    FROM OPENQUERY([KFC_AWS], 'SELECT CONVERT(date,SWITCHOFFSET(creado,''-05:00'')) AS dia,COUNT_BIG(*) AS pedidos,SUM(CONVERT(decimal(19,2),total_cobrado)) AS venta FROM kfc.v_ventas_admin WHERE sucursal=''073'' AND estado IN (''PAGADO'',''ENTREGADO'') GROUP BY CONVERT(date,SWITCHOFFSET(creado,''-05:00''))') AS x
)
SELECT dia,
 SUM(CASE WHEN sucursal='071' THEN pedidos ELSE 0 END) AS pedidos_071,
 SUM(CASE WHEN sucursal='071' THEN venta ELSE 0 END) AS venta_071,
 SUM(CASE WHEN sucursal='072' THEN pedidos ELSE 0 END) AS pedidos_072,
 SUM(CASE WHEN sucursal='072' THEN venta ELSE 0 END) AS venta_072,
 SUM(CASE WHEN sucursal='073' THEN pedidos ELSE 0 END) AS pedidos_073,
 SUM(CASE WHEN sucursal='073' THEN venta ELSE 0 END) AS venta_073
FROM fuentes GROUP BY dia ORDER BY dia DESC;
GO

-- 10. Unidades vendidas por SKU y sucursal.
-- Solo pedidos pagados o entregados; cero filas indica que no hay ventas registradas.
WITH fuentes AS (
    SELECT CAST('071' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.unidades AS unidades
    FROM (SELECT d.sku,SUM(CONVERT(bigint,d.cantidad)) AS unidades FROM [KFC_Local].[kfc].detalle d JOIN [KFC_Local].[kfc].pedido p ON p.id=d.pedido WHERE p.sucursal='071' AND p.estado IN ('PAGADO','ENTREGADO') GROUP BY d.sku) AS x
    UNION ALL
    SELECT CAST('072' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.unidades AS unidades
    FROM OPENQUERY([KFC_AZURE], 'SELECT d.sku,SUM(CONVERT(bigint,d.cantidad)) AS unidades FROM kfc.detalle d JOIN kfc.pedido p ON p.id=d.pedido WHERE p.sucursal=''072'' AND p.estado IN (''PAGADO'',''ENTREGADO'') GROUP BY d.sku') AS x
    UNION ALL
    SELECT CAST('073' AS varchar(3)) COLLATE Modern_Spanish_CI_AS AS sucursal, x.sku COLLATE Modern_Spanish_CI_AS AS sku, x.unidades AS unidades
    FROM OPENQUERY([KFC_AWS], 'SELECT d.sku,SUM(CONVERT(bigint,d.cantidad)) AS unidades FROM kfc.detalle d JOIN kfc.pedido p ON p.id=d.pedido WHERE p.sucursal=''073'' AND p.estado IN (''PAGADO'',''ENTREGADO'') GROUP BY d.sku') AS x
)
SELECT sku,
 SUM(CASE WHEN sucursal='071' THEN unidades ELSE 0 END) AS unidades_071,
 SUM(CASE WHEN sucursal='072' THEN unidades ELSE 0 END) AS unidades_072,
 SUM(CASE WHEN sucursal='073' THEN unidades ELSE 0 END) AS unidades_073
FROM fuentes GROUP BY sku ORDER BY sku;
GO

