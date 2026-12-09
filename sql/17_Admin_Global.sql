-- Administrador global. Ejecutar en las tres bases (KFC_Local, KFC_Azure y KFC_AWS), para poder administrar todas las sucursales
-- desde cualquiera de las tres instalaciones.
-- Agrega el rol ADMIN_GLOBAL a las cuentas del personal y una bitacora de los cambios aplicados a varias sucursales
-- (cada instalacion guarda en su propia base los cambios que se hicieron desde ella).
-- No toca cuentas existentes ni datos. Se puede ejecutar mas de una vez.
SET NOCOUNT ON;
GO
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_cuenta_personal_rol' AND parent_object_id = OBJECT_ID(N'kfc.cuenta_personal')
           AND definition NOT LIKE N'%ADMIN_GLOBAL%')
BEGIN
    ALTER TABLE kfc.cuenta_personal DROP CONSTRAINT CK_cuenta_personal_rol;
    ALTER TABLE kfc.cuenta_personal WITH CHECK ADD CONSTRAINT CK_cuenta_personal_rol
        CHECK (rol IN ('EMPLEADO','ADMINISTRADOR','ADMIN_GLOBAL'));
END;
GO
IF OBJECT_ID(N'kfc.registro_global', N'U') IS NULL
CREATE TABLE kfc.registro_global(
    id        uniqueidentifier NOT NULL CONSTRAINT DF_registro_global_id DEFAULT (NEWID()),
    creado    datetimeoffset(0) NOT NULL CONSTRAINT DF_registro_global_creado DEFAULT (SYSDATETIMEOFFSET()),
    cuenta    uniqueidentifier NOT NULL,
    accion    varchar(40)  COLLATE Modern_Spanish_CI_AS NOT NULL,
    sucursal  varchar(3)   COLLATE Modern_Spanish_CI_AS NOT NULL,
    sku       varchar(64)  COLLATE Modern_Spanish_CI_AS NULL,
    resultado varchar(10)  COLLATE Modern_Spanish_CI_AS NOT NULL,
    detalle   nvarchar(500) COLLATE Modern_Spanish_CI_AS NULL,
    CONSTRAINT PK_registro_global PRIMARY KEY (id),
    CONSTRAINT FK_registro_global_cuenta FOREIGN KEY (cuenta) REFERENCES kfc.cuenta_personal (id),
    CONSTRAINT CK_registro_global_resultado CHECK (resultado IN ('OK','ERROR'))
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_registro_global_creado' AND object_id = OBJECT_ID(N'kfc.registro_global'))
CREATE NONCLUSTERED INDEX IX_registro_global_creado ON kfc.registro_global (creado DESC);
GO
PRINT 'Administrador global instalado.';
GO
