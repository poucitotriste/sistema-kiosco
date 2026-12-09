-- Socios y puntos con relaciones. Ejecutar completo, conectado a la base de la sucursal (KFC_Local, KFC_Azure o KFC_AWS).
-- Requiere 00_Esquema_Inicial.sql y 07_Flujo_Completo.sql (o el esquema de la sucursal). Se puede ejecutar mas de una vez.
-- Antes el "socio" era solo un texto en el pedido. Ahora:
--   kfc.socio              un registro por celular, con puntos acumulados, canjeados y saldo, y su cliente de facturacion si se conoce.
--   kfc.movimiento_puntos  cada acreditacion (o canje o ajuste) ligada al socio y al pedido; un pedido acredita una sola vez.
-- Los puntos acreditados que ya existian en pedidos se trasladan a estas tablas. No se borra ni se cambia ningun pedido.
SET NOCOUNT ON;
GO
IF OBJECT_ID(N'kfc.socio', N'U') IS NULL
CREATE TABLE kfc.socio(
    celular       nvarchar(255) COLLATE Modern_Spanish_CI_AS NOT NULL,
    nombre        nvarchar(255) COLLATE Modern_Spanish_CI_AS NULL,
    cliente       varchar(13)   COLLATE Modern_Spanish_CI_AS NULL,
    creado        datetimeoffset(0) NOT NULL CONSTRAINT DF_socio_creado DEFAULT (SYSDATETIMEOFFSET()),
    ultima_compra datetimeoffset(0) NULL,
    acumulados    int NOT NULL CONSTRAINT DF_socio_acumulados DEFAULT (0),
    canjeados     int NOT NULL CONSTRAINT DF_socio_canjeados DEFAULT (0),
    saldo         AS (acumulados - canjeados) PERSISTED,
    CONSTRAINT PK_socio PRIMARY KEY (celular),
    CONSTRAINT FK_socio_cliente FOREIGN KEY (cliente) REFERENCES kfc.cliente (documento),
    CONSTRAINT CK_socio_celular CHECK (celular NOT LIKE N'%[^0-9]%' AND LEN(celular) BETWEEN 7 AND 15),
    CONSTRAINT CK_socio_puntos CHECK (acumulados >= 0 AND canjeados >= 0 AND canjeados <= acumulados)
);
GO
IF OBJECT_ID(N'kfc.movimiento_puntos', N'U') IS NULL
CREATE TABLE kfc.movimiento_puntos(
    id      uniqueidentifier NOT NULL CONSTRAINT DF_movimiento_puntos_id DEFAULT (NEWID()),
    celular nvarchar(255) COLLATE Modern_Spanish_CI_AS NOT NULL,
    pedido  uniqueidentifier NULL,
    tipo    varchar(10) COLLATE Modern_Spanish_CI_AS NOT NULL,
    puntos  int NOT NULL,
    motivo  nvarchar(255) COLLATE Modern_Spanish_CI_AS NULL,
    creado  datetimeoffset(0) NOT NULL CONSTRAINT DF_movimiento_puntos_creado DEFAULT (SYSDATETIMEOFFSET()),
    CONSTRAINT PK_movimiento_puntos PRIMARY KEY (id),
    CONSTRAINT FK_movimiento_puntos_socio FOREIGN KEY (celular) REFERENCES kfc.socio (celular),
    CONSTRAINT FK_movimiento_puntos_pedido FOREIGN KEY (pedido) REFERENCES kfc.pedido (id),
    CONSTRAINT CK_movimiento_puntos_tipo CHECK (tipo IN ('ACUMULA','CANJE','AJUSTE')),
    CONSTRAINT CK_movimiento_puntos_valor CHECK (puntos <> 0 AND ((tipo='ACUMULA' AND puntos > 0) OR (tipo='CANJE' AND puntos < 0) OR tipo='AJUSTE'))
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_movimiento_puntos_acredita' AND object_id = OBJECT_ID(N'kfc.movimiento_puntos'))
CREATE UNIQUE NONCLUSTERED INDEX UX_movimiento_puntos_acredita ON kfc.movimiento_puntos (pedido) WHERE tipo = 'ACUMULA' AND pedido IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_movimiento_puntos_celular' AND object_id = OBJECT_ID(N'kfc.movimiento_puntos'))
CREATE NONCLUSTERED INDEX IX_movimiento_puntos_celular ON kfc.movimiento_puntos (celular, creado DESC);
GO
-- Traslado de lo que ya existia: socios con celular valido y puntos ya acreditados en pedidos.
INSERT kfc.socio(celular)
SELECT DISTINCT p.socio FROM kfc.pedido p
WHERE p.socio IS NOT NULL AND p.socio NOT LIKE N'%[^0-9]%' AND LEN(p.socio) BETWEEN 7 AND 15
  AND NOT EXISTS (SELECT 1 FROM kfc.socio s WHERE s.celular = p.socio COLLATE Modern_Spanish_CI_AS);
GO
INSERT kfc.movimiento_puntos(celular, pedido, tipo, puntos, motivo, creado)
SELECT p.socio, p.id, 'ACUMULA', p.puntos_acreditados, N'Compra (traslado)', p.creado
FROM kfc.pedido p
WHERE p.puntos_acreditados > 0 AND p.socio IS NOT NULL AND p.socio NOT LIKE N'%[^0-9]%' AND LEN(p.socio) BETWEEN 7 AND 15
  AND NOT EXISTS (SELECT 1 FROM kfc.movimiento_puntos m WHERE m.pedido = p.id AND m.tipo = 'ACUMULA');
GO
UPDATE s SET
    acumulados = COALESCE(x.acum, 0),
    canjeados = COALESCE(x.canje, 0),
    ultima_compra = x.ultima
FROM kfc.socio s
OUTER APPLY (
    SELECT SUM(CASE WHEN m.puntos > 0 THEN m.puntos END) AS acum,
           SUM(CASE WHEN m.tipo = 'CANJE' THEN -m.puntos END) AS canje,
           MAX(CASE WHEN m.tipo = 'ACUMULA' THEN m.creado END) AS ultima
    FROM kfc.movimiento_puntos m WHERE m.celular = s.celular
) x;
GO
-- Relacion con el cliente de facturacion cuando el mismo pedido tiene celular y documento.
UPDATE s SET cliente = x.cliente
FROM kfc.socio s
CROSS APPLY (SELECT TOP 1 p.cliente FROM kfc.pedido p WHERE p.socio = s.celular COLLATE Modern_Spanish_CI_AS AND p.cliente IS NOT NULL ORDER BY p.creado DESC) x
WHERE s.cliente IS NULL;
GO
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
   INSERT kfc.movimiento_puntos(celular,pedido,tipo,puntos,motivo) VALUES(@celular,@pedido,'ACUMULA',@acreditados,N'Compra');
   UPDATE kfc.socio SET acumulados=acumulados+@acreditados,ultima_compra=SYSDATETIMEOFFSET(),
     cliente=COALESCE(cliente,(SELECT cliente FROM kfc.pedido WHERE id=@pedido)) WHERE celular=@celular;
  END;
  COMMIT;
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
  SELECT @puntos AS puntos,(SELECT saldo FROM kfc.socio WHERE celular=@socio) AS saldo;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
IF DATABASE_PRINCIPAL_ID(N'kfc_backend') IS NOT NULL
BEGIN
    GRANT SELECT, INSERT, UPDATE ON kfc.socio TO kfc_backend;
    GRANT SELECT, INSERT ON kfc.movimiento_puntos TO kfc_backend;
END;
GO
PRINT 'Socios y puntos instalados.';
GO
