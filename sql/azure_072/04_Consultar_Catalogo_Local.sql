-- SOLO LECTURA: conectarse en SSMS a KFC_Local y ejecutar el archivo completo.
-- Devuelve exclusivamente datos de catalogo y la oferta de la sucursal 071.
-- No lee clientes, pedidos, facturas, pagos, cuentas, contrasenas ni sesiones.
SET NOCOUNT ON;
IF DB_NAME() <> N'KFC_Local'
    THROW 51030, 'Seleccione KFC_Local antes de ejecutar esta consulta.', 1;

SELECT codigo, nombre, imagen, orden, activa
FROM kfc.categoria ORDER BY codigo;

SELECT sku, nombre, descripcion, imagen, alt_imagen, activo
FROM kfc.producto ORDER BY sku;

SELECT categoria, sku, posicion
FROM kfc.categoria_producto ORDER BY categoria, sku;

SELECT codigo, nombre
FROM kfc.grupo_extra ORDER BY codigo;

SELECT codigo, grupo, nombre, pvp_adicional, activo
FROM kfc.extra ORDER BY codigo;

SELECT sku, extra
FROM kfc.producto_extra ORDER BY sku, extra;

SELECT sucursal, sku, pvp, iva_pct, disponible
FROM kfc.oferta WHERE sucursal = '071' ORDER BY sku;
