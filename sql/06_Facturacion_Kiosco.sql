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
