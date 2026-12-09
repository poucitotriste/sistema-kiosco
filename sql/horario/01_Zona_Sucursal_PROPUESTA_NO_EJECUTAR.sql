/*
 PROPUESTA PARA REVISION. NO EJECUTADA EN NINGUNA BASE.

 NO NECESARIA PARA 071, 072 NI 073: las tres sucursales estan en Ecuador
 continental y el procedimiento y CHECK actuales ya calculan UTC-05:00.
 No ejecutar esta propuesta para la correccion continental. El soporte de una
 zona futura requiere un nuevo diseno y pruebas, no este borrador sin probar.

 Objetivo: registrar una zona por sucursal y preparar la numeracion de tickets
 para Ecuador continental o Galapagos. Esta migracion NO modifica pedidos,
 pagos, facturas ni tickets historicos. No corrige por si sola el backend,
 el frontend ni las consultas administrativas.

 Crea kfc.zona_horaria_sucursal, con zona provisional America/Guayaquil.
 Sustituye el CHECK fijo de ticket.dia por uno que admite UTC-05 o UTC-06;
 altera kfc.emitir_ticket para seleccionar el offset segun la sucursal.
 Los tickets antiguos conservan su dia; el nuevo CHECK sigue aceptandolos.

 El CHECK no puede comprobar por si solo que el offset corresponda a la
 sucursal: esa regla se aplica en emitir_ticket. Inserts directos a ticket
 deben quedar restringidos. Los offsets son los vigentes para pruebas actuales,
 no implementan reglas historicas ni cambios futuros de zona/horario.

 Precondiciones: revisar junto con cambios de backend y frontend; usar una
 conexion directa a UNA de las bases KFC_Local, KFC_Azure o KFC_AWS; verificar
 primero permisos, respaldo y que no haya una migracion previa. Hay que probar
 la migracion en copias antes de aplicarla a las bases existentes. No usar USE
 ni ejecutar mediante Linked Server. El valor provisional no confirma ciudad.

 Tras confirmar Galapagos, el cambio de configuracion debe coordinarse con
 backend/frontend. No recalcular tickets viejos ni reiniciar contadores.
 El conteo puede contener dias calculados con la zona anterior; documentarlo.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

-- Debe permanecer en 0 hasta aprobar, revisar y probar la migracion.
DECLARE @confirmar_revision bit = 0;
IF @confirmar_revision <> 1
    THROW 52100, 'Propuesta no ejecutada. Revise las instrucciones antes de habilitarla.', 1;

DECLARE @base sysname = DB_NAME();
DECLARE @codigo varchar(3) = CASE @base
    WHEN N'KFC_Local' THEN '071' WHEN N'KFC_Azure' THEN '072'
    WHEN N'KFC_AWS' THEN '073' ELSE NULL END;
IF @codigo IS NULL THROW 52101, 'Base de destino no reconocida.', 1;
IF @@TRANCOUNT <> 0 THROW 52102, 'Cierre la transaccion existente antes de continuar.', 1;
IF OBJECT_ID(N'kfc.zona_horaria_sucursal',N'U') IS NOT NULL
    THROW 52103, 'La tabla de zona ya existe. No se reaplicara la migracion.', 1;
IF (SELECT COUNT(*) FROM kfc.sucursal) <> 1 OR NOT EXISTS (SELECT 1 FROM kfc.sucursal WHERE codigo=@codigo)
    THROW 52104, 'Se esperaba una sola sucursal y el codigo correspondiente a la base.', 1;
IF OBJECT_ID(N'kfc.emitir_ticket',N'P') IS NULL
    THROW 52105, 'No existe el procedimiento original de tickets.', 1;

DECLARE @restriccion sysname;
IF (SELECT COUNT(*) FROM sys.check_constraints
    WHERE parent_object_id=OBJECT_ID(N'kfc.ticket') AND definition LIKE '%-05:00%'
      AND definition LIKE '%emitido%' AND definition LIKE '%dia%'
      AND is_disabled=0 AND is_not_trusted=0) <> 1
    THROW 52106, 'No se identifico una unica restriccion original activa y confiable.', 1;
SELECT @restriccion=name FROM sys.check_constraints
WHERE parent_object_id=OBJECT_ID(N'kfc.ticket') AND definition LIKE '%-05:00%'
  AND definition LIKE '%emitido%' AND definition LIKE '%dia%'
  AND is_disabled=0 AND is_not_trusted=0;

BEGIN TRY
  BEGIN TRANSACTION;
  CREATE TABLE kfc.zona_horaria_sucursal (
    sucursal varchar(3) COLLATE Modern_Spanish_CI_AS NOT NULL PRIMARY KEY,
    zona_iana varchar(64) COLLATE Modern_Spanish_CI_AS NOT NULL,
    CONSTRAINT FK_zona_sucursal FOREIGN KEY (sucursal) REFERENCES kfc.sucursal(codigo),
    CONSTRAINT CK_zona_sucursal_ec CHECK (zona_iana IN ('America/Guayaquil','Pacific/Galapagos'))
  );
  EXEC sys.sp_executesql
    N'INSERT kfc.zona_horaria_sucursal(sucursal,zona_iana) VALUES (@codigo,''America/Guayaquil'')',
    N'@codigo varchar(3)', @codigo=@codigo;

  DECLARE @sql nvarchar(max) = N'ALTER TABLE kfc.ticket DROP CONSTRAINT ' + QUOTENAME(@restriccion) + N';';
  EXEC sys.sp_executesql @sql;
  ALTER TABLE kfc.ticket WITH CHECK ADD CONSTRAINT CK_ticket_dia_zonas_ec CHECK (
    dia=CONVERT(date,SWITCHOFFSET(emitido,'-05:00')) OR
    dia=CONVERT(date,SWITCHOFFSET(emitido,'-06:00'))
  );

  EXEC(N'CREATE OR ALTER PROCEDURE kfc.emitir_ticket
    @pedido uniqueidentifier, @codigo varchar(16) OUTPUT, @fecha datetimeoffset(0)=NULL
  AS
  BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
      BEGIN TRANSACTION;
      IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK)
                    WHERE id=@pedido AND estado IN (''PAGADO'',''ENTREGADO''))
        THROW 51101,N''Pedido inexistente o estado incompatible.'',1;
      SET @codigo=NULL;
      SELECT @codigo=codigo_retiro FROM kfc.ticket WHERE pedido=@pedido;
      IF @codigo IS NULL
      BEGIN
        SET @fecha=COALESCE(@fecha,SYSDATETIMEOFFSET());
        IF NOT EXISTS(SELECT 1 FROM kfc.pago WHERE pedido=@pedido AND estado=''APROBADO'' AND fecha<=@fecha)
          THROW 51116,N''Falta un pago previo aprobado.'',1;
        DECLARE @s varchar(3),@dia date,@turno int,@offset varchar(6);
        SELECT @s=sucursal FROM kfc.pedido WHERE id=@pedido;
        SELECT @offset=CASE zona_iana WHEN ''America/Guayaquil'' THEN ''-05:00''
                       WHEN ''Pacific/Galapagos'' THEN ''-06:00'' END
        FROM kfc.zona_horaria_sucursal WHERE sucursal=@s;
        IF @offset IS NULL THROW 52107,N''Falta una zona horaria valida para la sucursal.'',1;
        SET @dia=CONVERT(date,SWITCHOFFSET(@fecha,@offset));
        UPDATE kfc.contador_turno WITH(UPDLOCK,SERIALIZABLE) SET ultimo=ultimo+1 WHERE sucursal=@s AND dia=@dia;
        IF @@ROWCOUNT=0 INSERT kfc.contador_turno(sucursal,dia,ultimo) VALUES(@s,@dia,1);
        SELECT @turno=ultimo FROM kfc.contador_turno WHERE sucursal=@s AND dia=@dia;
        INSERT kfc.ticket(pedido,sucursal,dia,turno,emitido,version_app)
        SELECT @pedido,@s,@dia,@turno,@fecha,k.version_app
        FROM kfc.pedido h JOIN kfc.kiosco k ON k.codigo=h.kiosco WHERE h.id=@pedido;
        SELECT @codigo=codigo_retiro FROM kfc.ticket WHERE pedido=@pedido;
      END;
      COMMIT;
    END TRY
    BEGIN CATCH
      IF XACT_STATE()<>0 ROLLBACK;
      THROW;
    END CATCH;
  END;');
  COMMIT TRANSACTION;
  PRINT 'Migracion de zona completada para la sucursal; revise el backend y el frontend.';
END TRY
BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
  THROW;
END CATCH;
