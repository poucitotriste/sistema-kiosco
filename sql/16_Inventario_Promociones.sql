-- Inventario por sucursal y promociones con descuento.
-- Ejecutar completo, conectado a la base de la sucursal (KFC_Local, KFC_Azure o KFC_AWS), con permiso para crear objetos.
-- Es una migracion para una base que ya tiene el esquema de 00_Esquema_Inicial.sql: crea tablas si faltan y
-- modifica la vista kfc.v_menu y los procedimientos kfc.agregar_linea y kfc.pagar_simulacion. No borra datos.
-- Regla de inventario: un producto sin fila en kfc.inventario no tiene control de existencias.
-- Las existencias se descuentan al aprobarse el pago, en la misma transaccion; un pago rechazado o un pedido cancelado no las afecta.
-- Regla de promociones: se aplica la de mayor porcentaje vigente. El descuento se redondea por unidad
-- (cantidad * ROUND((precio + extras) * porcentaje / 100, 2)) para que coincida con el calculo del kiosco.
SET NOCOUNT ON;
GO
IF OBJECT_ID(N'kfc.inventario', N'U') IS NULL
CREATE TABLE kfc.inventario(
    sucursal    varchar(3)  COLLATE Modern_Spanish_CI_AS NOT NULL,
    sku         varchar(64) COLLATE Modern_Spanish_CI_AS NOT NULL,
    existencias int NOT NULL,
    minimo      int NOT NULL CONSTRAINT DF_inventario_minimo DEFAULT (0),
    actualizado datetimeoffset(0) NOT NULL CONSTRAINT DF_inventario_actualizado DEFAULT (SYSDATETIMEOFFSET()),
    CONSTRAINT PK_inventario PRIMARY KEY (sucursal, sku),
    CONSTRAINT FK_inventario_oferta FOREIGN KEY (sucursal, sku) REFERENCES kfc.oferta (sucursal, sku),
    CONSTRAINT CK_inventario_existencias CHECK (existencias >= 0 AND existencias <= 1000000),
    CONSTRAINT CK_inventario_minimo CHECK (minimo >= 0 AND minimo <= 1000000)
);
GO
IF OBJECT_ID(N'kfc.movimiento_inventario', N'U') IS NULL
CREATE TABLE kfc.movimiento_inventario(
    id        uniqueidentifier NOT NULL CONSTRAINT DF_movimiento_id DEFAULT (NEWID()),
    sucursal  varchar(3)  COLLATE Modern_Spanish_CI_AS NOT NULL,
    sku       varchar(64) COLLATE Modern_Spanish_CI_AS NOT NULL,
    tipo      varchar(10) COLLATE Modern_Spanish_CI_AS NOT NULL,
    cantidad  int NOT NULL,
    pedido    uniqueidentifier NULL,
    motivo    nvarchar(255) COLLATE Modern_Spanish_CI_AS NULL,
    cuenta    uniqueidentifier NULL,
    creado    datetimeoffset(0) NOT NULL CONSTRAINT DF_movimiento_creado DEFAULT (SYSDATETIMEOFFSET()),
    CONSTRAINT PK_movimiento_inventario PRIMARY KEY (id),
    CONSTRAINT FK_movimiento_oferta FOREIGN KEY (sucursal, sku) REFERENCES kfc.oferta (sucursal, sku),
    CONSTRAINT FK_movimiento_pedido FOREIGN KEY (pedido) REFERENCES kfc.pedido (id),
    CONSTRAINT CK_movimiento_tipo CHECK (tipo IN ('ENTRADA','VENTA','AJUSTE'))
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_movimiento_pedido' AND object_id = OBJECT_ID(N'kfc.movimiento_inventario'))
CREATE NONCLUSTERED INDEX IX_movimiento_pedido ON kfc.movimiento_inventario (pedido, tipo);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_movimiento_sucursal_creado' AND object_id = OBJECT_ID(N'kfc.movimiento_inventario'))
CREATE NONCLUSTERED INDEX IX_movimiento_sucursal_creado ON kfc.movimiento_inventario (sucursal, creado DESC);
GO
IF OBJECT_ID(N'kfc.promocion', N'U') IS NULL
CREATE TABLE kfc.promocion(
    id         uniqueidentifier NOT NULL,
    nombre     nvarchar(255) COLLATE Modern_Spanish_CI_AS NOT NULL,
    porcentaje decimal(5,2) NOT NULL,
    inicio     datetimeoffset(0) NOT NULL,
    fin        datetimeoffset(0) NOT NULL,
    activa     bit NOT NULL CONSTRAINT DF_promocion_activa DEFAULT (1),
    creada     datetimeoffset(0) NOT NULL CONSTRAINT DF_promocion_creada DEFAULT (SYSDATETIMEOFFSET()),
    CONSTRAINT PK_promocion PRIMARY KEY (id),
    CONSTRAINT CK_promocion_porcentaje CHECK (porcentaje > 0 AND porcentaje <= 90),
    CONSTRAINT CK_promocion_fechas CHECK (fin > inicio),
    CONSTRAINT CK_promocion_nombre CHECK (LEN(LTRIM(RTRIM(nombre))) > 0)
);
GO
IF OBJECT_ID(N'kfc.promocion_producto', N'U') IS NULL
CREATE TABLE kfc.promocion_producto(
    promocion uniqueidentifier NOT NULL,
    sucursal  varchar(3)  COLLATE Modern_Spanish_CI_AS NOT NULL,
    sku       varchar(64) COLLATE Modern_Spanish_CI_AS NOT NULL,
    CONSTRAINT PK_promocion_producto PRIMARY KEY (promocion, sucursal, sku),
    CONSTRAINT FK_promocion_producto_promocion FOREIGN KEY (promocion) REFERENCES kfc.promocion (id),
    CONSTRAINT FK_promocion_producto_oferta FOREIGN KEY (sucursal, sku) REFERENCES kfc.oferta (sucursal, sku)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_promocion_producto_sku' AND object_id = OBJECT_ID(N'kfc.promocion_producto'))
CREATE NONCLUSTERED INDEX IX_promocion_producto_sku ON kfc.promocion_producto (sucursal, sku) INCLUDE (promocion);
GO
-- Inventario inicial de ejemplo: solo para ofertas que todavia no tienen fila.
INSERT kfc.inventario (sucursal, sku, existencias, minimo)
SELECT o.sucursal, o.sku, 100, 10 FROM kfc.oferta o
WHERE NOT EXISTS (SELECT 1 FROM kfc.inventario i WHERE i.sucursal = o.sucursal AND i.sku = o.sku);
GO
-- El menu oculta los productos agotados (existencias en 0).
ALTER VIEW kfc.v_menu AS
 SELECT o.sucursal,c.codigo AS categoria,c.nombre AS nombre_categoria,c.imagen AS imagen_categoria,
 c.orden,cp.posicion,p.sku,p.nombre,p.descripcion,p.imagen,p.alt_imagen,o.pvp,o.iva_pct
 FROM kfc.oferta o JOIN kfc.producto p ON p.sku=o.sku JOIN kfc.categoria_producto cp ON cp.sku=p.sku
 JOIN kfc.categoria c ON c.codigo=cp.categoria WHERE o.disponible=1 AND p.activo=1 AND c.activa=1
 AND NOT EXISTS (SELECT 1 FROM kfc.inventario i WHERE i.sucursal=o.sucursal AND i.sku=o.sku AND i.existencias<=0);
GO
-- agregar_linea: rechaza productos sin existencias suficientes (51105) y aplica la promocion vigente.
ALTER PROCEDURE kfc.agregar_linea
 @pedido uniqueidentifier, @sku varchar(64), @cantidad int, @linea uniqueidentifier OUTPUT,
 @extras nvarchar(max)=N'{}'
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN ('ABIERTO')) THROW 51101,N'Pedido inexistente o estado incompatible.',1;

 IF @extras IS NULL OR ISJSON(@extras)<>1 OR LEFT(LTRIM(@extras),1)<>'{' THROW 51104,N'Extras inválidos.',1;
 SET @linea=NEWID();
 INSERT kfc.detalle(id,pedido,sku,nombre,cantidad,pvp_unitario,iva_pct)
 SELECT @linea,@pedido,o.sku,p.nombre,@cantidad,o.pvp,o.iva_pct FROM kfc.oferta o JOIN kfc.producto p ON p.sku=o.sku
 JOIN kfc.pedido h ON h.id=@pedido AND h.sucursal=o.sucursal WHERE o.sku=@sku AND o.disponible=1 AND p.activo=1
 AND EXISTS(SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.categoria c ON c.codigo=cp.categoria WHERE cp.sku=o.sku AND c.activa=1)
 AND NOT EXISTS(SELECT 1 FROM kfc.inventario i WHERE i.sucursal=o.sucursal AND i.sku=o.sku AND i.existencias<@cantidad);
 IF @@ROWCOUNT<>1 THROW 51105,N'Producto no disponible.',1;
 IF EXISTS(SELECT 1 FROM OPENJSON(@extras) j WHERE j.type<>2 OR j.value LIKE '%[^0-9]%' OR TRY_CONVERT(int,j.value) IS NULL
 OR TRY_CONVERT(int,j.value) NOT BETWEEN 1 AND 99 OR NOT EXISTS(SELECT 1 FROM kfc.producto_extra x JOIN kfc.extra e
 ON e.codigo=x.extra WHERE x.sku=@sku AND e.activo=1 AND x.extra=j.[key] COLLATE Modern_Spanish_CI_AS))
 THROW 51106,N'Extra incompatible o cantidad inválida.',1;
 INSERT kfc.detalle_extra(detalle,sku,extra,nombre,unidades_por_producto,pvp_unitario)
 SELECT @linea,@sku,e.codigo,e.nombre,CONVERT(int,j.value),e.pvp_adicional FROM OPENJSON(@extras) j JOIN kfc.extra e ON e.codigo=j.[key] COLLATE Modern_Spanish_CI_AS;
 DECLARE @pct decimal(5,2)=(SELECT MAX(pr.porcentaje) FROM kfc.promocion pr
  JOIN kfc.promocion_producto pp ON pp.promocion=pr.id JOIN kfc.pedido h ON h.id=@pedido
  WHERE pr.activa=1 AND pp.sucursal=h.sucursal AND pp.sku=@sku
  AND SYSDATETIMEOFFSET()>=pr.inicio AND SYSDATETIMEOFFSET()<pr.fin);
 IF @pct IS NOT NULL
  UPDATE d SET descuento=d.cantidad*ROUND((d.pvp_unitario+COALESCE((SELECT SUM(x.unidades_por_producto*x.pvp_unitario)
   FROM kfc.detalle_extra x WHERE x.detalle=d.id),0))*@pct/100.00,2)
  FROM kfc.detalle d WHERE d.id=@linea;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
-- pagar_simulacion: al aprobar el pago descuenta las existencias; si no alcanzan lanza 51801 y revierte todo el pago.
ALTER PROCEDURE kfc.pagar_simulacion
 @pedido uniqueidentifier,@kiosco varchar(64),@solicitud uniqueidentifier,@metodo varchar(64),
 @resultado varchar(30),@tipo_tarjeta varchar(30)=NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @estado varchar(30),@importe decimal(12,2),@pago uniqueidentifier,@codigo varchar(16),@numero varchar(24),
   @referencia varchar(64)='SIM-'+CONVERT(varchar(36),@solicitud),@proveedor varchar(64)='SIMULADOR',
   @marca nvarchar(255)=NULL,@ultimos varchar(4)=NULL;
  SELECT @estado=estado FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND kiosco=@kiosco;
  IF @estado IS NULL THROW 51501,N'Pedido no encontrado.',1;
  IF @resultado NOT IN ('APROBADO','RECHAZADO') OR @metodo NOT IN ('TARJETA','DEUNA','EFECTIVO')
   THROW 51600,N'Pago de simulación inválido.',1;
  IF @metodo='TARJETA'
  BEGIN
   IF @tipo_tarjeta IS NULL OR @tipo_tarjeta NOT IN ('DEBITO','CREDITO') THROW 51600,N'Tipo de tarjeta inválido.',1;
   SET @marca='PRUEBA'; SET @ultimos='0000';
  END
  ELSE SET @tipo_tarjeta=NULL;
  SELECT @importe=total_cobrado FROM kfc.v_total WHERE pedido=@pedido;
  EXEC kfc.registrar_pago @pedido,@solicitud,@metodo,@resultado,@importe,@pago OUTPUT,
   @referencia=@referencia,@proveedor=@proveedor,@marca=@marca,@tipo_tarjeta=@tipo_tarjeta,@ultimos4=@ultimos;
  IF @resultado='APROBADO'
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM kfc.movimiento_inventario WHERE pedido=@pedido AND tipo='VENTA')
   BEGIN
    DECLARE @suc varchar(3)=(SELECT sucursal FROM kfc.pedido WHERE id=@pedido);
    DECLARE @consumo TABLE(sku varchar(64) COLLATE Modern_Spanish_CI_AS PRIMARY KEY, cantidad int NOT NULL);
    INSERT @consumo(sku,cantidad) SELECT d.sku,SUM(d.cantidad) FROM kfc.detalle d WHERE d.pedido=@pedido GROUP BY d.sku;
    IF EXISTS(SELECT 1 FROM @consumo c JOIN kfc.inventario i WITH(UPDLOCK,HOLDLOCK) ON i.sucursal=@suc AND i.sku=c.sku
              WHERE i.existencias<c.cantidad)
     THROW 51801,N'Existencias insuficientes.',1;
    UPDATE i SET existencias=i.existencias-c.cantidad,actualizado=SYSDATETIMEOFFSET()
    FROM kfc.inventario i JOIN @consumo c ON c.sku=i.sku WHERE i.sucursal=@suc;
    INSERT kfc.movimiento_inventario(sucursal,sku,tipo,cantidad,pedido,motivo)
    SELECT @suc,c.sku,'VENTA',-c.cantidad,@pedido,N'Venta del pedido' FROM @consumo c
    JOIN kfc.inventario i ON i.sucursal=@suc AND i.sku=c.sku;
   END;
   EXEC kfc.emitir_ticket @pedido,@codigo OUTPUT;
   DECLARE @pos varchar(64)='SIM-'+CONVERT(varchar(36),@pedido);
   EXEC kfc.emitir_factura @pedido,@pos,@numero OUTPUT;
   DECLARE @puntos int=CONVERT(int,FLOOR((SELECT total_productos FROM kfc.v_total WHERE pedido=@pedido)*10));
   -- Fórmula de práctica. No conecta con el programa real de fidelización.
   IF (SELECT puntos_ofrecidos FROM kfc.pedido WHERE id=@pedido) IS NULL
    EXEC kfc.registrar_puntos @pedido,@puntos;
  END;
  COMMIT;
  SELECT @resultado AS resultado,@pago AS pago,@codigo AS codigo_retiro,@numero AS factura;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
PRINT 'Inventario y promociones instalados.';
GO
