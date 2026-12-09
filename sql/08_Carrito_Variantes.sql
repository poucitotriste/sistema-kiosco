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
  DECLARE @productos TABLE(id int IDENTITY PRIMARY KEY, sku varchar(64), cantidad int, extras nvarchar(max));
  INSERT @productos(sku,cantidad,extras) SELECT sku,cantidad,COALESCE(extras,N'{}') FROM OPENJSON(@lista)
   WITH(sku varchar(64),cantidad int,extras nvarchar(max) AS JSON);
  IF NOT EXISTS(SELECT 1 FROM @productos) THROW 51402,N'El carrito está vacío.',1;
  IF EXISTS(SELECT 1 FROM kfc.detalle WHERE pedido=@pedido)
  BEGIN
   DECLARE @solicitadas TABLE(sku varchar(64),cantidad int, firma nvarchar(max));
   DECLARE @guardadas TABLE(sku varchar(64),cantidad int, firma nvarchar(max));
   INSERT @solicitadas
    SELECT p.sku,p.cantidad,COALESCE((SELECT j.[key] AS codigo,CONVERT(int,j.value) AS cantidad
      FROM OPENJSON(p.extras) j ORDER BY j.[key] FOR JSON PATH),N'[]') FROM @productos p;
   INSERT @guardadas
    SELECT d.sku,d.cantidad,COALESCE((SELECT e.extra AS codigo,e.unidades_por_producto AS cantidad
      FROM kfc.detalle_extra e WHERE e.detalle=d.id ORDER BY e.extra FOR JSON PATH),N'[]')
    FROM kfc.detalle d WHERE d.pedido=@pedido;
   IF EXISTS(SELECT sku,cantidad,firma,COUNT(*) AS veces FROM @solicitadas GROUP BY sku,cantidad,firma
      EXCEPT SELECT sku,cantidad,firma,COUNT(*) FROM @guardadas GROUP BY sku,cantidad,firma)
    OR EXISTS(SELECT sku,cantidad,firma,COUNT(*) AS veces FROM @guardadas GROUP BY sku,cantidad,firma
      EXCEPT SELECT sku,cantidad,firma,COUNT(*) FROM @solicitadas GROUP BY sku,cantidad,firma)
    THROW 51401,N'El identificador pertenece a otro carrito.',1;
  END
  ELSE
  BEGIN
   DECLARE @id int,@sku varchar(64),@cantidad int,@extras nvarchar(max),@linea uniqueidentifier;
   WHILE EXISTS(SELECT 1 FROM @productos)
   BEGIN
    SELECT TOP(1) @id=id,@sku=sku,@cantidad=cantidad,@extras=extras FROM @productos ORDER BY id;
    EXEC kfc.agregar_linea @pedido,@sku,@cantidad,@linea OUTPUT,@extras;
    DELETE FROM @productos WHERE id=@id;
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
