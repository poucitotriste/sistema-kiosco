-- Puntos compartidos entre sucursales. Ejecutar completo en la base de cada sucursal (KFC_Local, KFC_Azure y KFC_AWS). Requiere 18_Socios_Puntos.sql.
-- Cada movimiento de puntos tiene un id unico y se copia a las otras bases; el saldo de un socio es la suma de TODOS sus movimientos,
-- sin importar en que sucursal compro. Aplicar un movimiento que ya existe no hace nada, asi que se puede repetir sin duplicar puntos.
SET NOCOUNT ON;
GO
IF COL_LENGTH(N'kfc.movimiento_puntos', N'sucursal') IS NULL
    ALTER TABLE kfc.movimiento_puntos ADD sucursal char(3) COLLATE Modern_Spanish_CI_AS NULL;
GO
-- El pedido de un movimiento replicado vive en otra base, asi que ya no puede ser una clave foranea local.
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_movimiento_puntos_pedido')
    ALTER TABLE kfc.movimiento_puntos DROP CONSTRAINT FK_movimiento_puntos_pedido;
GO
UPDATE m SET sucursal = p.sucursal
FROM kfc.movimiento_puntos m JOIN kfc.pedido p ON p.id = m.pedido
WHERE m.sucursal IS NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_movimiento_puntos_sucursal')
    ALTER TABLE kfc.movimiento_puntos ADD CONSTRAINT CK_movimiento_puntos_sucursal CHECK (sucursal IS NULL OR sucursal LIKE '[0-9][0-9][0-9]');
GO
CREATE OR ALTER PROCEDURE kfc.recalcular_socio @celular nvarchar(255)
AS
BEGIN
 SET NOCOUNT ON;
 UPDATE s SET acumulados = COALESCE(x.acum, 0), canjeados = COALESCE(x.canje, 0), ultima_compra = x.ultima
 FROM kfc.socio s
 OUTER APPLY (
   SELECT SUM(CASE WHEN m.puntos > 0 THEN m.puntos END) AS acum,
          SUM(CASE WHEN m.tipo = 'CANJE' THEN -m.puntos END) AS canje,
          MAX(CASE WHEN m.tipo = 'ACUMULA' THEN m.creado END) AS ultima
   FROM kfc.movimiento_puntos m WHERE m.celular = s.celular
 ) x
 WHERE s.celular = @celular;
END;
GO
-- Recibe movimientos (y nombres de socios) en JSON, inserta los que faltan y recalcula los saldos afectados. Devuelve cuantos movimientos eran nuevos.
CREATE OR ALTER PROCEDURE kfc.aplicar_movimientos_puntos @movimientos nvarchar(max), @socios nvarchar(max) = NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @m TABLE(id uniqueidentifier PRIMARY KEY, celular nvarchar(255) COLLATE Modern_Spanish_CI_AS NOT NULL, pedido uniqueidentifier NULL,
     tipo varchar(10) COLLATE Modern_Spanish_CI_AS NOT NULL, puntos int NOT NULL, motivo nvarchar(255) COLLATE Modern_Spanish_CI_AS NULL,
     creado datetimeoffset(0) NOT NULL, sucursal char(3) COLLATE Modern_Spanish_CI_AS NULL);
  INSERT @m SELECT id, celular, pedido, tipo, puntos, motivo, creado, sucursal
  FROM OPENJSON(@movimientos) WITH (id uniqueidentifier '$.id', celular nvarchar(255) '$.celular', pedido uniqueidentifier '$.pedido',
     tipo varchar(10) '$.tipo', puntos int '$.puntos', motivo nvarchar(255) '$.motivo', creado datetimeoffset(0) '$.creado', sucursal char(3) '$.sucursal');
  DELETE x FROM @m x WHERE EXISTS (SELECT 1 FROM kfc.movimiento_puntos e WHERE e.id = x.id)
     OR (x.tipo = 'ACUMULA' AND x.pedido IS NOT NULL AND EXISTS (SELECT 1 FROM kfc.movimiento_puntos e WHERE e.pedido = x.pedido AND e.tipo = 'ACUMULA'));
  INSERT kfc.socio(celular) SELECT DISTINCT x.celular FROM @m x
   WHERE NOT EXISTS (SELECT 1 FROM kfc.socio s WITH (UPDLOCK, HOLDLOCK) WHERE s.celular = x.celular);
  INSERT kfc.movimiento_puntos(id, celular, pedido, tipo, puntos, motivo, creado, sucursal)
   SELECT id, celular, pedido, tipo, puntos, motivo, creado, sucursal FROM @m;
  DECLARE @nuevos int = @@ROWCOUNT;
  IF @socios IS NOT NULL
   UPDATE s SET nombre = j.nombre
   FROM kfc.socio s JOIN OPENJSON(@socios) WITH (celular nvarchar(255) '$.celular', nombre nvarchar(255) '$.nombre') j ON s.celular = j.celular COLLATE Modern_Spanish_CI_AS
   WHERE s.nombre IS NULL AND j.nombre IS NOT NULL AND LEN(j.nombre) >= 3;
  DECLARE @c nvarchar(255);
  DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT celular FROM @m;
  OPEN cur; FETCH NEXT FROM cur INTO @c;
  WHILE @@FETCH_STATUS = 0 BEGIN EXEC kfc.recalcular_socio @c; FETCH NEXT FROM cur INTO @c; END;
  CLOSE cur; DEALLOCATE cur;
  COMMIT;
  SELECT @nuevos AS nuevos;
 END TRY
 BEGIN CATCH
  IF XACT_STATE() <> 0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
