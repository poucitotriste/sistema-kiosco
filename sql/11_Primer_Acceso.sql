USE [KFC_Local];
GO
IF OBJECT_ID(N'kfc.cuenta_personal', N'U') IS NULL
    THROW 51710, N'Ejecute primero sql/10_Personal.sql.', 1;
IF COL_LENGTH('kfc.cuenta_personal', 'actualizacion_pendiente') IS NULL
    ALTER TABLE kfc.cuenta_personal ADD actualizacion_pendiente bit NOT NULL
        CONSTRAINT DF_cuenta_personal_actualizacion DEFAULT (0) WITH VALUES;
GO
