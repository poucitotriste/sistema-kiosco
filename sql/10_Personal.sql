-- Ejecutar en KFC_Local con una cuenta autorizada para crear objetos.
-- Añade cuentas de personal sin modificar los pedidos ni el catálogo.
USE [KFC_Local];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF OBJECT_ID(N'kfc.cuenta_personal', N'U') IS NULL
BEGIN
 CREATE TABLE kfc.cuenta_personal (
  id uniqueidentifier NOT NULL CONSTRAINT PK_cuenta_personal PRIMARY KEY DEFAULT NEWID(),
  usuario varchar(64) NOT NULL CONSTRAINT UQ_cuenta_personal_usuario UNIQUE,
  nombre nvarchar(255) NOT NULL,
  sucursal varchar(3) NOT NULL CONSTRAINT FK_cuenta_personal_sucursal REFERENCES kfc.sucursal(codigo),
  rol varchar(30) NOT NULL CONSTRAINT CK_cuenta_personal_rol CHECK (rol IN ('ADMINISTRADOR','EMPLEADO')),
  clave_hash varchar(255) NOT NULL,
  activa bit NOT NULL CONSTRAINT DF_cuenta_personal_activa DEFAULT 1,
  intentos int NOT NULL CONSTRAINT DF_cuenta_personal_intentos DEFAULT 0,
  bloqueada_hasta datetime2 NULL,
  creada datetime2 NOT NULL CONSTRAINT DF_cuenta_personal_creada DEFAULT SYSUTCDATETIME()
 );
END;
IF OBJECT_ID(N'kfc.sesion_personal', N'U') IS NULL
BEGIN
 CREATE TABLE kfc.sesion_personal (
  token_hash binary(32) NOT NULL CONSTRAINT PK_sesion_personal PRIMARY KEY,
  cuenta uniqueidentifier NOT NULL CONSTRAINT FK_sesion_personal_cuenta REFERENCES kfc.cuenta_personal(id),
  expira datetime2 NOT NULL,
  creada datetime2 NOT NULL CONSTRAINT DF_sesion_personal_creada DEFAULT SYSUTCDATETIME()
 );
 CREATE INDEX IX_sesion_personal_cuenta ON kfc.sesion_personal(cuenta);
END;
COMMIT;
GO
