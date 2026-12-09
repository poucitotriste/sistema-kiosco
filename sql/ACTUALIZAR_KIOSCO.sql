-- Ejecutar completo en SSMS sobre la base local ya instalada.
USE [KFC_Local];
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE kfc.confirmar_facturacion
 @pedido uniqueidentifier, @kiosco varchar(64), @donacion decimal(12,2),
 @documento varchar(32)=NULL, @tipo varchar(30)=NULL, @nombre nvarchar(255)=NULL,
 @direccion nvarchar(255)=NULL, @telefono varchar(32)=NULL, @email nvarchar(150)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @estado varchar(30), @aporte decimal(12,2), @total decimal(12,2);
  SELECT @estado=estado, @aporte=donacion FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK)
   WHERE id=@pedido AND kiosco=@kiosco;
  IF @estado IS NULL THROW 51501,N'Pedido no encontrado en este kiosco.',1;

  IF @estado='EN_COBRO'
  BEGIN
   IF @aporte<>@donacion
    OR (@documento IS NULL AND EXISTS(SELECT 1 FROM kfc.receptor_pedido WHERE pedido=@pedido))
    OR (@documento IS NOT NULL AND EXISTS(
     SELECT @documento,@tipo,@nombre,@direccion,@telefono,@email
     EXCEPT
     SELECT documento,tipo,nombre,direccion,telefono,email FROM kfc.receptor_pedido WHERE pedido=@pedido
    ))
    THROW 51502,N'La facturación ya se confirmó con otros datos.',1;
  END
  ELSE
  BEGIN
   IF @estado<>'ABIERTO' THROW 51503,N'El pedido no admite confirmar facturación.',1;
   EXEC kfc.preparar_cobro @pedido,@total OUTPUT,@donacion,@documento,@tipo,@nombre,@direccion,@telefono,@email;
  END;

  SELECT @total=total_cobrado FROM kfc.v_total WHERE pedido=@pedido;
  COMMIT;
  SELECT @pedido AS id, 'EN_COBRO' AS estado, @total AS total, @donacion AS donacion,
   COALESCE(@tipo,'CONSUMIDOR_FINAL') AS tipo_cliente;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
GRANT EXECUTE ON OBJECT::kfc.confirmar_facturacion TO kfc_backend;
GO
PRINT N'Facturación del kiosco habilitada.';
GO


