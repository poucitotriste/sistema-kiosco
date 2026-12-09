-- Índice para las consultas de pedidos por sucursal. No modifica los pedidos.
USE [KFC_Local];
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'kfc.pedido') AND name=N'IX_pedido_sucursal_creado')
  CREATE INDEX IX_pedido_sucursal_creado ON kfc.pedido(sucursal,creado DESC) INCLUDE (estado,kiosco);
GO
