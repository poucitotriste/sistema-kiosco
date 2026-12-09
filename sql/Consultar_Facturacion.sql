USE [KFC_Local];
GO
SELECT TOP (10)
    p.id AS pedido,
    p.creado,
    p.estado,
    COALESCE(r.tipo, 'CONSUMIDOR_FINAL') AS tipo_facturacion,
    r.documento,
    r.nombre,
    r.direccion,
    r.telefono,
    r.email,
    v.subtotal,
    v.iva,
    v.donacion,
    v.total_cobrado
FROM kfc.pedido AS p
LEFT JOIN kfc.receptor_pedido AS r ON r.pedido = p.id
JOIN kfc.v_total AS v ON v.pedido = p.id
ORDER BY p.creado DESC;
GO