-- Ejecutar en KFC_Local después de 06_Facturacion_Kiosco.sql.
-- Agrega operaciones del kiosco. Conserva las tablas y los pedidos existentes.
USE [KFC_Local];
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE kfc.guardar_carrito
 @pedido uniqueidentifier, @kiosco varchar(64), @modalidad varchar(30), @lista nvarchar(max), @socio nvarchar(255)=NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC kfc.abrir_pedido @kiosco,@modalidad,@pedido OUTPUT;
  DECLARE @productos TABLE(sku varchar(64) PRIMARY KEY,cantidad int,extras nvarchar(max));
  INSERT @productos SELECT sku,cantidad,COALESCE(extras,N'{}') FROM OPENJSON(@lista)
   WITH(sku varchar(64),cantidad int,extras nvarchar(max) AS JSON);
  IF NOT EXISTS(SELECT 1 FROM @productos) THROW 51402,N'El carrito está vacío.',1;
  IF EXISTS(SELECT 1 FROM kfc.detalle WHERE pedido=@pedido)
  BEGIN
   IF EXISTS(SELECT sku,cantidad FROM @productos EXCEPT SELECT sku,cantidad FROM kfc.detalle WHERE pedido=@pedido)
    OR EXISTS(SELECT sku,cantidad FROM kfc.detalle WHERE pedido=@pedido EXCEPT SELECT sku,cantidad FROM @productos)
    THROW 51401,N'El identificador pertenece a otro carrito.',1;
   IF EXISTS(
    SELECT p.sku,j.[key] COLLATE DATABASE_DEFAULT AS extra,CONVERT(int,j.value) AS cantidad
     FROM @productos p CROSS APPLY OPENJSON(p.extras) j
    EXCEPT
    SELECT d.sku,e.extra,e.unidades_por_producto FROM kfc.detalle d JOIN kfc.detalle_extra e ON e.detalle=d.id WHERE d.pedido=@pedido
   ) OR EXISTS(
    SELECT d.sku,e.extra,e.unidades_por_producto FROM kfc.detalle d JOIN kfc.detalle_extra e ON e.detalle=d.id WHERE d.pedido=@pedido
    EXCEPT
    SELECT p.sku,j.[key] COLLATE DATABASE_DEFAULT,CONVERT(int,j.value) FROM @productos p CROSS APPLY OPENJSON(p.extras) j
   ) THROW 51401,N'Los extras no coinciden con el carrito guardado.',1;
  END
  ELSE
  BEGIN
   DECLARE @sku varchar(64),@cantidad int,@extras nvarchar(max),@linea uniqueidentifier;
   WHILE EXISTS(SELECT 1 FROM @productos)
   BEGIN
    SELECT TOP(1) @sku=sku,@cantidad=cantidad,@extras=extras FROM @productos ORDER BY sku;
    EXEC kfc.agregar_linea @pedido,@sku,@cantidad,@linea OUTPUT,@extras;
    DELETE FROM @productos WHERE sku=@sku;
   END;
   IF @socio IS NOT NULL EXEC kfc.identificar_socio @pedido,@socio;
  END;
  SELECT p.id,p.kiosco,p.modalidad,p.estado,v.unidades,v.subtotal,v.iva,v.total_cobrado AS total
   FROM kfc.pedido p JOIN kfc.v_total v ON v.pedido=p.id WHERE p.id=@pedido;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE kfc.consultar_pedido @pedido uniqueidentifier,@kiosco varchar(64)
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WHERE id=@pedido AND kiosco=@kiosco) THROW 51501,N'Pedido no encontrado.',1;
 SELECT p.id,p.sucursal,p.kiosco,p.creado,p.estado,p.modalidad,p.socio,p.puntos_ofrecidos,p.puntos_acreditados,
 v.unidades,v.subtotal,v.iva,v.donacion,v.total_cobrado AS total
 FROM kfc.pedido p JOIN kfc.v_total v ON v.pedido=p.id WHERE p.id=@pedido;
 SELECT d.id,d.sku,d.nombre,d.cantidad,d.pvp_unitario,d.base,d.iva,d.total_linea,p.imagen
 FROM kfc.v_linea d JOIN kfc.producto p ON p.sku=d.sku WHERE d.pedido=@pedido ORDER BY d.nombre,d.id;
 SELECT e.detalle,e.extra,e.nombre,e.unidades_por_producto,e.pvp_unitario FROM kfc.detalle_extra e
 JOIN kfc.detalle d ON d.id=e.detalle WHERE d.pedido=@pedido ORDER BY e.extra;
 SELECT tipo,documento,nombre,direccion,telefono,email FROM kfc.receptor_pedido WHERE pedido=@pedido;
 SELECT t.codigo_retiro,t.token_qr,t.emitido,f.numero AS factura,f.fecha AS fecha_factura,
 f.emisor_ruc,f.emisor_nombre,f.direccion_sucursal,f.nombre_cliente,f.documento,
 f.subtotal,f.iva,f.donacion,f.total_cobrado
 FROM kfc.ticket t LEFT JOIN kfc.factura f ON f.pedido=t.pedido WHERE t.pedido=@pedido;
 SELECT metodo,estado,monto,fecha,referencia,proveedor,marca,tipo_tarjeta,ultimos4
 FROM kfc.pago WHERE pedido=@pedido ORDER BY fecha,id;
END;
GO
CREATE OR ALTER PROCEDURE kfc.pagar_simulacion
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
CREATE OR ALTER PROCEDURE kfc.puntos_simulacion @pedido uniqueidentifier,@kiosco varchar(64),@socio nvarchar(255)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @puntos int;
  SELECT @puntos=puntos_ofrecidos FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND kiosco=@kiosco AND estado='PAGADO';
  IF @puntos IS NULL THROW 51503,N'Pedido no disponible para puntos.',1;
  EXEC kfc.registrar_puntos @pedido,@puntos,@socio,@puntos;
  COMMIT;
  SELECT @puntos AS puntos;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE kfc.cancelar_kiosco @pedido uniqueidentifier,@kiosco varchar(64)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @estado varchar(30);
  SELECT @estado=estado FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND kiosco=@kiosco;
  IF @estado IS NULL THROW 51501,N'Pedido no encontrado.',1;
  IF @estado<>'CANCELADO' EXEC kfc.cambiar_estado @pedido,'CANCELADO';
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
GRANT EXECUTE ON OBJECT::kfc.guardar_carrito TO kfc_backend;
GRANT EXECUTE ON OBJECT::kfc.consultar_pedido TO kfc_backend;
GRANT EXECUTE ON OBJECT::kfc.pagar_simulacion TO kfc_backend;
GRANT EXECUTE ON OBJECT::kfc.puntos_simulacion TO kfc_backend;
GRANT EXECUTE ON OBJECT::kfc.cancelar_kiosco TO kfc_backend;
GO
PRINT N'Flujo del kiosco actualizado. Los pagos se registran como simulación.';
GO