-- Al acreditar en esta sucursal, el movimiento queda marcado con su origen (la sucursal del pedido).
CREATE OR ALTER PROCEDURE kfc.registrar_puntos
 @pedido uniqueidentifier,@ofrecidos int,@socio nvarchar(255)=NULL,@acreditados int=0
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN ('PAGADO','ENTREGADO')) THROW 51101,N'Pedido inexistente o estado incompatible.',1;
  IF @ofrecidos IS NULL OR @ofrecidos<0 THROW 51119,N'Puntos inválidos.',1;
  IF EXISTS(SELECT 1 FROM kfc.pedido WHERE id=@pedido AND puntos_acreditados>0 AND
   (puntos_acreditados<>@acreditados OR puntos_ofrecidos<>@ofrecidos OR (@socio IS NOT NULL AND socio<>@socio))) THROW 51120,N'Puntos ya acreditados.',1;
  UPDATE kfc.pedido SET puntos_ofrecidos=@ofrecidos,puntos_acreditados=@acreditados,socio=COALESCE(@socio,socio) WHERE id=@pedido;
  DECLARE @celular nvarchar(255)=(SELECT socio FROM kfc.pedido WHERE id=@pedido);
  IF @acreditados>0 AND @celular IS NOT NULL AND NOT EXISTS(SELECT 1 FROM kfc.movimiento_puntos WHERE pedido=@pedido AND tipo='ACUMULA')
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM kfc.socio WITH(UPDLOCK,HOLDLOCK) WHERE celular=@celular) INSERT kfc.socio(celular) VALUES(@celular);
   INSERT kfc.movimiento_puntos(celular,pedido,tipo,puntos,motivo,sucursal)
    VALUES(@celular,@pedido,'ACUMULA',@acreditados,N'Compra',(SELECT sucursal FROM kfc.pedido WHERE id=@pedido));
   UPDATE kfc.socio SET cliente=COALESCE(cliente,(SELECT cliente FROM kfc.pedido WHERE id=@pedido)) WHERE celular=@celular;
   EXEC kfc.recalcular_socio @celular;
  END;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
IF DATABASE_PRINCIPAL_ID(N'kfc_backend') IS NOT NULL
BEGIN
    GRANT EXECUTE ON kfc.aplicar_movimientos_puntos TO kfc_backend;
    GRANT EXECUTE ON kfc.recalcular_socio TO kfc_backend;
END;
GO
PRINT 'Puntos compartidos entre sucursales instalados.';
GO
