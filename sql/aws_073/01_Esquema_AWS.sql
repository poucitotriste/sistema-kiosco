-- Amazon RDS SQL Server 2022 Express: instalacion inicial en KFC_AWS vacia.
-- Ejecutar el archivo completo en una sola ventana de SSMS. No es una migracion.
-- Los lotes se ejecutan dentro de una transaccion: ante error se revierte y se omiten los siguientes.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
IF DB_NAME() <> N'KFC_AWS' OR (CONVERT(int, SERVERPROPERTY('EngineEdition')) <> 4 OR CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) <> 16)
    THROW 51000, 'Seleccione KFC_AWS en SQL Server 2022 Express.', 1;
IF SCHEMA_ID(N'kfc') IS NOT NULL
    THROW 51001, 'Ya existe el esquema kfc: instalacion detenida.', 1;
IF (SELECT compatibility_level FROM sys.databases WHERE name=DB_NAME()) < 130
    THROW 51002, 'OPENJSON requiere nivel de compatibilidad 130 o superior.', 1;
BEGIN TRANSACTION;
EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=1;
GO
-- Lote 1
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE SCHEMA [kfc];');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 2
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[detalle_extra](
	[detalle] [uniqueidentifier] NOT NULL,
	[sku] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[extra] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[unidades_por_producto] [int] NOT NULL,
	[pvp_unitario] [decimal](12, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[detalle] ASC,
	[extra] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 3
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[detalle](
	[id] [uniqueidentifier] NOT NULL,
	[pedido] [uniqueidentifier] NOT NULL,
	[sku] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[cantidad] [int] NOT NULL,
	[pvp_unitario] [decimal](12, 2) NOT NULL,
	[iva_pct] [decimal](5, 2) NOT NULL,
	[descuento] [decimal](12, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[id] ASC,
	[sku] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 4
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE VIEW kfc.v_linea AS
 SELECT v.*, bruto-descuento AS total_linea,
 round((bruto-descuento)/(1+iva_pct/100.00),2) AS base,
 bruto-descuento-round((bruto-descuento)/(1+iva_pct/100.00),2) AS iva
 FROM (SELECT d.*, CAST(coalesce(e.adicional,0) AS decimal(15,2)) AS extra_por_unidad,
    d.cantidad*(d.pvp_unitario+CAST(coalesce(e.adicional,0) AS decimal(15,2))) AS bruto
 FROM kfc.detalle d OUTER APPLY
 (SELECT sum(x.unidades_por_producto*x.pvp_unitario) adicional FROM kfc.detalle_extra x WHERE x.detalle=d.id) e) v;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 5
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[pedido](
	[id] [uniqueidentifier] NOT NULL,
	[sucursal] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[kiosco] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[creado] [datetimeoffset](0) NOT NULL,
	[modalidad] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[estado] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[cliente] [varchar](13) COLLATE Modern_Spanish_CI_AS NULL,
	[donacion] [decimal](12, 2) NOT NULL,
	[socio] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[puntos_ofrecidos] [int] NULL,
	[puntos_acreditados] [int] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[id] ASC,
	[sucursal] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 6
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE VIEW kfc.v_total AS
 SELECT p.id AS pedido, coalesce(sum(d.cantidad),0) AS unidades,
 coalesce(sum(d.base),0) AS subtotal, coalesce(sum(d.descuento),0) AS descuento,
 coalesce(sum(d.iva),0) AS iva, coalesce(sum(d.total_linea),0) AS total_productos,
 p.donacion, coalesce(sum(d.total_linea),0)+p.donacion AS total_cobrado
 FROM kfc.pedido p LEFT JOIN kfc.v_linea d ON d.pedido=p.id GROUP BY p.id,p.donacion;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 7
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[categoria](
	[codigo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[imagen] [varchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[orden] [int] NOT NULL,
	[activa] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[orden] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[nombre] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 8
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[producto](
	[sku] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[descripcion] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[imagen] [varchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[alt_imagen] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[activo] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[sku] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 9
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[categoria_producto](
	[categoria] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[sku] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[posicion] [int] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[categoria] ASC,
	[sku] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[categoria] ASC,
	[posicion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 10
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[oferta](
	[sucursal] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[sku] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[pvp] [decimal](12, 2) NOT NULL,
	[iva_pct] [decimal](5, 2) NOT NULL,
	[disponible] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[sucursal] ASC,
	[sku] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 11
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE VIEW kfc.v_menu AS
 SELECT o.sucursal,c.codigo AS categoria,c.nombre AS nombre_categoria,c.imagen AS imagen_categoria,
 c.orden,cp.posicion,p.sku,p.nombre,p.descripcion,p.imagen,p.alt_imagen,o.pvp,o.iva_pct
 FROM kfc.oferta o JOIN kfc.producto p ON p.sku=o.sku JOIN kfc.categoria_producto cp ON cp.sku=p.sku
 JOIN kfc.categoria c ON c.codigo=cp.categoria WHERE o.disponible=1 AND p.activo=1 AND c.activa=1;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 12
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[pago](
	[id] [uniqueidentifier] NOT NULL,
	[solicitud] [uniqueidentifier] NOT NULL,
	[pedido] [uniqueidentifier] NOT NULL,
	[metodo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[estado] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[monto] [decimal](12, 2) NOT NULL,
	[fecha] [datetimeoffset](0) NOT NULL,
	[referencia] [varchar](64) COLLATE Modern_Spanish_CI_AS NULL,
	[proveedor] [varchar](64) COLLATE Modern_Spanish_CI_AS NULL,
	[terminal] [varchar](64) COLLATE Modern_Spanish_CI_AS NULL,
	[lote] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[comercio] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[canal] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[marca] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[tipo_tarjeta] [varchar](30) COLLATE Modern_Spanish_CI_AS NULL,
	[ultimos4] [varchar](4) COLLATE Modern_Spanish_CI_AS NULL,
PRIMARY KEY CLUSTERED 
(
	[id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[solicitud] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 13
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[ticket](
	[pedido] [uniqueidentifier] NOT NULL,
	[sucursal] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[dia] [date] NOT NULL,
	[turno] [int] NOT NULL,
	[codigo_retiro]  AS (CONVERT([varchar](10),[turno])+''K'') PERSISTED,
	[token_qr] [uniqueidentifier] NOT NULL,
	[emitido] [datetimeoffset](0) NOT NULL,
	[version_app] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
PRIMARY KEY CLUSTERED 
(
	[pedido] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[token_qr] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[sucursal] ASC,
	[dia] ASC,
	[turno] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 14
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[factura](
	[id] [uniqueidentifier] NOT NULL,
	[pedido] [uniqueidentifier] NOT NULL,
	[establecimiento] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[punto_emision] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[secuencial] [int] NOT NULL,
	[numero]  AS (((([establecimiento]+''-'')+[punto_emision])+''-'')+right(''000000000''+CONVERT([varchar](9),[secuencial]),(9))) PERSISTED,
	[transaccion_pos] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[referencia_interna] [varchar](64) COLLATE Modern_Spanish_CI_AS NULL,
	[fecha] [datetimeoffset](0) NOT NULL,
	[ambiente] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[tipo_emision] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[resolucion_especial] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[resolucion_gran_contribuyente] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[clave_acceso] [varchar](49) COLLATE Modern_Spanish_CI_AS NULL,
	[emisor_ruc] [varchar](13) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[emisor_nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[matriz] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[direccion_sucursal] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[obligado_contabilidad] [bit] NOT NULL,
	[tipo_cliente] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[documento] [varchar](13) COLLATE Modern_Spanish_CI_AS NULL,
	[nombre_cliente] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[direccion_cliente] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[telefono_cliente] [varchar](16) COLLATE Modern_Spanish_CI_AS NULL,
	[email_cliente] [nvarchar](150) COLLATE Modern_Spanish_CI_AS NULL,
	[subtotal] [decimal](12, 2) NOT NULL,
	[descuento] [decimal](12, 2) NOT NULL,
	[iva] [decimal](12, 2) NOT NULL,
	[total_productos] [decimal](12, 2) NOT NULL,
	[donacion] [decimal](12, 2) NOT NULL,
	[total_cobrado] [decimal](12, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[transaccion_pos] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[pedido] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[numero] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 15
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[sucursal](
	[codigo] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nodo] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[unica] [bit] NOT NULL,
	[ruc] [varchar](13) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[provincia] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[ciudad] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[direccion] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[establecimiento] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[moneda] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[nodo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[unica] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 16
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE VIEW kfc.v_ventas_admin AS
 SELECT s.nodo,p.sucursal,p.kiosco,p.id AS pedido,p.creado,p.modalidad,p.estado,t.codigo_retiro,t.emitido AS fecha_ticket,
 a.metodo,a.referencia AS referencia_pago,a.fecha AS fecha_pago,f.numero AS factura,f.fecha AS fecha_factura,
 v.subtotal,v.descuento,v.iva,v.donacion,v.total_cobrado
 FROM kfc.pedido p JOIN kfc.sucursal s ON s.codigo=p.sucursal JOIN kfc.v_total v ON v.pedido=p.id
 LEFT JOIN kfc.ticket t ON t.pedido=p.id LEFT JOIN kfc.factura f ON f.pedido=p.id
 LEFT JOIN kfc.pago a ON a.pedido=p.id AND a.estado=''APROBADO'';');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 17
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE VIEW kfc.v_detalle_factura AS
 SELECT f.numero,f.id AS factura,d.pedido,d.id AS linea,d.sku,d.nombre,d.cantidad,
 d.pvp_unitario,d.extra_por_unidad,round((d.pvp_unitario+d.extra_por_unidad)/(1+d.iva_pct/100.00),4) AS precio_unitario_sin_iva,
 d.descuento AS descuento_con_iva,d.iva_pct,d.base,d.iva,d.total_linea
 FROM kfc.factura f JOIN kfc.v_linea d ON d.pedido=f.pedido;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 18
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE VIEW kfc.v_voucher AS
 SELECT p.sucursal,p.kiosco,a.pedido,a.id AS pago,a.metodo,a.proveedor,a.referencia,a.terminal,a.lote,
 a.comercio,a.canal,a.marca,a.tipo_tarjeta,a.ultimos4,a.fecha,v.subtotal,v.iva,v.donacion,a.monto
 FROM kfc.pago a JOIN kfc.pedido p ON p.id=a.pedido JOIN kfc.v_total v ON v.pedido=p.id WHERE a.estado=''APROBADO'';');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 19
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[cliente](
	[documento] [varchar](13) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[tipo] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[direccion] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[telefono] [varchar](16) COLLATE Modern_Spanish_CI_AS NULL,
	[email] [nvarchar](150) COLLATE Modern_Spanish_CI_AS NULL,
PRIMARY KEY CLUSTERED 
(
	[documento] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 20
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[grupo_extra](
	[codigo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 21
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[metodo_pago](
	[codigo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[activo] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 22
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[empresa](
	[ruc] [varchar](13) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[razon_social] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[direccion_matriz] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[obligado_contabilidad] [bit] NOT NULL,
	[resolucion_especial] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[resolucion_gran_contribuyente] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
PRIMARY KEY CLUSTERED 
(
	[ruc] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 23
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[extra](
	[codigo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[grupo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[pvp_adicional] [decimal](12, 2) NOT NULL,
	[activo] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 24
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[producto_extra](
	[sku] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[extra] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[sku] ASC,
	[extra] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 25
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[cuenta_personal](
	[id] [uniqueidentifier] NOT NULL,
	[usuario] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[sucursal] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[rol] [varchar](30) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[clave_hash] [varchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[activa] [bit] NOT NULL,
	[intentos] [int] NOT NULL,
	[bloqueada_hasta] [datetime2](7) NULL,
	[creada] [datetime2](7) NOT NULL,
	[actualizacion_pendiente] [bit] NOT NULL,
 CONSTRAINT [PK_cuenta_personal] PRIMARY KEY CLUSTERED 
(
	[id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
 CONSTRAINT [UQ_cuenta_personal_usuario] UNIQUE NONCLUSTERED 
(
	[usuario] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 26
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[contador_turno](
	[sucursal] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[dia] [date] NOT NULL,
	[ultimo] [int] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[sucursal] ASC,
	[dia] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 27
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[kiosco](
	[codigo] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[sucursal] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[punto_emision] [varchar](3) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[terminal_pago] [varchar](64) COLLATE Modern_Spanish_CI_AS NULL,
	[comercio_pago] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[version_app] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[activo] [bit] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[sucursal] ASC,
	[codigo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF),
UNIQUE NONCLUSTERED 
(
	[sucursal] ASC,
	[punto_emision] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 28
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[sesion_personal](
	[token_hash] [binary](32) NOT NULL,
	[cuenta] [uniqueidentifier] NOT NULL,
	[expira] [datetime2](7) NOT NULL,
	[creada] [datetime2](7) NOT NULL,
 CONSTRAINT [PK_sesion_personal] PRIMARY KEY CLUSTERED 
(
	[token_hash] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 29
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[contador_factura](
	[kiosco] [varchar](64) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[ultimo] [int] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[kiosco] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 30
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[receptor_pedido](
	[pedido] [uniqueidentifier] NOT NULL,
	[documento] [varchar](13) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[tipo] [varchar](16) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[nombre] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NOT NULL,
	[direccion] [nvarchar](255) COLLATE Modern_Spanish_CI_AS NULL,
	[telefono] [varchar](16) COLLATE Modern_Spanish_CI_AS NULL,
	[email] [nvarchar](150) COLLATE Modern_Spanish_CI_AS NULL,
PRIMARY KEY CLUSTERED 
(
	[pedido] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 31
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE TABLE [kfc].[acceso_pedido](
	[pedido] [uniqueidentifier] NOT NULL,
	[token_hash] [binary](32) NOT NULL,
 CONSTRAINT [PK_acceso_pedido] PRIMARY KEY CLUSTERED 
(
	[pedido] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)
)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 32
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE UNIQUE NONCLUSTERED INDEX [kiosco_terminal] ON [kfc].[kiosco]
(
	[terminal_pago] ASC
)
WHERE ([terminal_pago] IS NOT NULL)
WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 33
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE NONCLUSTERED INDEX [IX_sesion_personal_cuenta] ON [kfc].[sesion_personal]
(
	[cuenta] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 34
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE NONCLUSTERED INDEX [IX_pedido_sucursal_creado] ON [kfc].[pedido]
(
	[sucursal] ASC,
	[creado] DESC
)
INCLUDE([estado],[kiosco]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 35
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE NONCLUSTERED INDEX [pedido_sucursal_fecha] ON [kfc].[pedido]
(
	[sucursal] ASC,
	[creado] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 36
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE NONCLUSTERED INDEX [pago_pedido_fecha] ON [kfc].[pago]
(
	[pedido] ASC,
	[fecha] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 37
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE UNIQUE NONCLUSTERED INDEX [pago_referencia] ON [kfc].[pago]
(
	[metodo] ASC,
	[proveedor] ASC,
	[terminal] ASC,
	[referencia] ASC
)
WHERE ([estado]=''APROBADO'' AND [referencia] IS NOT NULL)
WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 38
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE UNIQUE NONCLUSTERED INDEX [pago_un_aprobado] ON [kfc].[pago]
(
	[pedido] ASC
)
WHERE ([estado]=''APROBADO'')
WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 39
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE NONCLUSTERED INDEX [detalle_pedido] ON [kfc].[detalle]
(
	[pedido] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 40
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE UNIQUE NONCLUSTERED INDEX [factura_clave] ON [kfc].[factura]
(
	[clave_acceso] ASC
)
WHERE ([clave_acceso] IS NOT NULL)
WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 41
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE NONCLUSTERED INDEX [factura_fecha] ON [kfc].[factura]
(
	[fecha] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 42
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE UNIQUE NONCLUSTERED INDEX [factura_referencia] ON [kfc].[factura]
(
	[referencia_interna] ASC
)
WHERE ([referencia_interna] IS NOT NULL)
WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF)');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 43
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[categoria] ADD  DEFAULT ((1)) FOR [activa]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 44
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[producto] ADD  DEFAULT ((1)) FOR [activo]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 45
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[metodo_pago] ADD  DEFAULT ((1)) FOR [activo]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 46
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal] ADD  DEFAULT ((1)) FOR [unica]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 47
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal] ADD  DEFAULT (''USD'') FOR [moneda]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 48
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[extra] ADD  DEFAULT ((1)) FOR [activo]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 49
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] ADD  DEFAULT (newid()) FOR [id]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 50
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] ADD  CONSTRAINT [DF_cuenta_personal_activa]  DEFAULT ((1)) FOR [activa]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 51
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] ADD  CONSTRAINT [DF_cuenta_personal_intentos]  DEFAULT ((0)) FOR [intentos]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 52
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] ADD  CONSTRAINT [DF_cuenta_personal_creada]  DEFAULT (sysutcdatetime()) FOR [creada]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 53
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] ADD  CONSTRAINT [DF_cuenta_personal_actualizacion]  DEFAULT ((0)) FOR [actualizacion_pendiente]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 54
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[oferta] ADD  DEFAULT ((1)) FOR [disponible]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 55
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[kiosco] ADD  DEFAULT ((1)) FOR [activo]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 56
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sesion_personal] ADD  CONSTRAINT [DF_sesion_personal_creada]  DEFAULT (sysutcdatetime()) FOR [creada]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 57
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido] ADD  DEFAULT (newid()) FOR [id]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 58
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido] ADD  DEFAULT (sysdatetimeoffset()) FOR [creado]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 59
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido] ADD  DEFAULT (''ABIERTO'') FOR [estado]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 60
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido] ADD  DEFAULT ((0)) FOR [donacion]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 61
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido] ADD  DEFAULT ((0)) FOR [puntos_acreditados]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 62
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago] ADD  DEFAULT (newid()) FOR [id]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 63
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago] ADD  DEFAULT (''KIOSCO'') FOR [canal]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 64
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle] ADD  DEFAULT (newid()) FOR [id]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 65
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle] ADD  DEFAULT ((0)) FOR [descuento]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 66
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[ticket] ADD  DEFAULT (newid()) FOR [token_qr]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 67
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura] ADD  DEFAULT (newid()) FOR [id]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 68
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura] ADD  DEFAULT (''SIMULACION'') FOR [ambiente]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 69
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura] ADD  DEFAULT (''NORMAL'') FOR [tipo_emision]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 70
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal]  WITH CHECK ADD FOREIGN KEY([ruc])
REFERENCES [kfc].[empresa] ([ruc])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 71
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[extra]  WITH CHECK ADD FOREIGN KEY([grupo])
REFERENCES [kfc].[grupo_extra] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 72
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[categoria_producto]  WITH CHECK ADD FOREIGN KEY([categoria])
REFERENCES [kfc].[categoria] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 73
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[categoria_producto]  WITH CHECK ADD FOREIGN KEY([sku])
REFERENCES [kfc].[producto] ([sku])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 74
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[producto_extra]  WITH CHECK ADD FOREIGN KEY([extra])
REFERENCES [kfc].[extra] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 75
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[producto_extra]  WITH CHECK ADD FOREIGN KEY([sku])
REFERENCES [kfc].[producto] ([sku])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 76
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal]  WITH CHECK ADD  CONSTRAINT [FK_cuenta_personal_sucursal] FOREIGN KEY([sucursal])
REFERENCES [kfc].[sucursal] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 77
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] CHECK CONSTRAINT [FK_cuenta_personal_sucursal]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 78
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[contador_turno]  WITH CHECK ADD FOREIGN KEY([sucursal])
REFERENCES [kfc].[sucursal] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 79
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[oferta]  WITH CHECK ADD FOREIGN KEY([sku])
REFERENCES [kfc].[producto] ([sku])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 80
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[oferta]  WITH CHECK ADD FOREIGN KEY([sucursal])
REFERENCES [kfc].[sucursal] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 81
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[kiosco]  WITH CHECK ADD FOREIGN KEY([sucursal])
REFERENCES [kfc].[sucursal] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 82
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sesion_personal]  WITH CHECK ADD  CONSTRAINT [FK_sesion_personal_cuenta] FOREIGN KEY([cuenta])
REFERENCES [kfc].[cuenta_personal] ([id])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 83
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sesion_personal] CHECK CONSTRAINT [FK_sesion_personal_cuenta]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 84
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[contador_factura]  WITH CHECK ADD FOREIGN KEY([kiosco])
REFERENCES [kfc].[kiosco] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 85
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD FOREIGN KEY([sucursal], [kiosco])
REFERENCES [kfc].[kiosco] ([sucursal], [codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 86
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD FOREIGN KEY([cliente])
REFERENCES [kfc].[cliente] ([documento])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 87
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD FOREIGN KEY([metodo])
REFERENCES [kfc].[metodo_pago] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 88
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD FOREIGN KEY([pedido])
REFERENCES [kfc].[pedido] ([id])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 89
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle]  WITH CHECK ADD FOREIGN KEY([pedido])
REFERENCES [kfc].[pedido] ([id])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 90
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle]  WITH CHECK ADD FOREIGN KEY([sku])
REFERENCES [kfc].[producto] ([sku])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 91
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[ticket]  WITH CHECK ADD FOREIGN KEY([pedido], [sucursal])
REFERENCES [kfc].[pedido] ([id], [sucursal])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 92
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[ticket]  WITH CHECK ADD FOREIGN KEY([pedido])
REFERENCES [kfc].[pedido] ([id])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 93
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[ticket]  WITH CHECK ADD FOREIGN KEY([sucursal])
REFERENCES [kfc].[sucursal] ([codigo])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 94
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[receptor_pedido]  WITH CHECK ADD FOREIGN KEY([documento])
REFERENCES [kfc].[cliente] ([documento])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 95
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[receptor_pedido]  WITH CHECK ADD FOREIGN KEY([pedido])
REFERENCES [kfc].[pedido] ([id])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 96
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[acceso_pedido]  WITH CHECK ADD  CONSTRAINT [FK_acceso_pedido_pedido] FOREIGN KEY([pedido])
REFERENCES [kfc].[pedido] ([id])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 97
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[acceso_pedido] CHECK CONSTRAINT [FK_acceso_pedido_pedido]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 98
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD FOREIGN KEY([pedido])
REFERENCES [kfc].[ticket] ([pedido])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 99
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle_extra]  WITH CHECK ADD FOREIGN KEY([detalle], [sku])
REFERENCES [kfc].[detalle] ([id], [sku])
ON DELETE CASCADE');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 100
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle_extra]  WITH CHECK ADD FOREIGN KEY([sku], [extra])
REFERENCES [kfc].[producto_extra] ([sku], [extra])');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 101
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[categoria]  WITH CHECK ADD CHECK  ((len(Trim([nombre]))>(0) AND [imagen] like ''menu/%'' AND NOT [imagen] like ''%..%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 102
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[categoria]  WITH CHECK ADD CHECK  (([orden]>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 103
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cliente]  WITH CHECK ADD CHECK  ((NOT [documento] like ''%[^0-9]%'' AND len(Trim([nombre]))>(0) AND ([email] IS NULL OR [email] like ''%_@_%._%'' AND NOT [email] like ''% %'') AND ([telefono] IS NULL OR len([telefono])>=(7) AND len([telefono])<=(16) AND NOT replace([telefono],''+'','''') like ''%[^0-9]%'' AND NOT [telefono] like ''%_+%'')))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 104
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cliente]  WITH CHECK ADD CHECK  (([tipo]=''CEDULA'' AND len([documento])=(10) OR [tipo]=''RUC'' AND len([documento])=(13)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 105
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cliente]  WITH CHECK ADD CHECK  (([tipo]=''RUC'' OR [tipo]=''CEDULA''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 106
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[producto]  WITH CHECK ADD CHECK  ((len(Trim([nombre]))>(0) AND [imagen] like ''menu/%'' AND NOT [imagen] like ''%..%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 107
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[metodo_pago]  WITH CHECK ADD CHECK  (([codigo]=''EFECTIVO'' OR [codigo]=''DEUNA'' OR [codigo]=''TARJETA''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 108
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[empresa]  WITH CHECK ADD CHECK  ((len([ruc])=(13) AND NOT [ruc] like ''%[^0-9]%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 109
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal]  WITH CHECK ADD CHECK  ((len([codigo])=(3) AND NOT [codigo] like ''%[^0-9]%'' AND len([establecimiento])=(3) AND NOT [establecimiento] like ''%[^0-9]%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 110
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal]  WITH CHECK ADD CHECK  (([moneda]=''USD''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 111
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal]  WITH CHECK ADD CHECK  (([nodo]=''AZURE'' OR [nodo]=''AWS'' OR [nodo]=''LOCAL''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 112
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[sucursal]  WITH CHECK ADD CHECK  (([unica]=(1)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 113
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[extra]  WITH CHECK ADD CHECK  (([pvp_adicional]>=(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 114
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[categoria_producto]  WITH CHECK ADD CHECK  (([posicion]>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 115
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal]  WITH CHECK ADD  CONSTRAINT [CK_cuenta_personal_rol] CHECK  (([rol]=''EMPLEADO'' OR [rol]=''ADMINISTRADOR''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 116
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[cuenta_personal] CHECK CONSTRAINT [CK_cuenta_personal_rol]');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 117
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[contador_turno]  WITH CHECK ADD CHECK  (([ultimo]>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 118
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[oferta]  WITH CHECK ADD CHECK  (([iva_pct]>=(0) AND [iva_pct]<=(100)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 119
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[oferta]  WITH CHECK ADD CHECK  (([pvp]>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 120
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[kiosco]  WITH CHECK ADD CHECK  ((len([punto_emision])=(3) AND NOT [punto_emision] like ''%[^0-9]%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 121
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[contador_factura]  WITH CHECK ADD CHECK  (([ultimo]>=(1) AND [ultimo]<=(999999999)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 122
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD CHECK  (([puntos_acreditados]=(0) OR [socio] IS NOT NULL AND [puntos_ofrecidos] IS NOT NULL AND [puntos_acreditados]<=[puntos_ofrecidos]))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 123
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD CHECK  (([donacion]>=(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 124
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD CHECK  (([estado]=''CANCELADO'' OR [estado]=''ENTREGADO'' OR [estado]=''PAGADO'' OR [estado]=''EN_COBRO'' OR [estado]=''ABIERTO''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 125
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD CHECK  (([modalidad]=''LLEVAR'' OR [modalidad]=''LOCAL''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 126
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD CHECK  (([puntos_acreditados]>=(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 127
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pedido]  WITH CHECK ADD CHECK  (([puntos_ofrecidos]>=(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 128
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([estado]<>''APROBADO'' OR [metodo]=''EFECTIVO'' OR [referencia] IS NOT NULL))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 129
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([metodo]=''TARJETA'' OR [marca] IS NULL AND [tipo_tarjeta] IS NULL AND [ultimos4] IS NULL))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 130
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([canal]=''CAJA'' OR [canal]=''KIOSCO''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 131
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([estado]=''RECHAZADO'' OR [estado]=''APROBADO''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 132
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([monto]>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 133
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([referencia] IS NULL OR len(Trim([referencia]))>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 134
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  (([tipo_tarjeta]=''CREDITO'' OR [tipo_tarjeta]=''DEBITO''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 135
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[pago]  WITH CHECK ADD CHECK  ((len([ultimos4])=(4) AND NOT [ultimos4] like ''%[^0-9]%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 136
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle]  WITH CHECK ADD CHECK  (([iva_pct]>=(0) AND [iva_pct]<=(100) AND [pvp_unitario]>(0) AND [descuento]>=(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 137
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle]  WITH CHECK ADD CHECK  (([cantidad]>=(1) AND [cantidad]<=(999)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 138
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[ticket]  WITH CHECK ADD CHECK  (([dia]=CONVERT([date],switchoffset([emitido],''-05:00''))))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 139
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[ticket]  WITH CHECK ADD CHECK  (([turno]>(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 140
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[receptor_pedido]  WITH CHECK ADD CHECK  (([tipo]=''RUC'' OR [tipo]=''CEDULA''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 141
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  (([tipo_cliente]=''CONSUMIDOR_FINAL'' AND [documento] IS NULL OR [tipo_cliente]=''CEDULA'' AND len([documento])=(10) AND [documento] IS NOT NULL OR [tipo_cliente]=''RUC'' AND len([documento])=(13) AND [documento] IS NOT NULL))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 142
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  (([total_productos]=([subtotal]+[iva]) AND [total_cobrado]=([total_productos]+[donacion])))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 143
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  (([ambiente]=''SIMULACION''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 144
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  ((len([clave_acceso])=(49) AND NOT [clave_acceso] like ''%[^0-9]%''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 145
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  (([secuencial]>=(1) AND [secuencial]<=(999999999)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 146
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  (([tipo_cliente]=''CONSUMIDOR_FINAL'' OR [tipo_cliente]=''RUC'' OR [tipo_cliente]=''CEDULA''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 147
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[factura]  WITH CHECK ADD CHECK  (([tipo_emision]=''NORMAL''))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 148
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle_extra]  WITH CHECK ADD CHECK  (([pvp_unitario]>=(0)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 149
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'ALTER TABLE [kfc].[detalle_extra]  WITH CHECK ADD CHECK  (([unidades_por_producto]>=(1) AND [unidades_por_producto]<=(99)))');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 150
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.registrar_puntos
 @pedido uniqueidentifier,@ofrecidos int,@socio nvarchar(255)=NULL,@acreditados int=0
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''PAGADO'',''ENTREGADO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 IF @ofrecidos IS NULL OR @ofrecidos<0 THROW 51119,N''Puntos inválidos.'',1;
 IF EXISTS(SELECT 1 FROM kfc.pedido WHERE id=@pedido AND puntos_acreditados>0 AND
 (puntos_acreditados<>@acreditados OR puntos_ofrecidos<>@ofrecidos OR (@socio IS NOT NULL AND socio<>@socio))) THROW 51120,N''Puntos ya acreditados.'',1;
 UPDATE kfc.pedido SET puntos_ofrecidos=@ofrecidos,puntos_acreditados=@acreditados,socio=COALESCE(@socio,socio) WHERE id=@pedido;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 151
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.identificar_socio
 @pedido uniqueidentifier,@socio nvarchar(255)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''ABIERTO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;
 UPDATE kfc.pedido SET socio=@socio WHERE id=@pedido;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 152
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.abrir_pedido
 @kiosco varchar(64), @modalidad varchar(30), @pedido uniqueidentifier OUTPUT,
 @fecha datetimeoffset(0)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;

 SET @pedido=COALESCE(@pedido,NEWID());
 IF EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido)
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM kfc.pedido WHERE id=@pedido AND kiosco=@kiosco AND modalidad=@modalidad)
   THROW 51102,N''El UUID pertenece a otro pedido.'',1;
 END
 ELSE BEGIN
  INSERT kfc.pedido(id,sucursal,kiosco,modalidad,creado)
  SELECT @pedido,sucursal,codigo,@modalidad,COALESCE(@fecha,SYSDATETIMEOFFSET()) FROM kfc.kiosco WHERE codigo=@kiosco AND activo=1;
  IF @@ROWCOUNT<>1 THROW 51103,N''Kiosco inexistente o inactivo.'',1;
 END
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 153
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.emitir_ticket
 @pedido uniqueidentifier,@codigo varchar(16) OUTPUT,@fecha datetimeoffset(0)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''PAGADO'',''ENTREGADO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 SET @codigo=NULL;
 SELECT @codigo=codigo_retiro FROM kfc.ticket WHERE pedido=@pedido;
 IF @codigo IS NULL BEGIN
  SET @fecha=COALESCE(@fecha,SYSDATETIMEOFFSET());
  IF NOT EXISTS(SELECT 1 FROM kfc.pago WHERE pedido=@pedido AND estado=''APROBADO'' AND fecha<=@fecha) THROW 51116,N''Falta un pago previo aprobado.'',1;
  DECLARE @s varchar(3),@dia date=CONVERT(date,SWITCHOFFSET(@fecha,''-05:00'')),@turno int;
  SELECT @s=sucursal FROM kfc.pedido WHERE id=@pedido;
  UPDATE kfc.contador_turno WITH(UPDLOCK,SERIALIZABLE) SET ultimo=ultimo+1 WHERE sucursal=@s AND dia=@dia;
  IF @@ROWCOUNT=0 INSERT kfc.contador_turno(sucursal,dia,ultimo) VALUES(@s,@dia,1);
  SELECT @turno=ultimo FROM kfc.contador_turno WHERE sucursal=@s AND dia=@dia;
  INSERT kfc.ticket(pedido,sucursal,dia,turno,emitido,version_app)
  SELECT @pedido,@s,@dia,@turno,@fecha,k.version_app FROM kfc.pedido h JOIN kfc.kiosco k ON k.codigo=h.kiosco WHERE h.id=@pedido;
  SELECT @codigo=codigo_retiro FROM kfc.ticket WHERE pedido=@pedido;
 END
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 154
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE   PROCEDURE kfc.puntos_simulacion @pedido uniqueidentifier,@kiosco varchar(64),@socio nvarchar(255)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @puntos int;
  SELECT @puntos=puntos_ofrecidos FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND kiosco=@kiosco AND estado=''PAGADO'';
  IF @puntos IS NULL THROW 51503,N''Pedido no disponible para puntos.'',1;
  EXEC kfc.registrar_puntos @pedido,@puntos,@socio,@puntos;
  COMMIT;
  SELECT @puntos AS puntos;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 155
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.cambiar_estado
 @pedido uniqueidentifier,@destino varchar(30)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;

 IF @destino=''CANCELADO'' BEGIN
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''ABIERTO'',''EN_COBRO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 END ELSE IF @destino=''ENTREGADO'' BEGIN
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''PAGADO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 IF NOT EXISTS(SELECT 1 FROM kfc.ticket WHERE pedido=@pedido) THROW 51121,N''Falta el ticket.'',1;
 END ELSE THROW 51122,N''Transición no admitida.'',1;
 UPDATE kfc.pedido SET estado=@destino WHERE id=@pedido;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 156
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE   PROCEDURE kfc.cancelar_kiosco @pedido uniqueidentifier,@kiosco varchar(64)
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @estado varchar(30);
  SELECT @estado=estado FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND kiosco=@kiosco;
  IF @estado IS NULL THROW 51501,N''Pedido no encontrado.'',1;
  IF @estado<>''CANCELADO'' EXEC kfc.cambiar_estado @pedido,''CANCELADO'';
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 157
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.agregar_linea
 @pedido uniqueidentifier, @sku varchar(64), @cantidad int, @linea uniqueidentifier OUTPUT,
 @extras nvarchar(max)=N''{}''
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''ABIERTO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 IF @extras IS NULL OR ISJSON(@extras)<>1 OR LEFT(LTRIM(@extras),1)<>''{'' THROW 51104,N''Extras inválidos.'',1;
 SET @linea=NEWID();
 INSERT kfc.detalle(id,pedido,sku,nombre,cantidad,pvp_unitario,iva_pct)
 SELECT @linea,@pedido,o.sku,p.nombre,@cantidad,o.pvp,o.iva_pct FROM kfc.oferta o JOIN kfc.producto p ON p.sku=o.sku
 JOIN kfc.pedido h ON h.id=@pedido AND h.sucursal=o.sucursal WHERE o.sku=@sku AND o.disponible=1 AND p.activo=1
 AND EXISTS(SELECT 1 FROM kfc.categoria_producto cp JOIN kfc.categoria c ON c.codigo=cp.categoria WHERE cp.sku=o.sku AND c.activa=1);
 IF @@ROWCOUNT<>1 THROW 51105,N''Producto no disponible.'',1;
 IF EXISTS(SELECT 1 FROM OPENJSON(@extras) j WHERE j.type<>2 OR j.value LIKE ''%[^0-9]%'' OR TRY_CONVERT(int,j.value) IS NULL
 OR TRY_CONVERT(int,j.value) NOT BETWEEN 1 AND 99 OR NOT EXISTS(SELECT 1 FROM kfc.producto_extra x JOIN kfc.extra e
 ON e.codigo=x.extra WHERE x.sku=@sku AND e.activo=1 AND x.extra=j.[key] COLLATE Modern_Spanish_CI_AS))
 THROW 51106,N''Extra incompatible o cantidad inválida.'',1;
 INSERT kfc.detalle_extra(detalle,sku,extra,nombre,unidades_por_producto,pvp_unitario)
 SELECT @linea,@sku,e.codigo,e.nombre,CONVERT(int,j.value),e.pvp_adicional FROM OPENJSON(@extras) j JOIN kfc.extra e ON e.codigo=j.[key] COLLATE Modern_Spanish_CI_AS;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 158
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.fijar_descuento
 @pedido uniqueidentifier,@linea uniqueidentifier,@importe decimal(12,2)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''ABIERTO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 IF NOT EXISTS(SELECT 1 FROM kfc.v_linea WHERE id=@linea AND pedido=@pedido AND @importe>=0 AND bruto>@importe)
 THROW 51109,N''Descuento o línea inválida.'',1;
 UPDATE kfc.detalle SET descuento=@importe WHERE id=@linea;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 159
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.editar_cantidad
 @pedido uniqueidentifier,@linea uniqueidentifier,@cantidad int
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''ABIERTO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 IF NOT EXISTS(SELECT 1 FROM kfc.detalle WHERE id=@linea AND pedido=@pedido) THROW 51107,N''Línea ajena o inexistente.'',1;
 IF @cantidad=0 DELETE FROM kfc.detalle WHERE id=@linea;
 ELSE UPDATE kfc.detalle SET cantidad=@cantidad WHERE id=@linea;
 IF EXISTS(SELECT 1 FROM kfc.v_linea WHERE id=@linea AND total_linea<=0) THROW 51108,N''Descuento supera el importe.'',1;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 160
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.registrar_pago
 @pedido uniqueidentifier,@solicitud uniqueidentifier,@metodo varchar(64),@estado varchar(30),@monto decimal(12,2),
 @pago uniqueidentifier OUTPUT,@fecha datetimeoffset(0)=NULL,@referencia varchar(64)=NULL,@proveedor varchar(64)=NULL,
 @terminal varchar(64)=NULL,@lote nvarchar(255)=NULL,@marca nvarchar(255)=NULL,@tipo_tarjeta varchar(30)=NULL,@ultimos4 varchar(4)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''EN_COBRO'',''PAGADO'',''ENTREGADO'',''CANCELADO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 SET @fecha=COALESCE(@fecha,SYSDATETIMEOFFSET());
 SET @pago=NULL;
 SELECT @pago=id FROM kfc.pago WHERE solicitud=@solicitud;
 IF @pago IS NOT NULL BEGIN
  IF EXISTS(SELECT @pedido,@metodo,@estado,@monto,@referencia,@proveedor,@terminal,@lote,@marca,@tipo_tarjeta,@ultimos4
   EXCEPT SELECT pedido,metodo,estado,monto,referencia,proveedor,terminal,lote,marca,tipo_tarjeta,ultimos4 FROM kfc.pago WHERE id=@pago)
   THROW 51113,N''La solicitud ya está asociada a otros datos.'',1;
 END
 ELSE BEGIN
  IF NOT EXISTS(SELECT 1 FROM kfc.pedido h JOIN kfc.v_total v ON v.pedido=h.id
     WHERE h.id=@pedido AND h.estado=''EN_COBRO'' AND v.total_cobrado=@monto AND h.creado<=@fecha)
   THROW 51114,N''Importe, fecha o estado de pago incorrecto.'',1;
  IF NOT EXISTS(SELECT 1 FROM kfc.metodo_pago WHERE codigo=@metodo AND activo=1) THROW 51115,N''Método no disponible.'',1;
  SET @pago=NEWID();
  INSERT kfc.pago(id,solicitud,pedido,metodo,estado,monto,fecha,referencia,proveedor,terminal,lote,marca,tipo_tarjeta,ultimos4,comercio,canal)
  SELECT @pago,@solicitud,@pedido,@metodo,@estado,@monto,@fecha,@referencia,@proveedor,@terminal,@lote,@marca,@tipo_tarjeta,@ultimos4,
  CASE WHEN @metodo=''TARJETA'' THEN k.comercio_pago END,CASE WHEN @metodo=''EFECTIVO'' THEN ''CAJA'' ELSE ''KIOSCO'' END
  FROM kfc.pedido h JOIN kfc.kiosco k ON k.codigo=h.kiosco WHERE h.id=@pedido;
  IF @estado=''APROBADO'' UPDATE kfc.pedido SET estado=''PAGADO'' WHERE id=@pedido;
 END
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 161
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.preparar_cobro
 @pedido uniqueidentifier,@total decimal(12,2) OUTPUT,@donacion decimal(12,2)=0,
 @documento varchar(32)=NULL,@tipo varchar(30)=NULL,@nombre nvarchar(255)=NULL,@direccion nvarchar(255)=NULL,
 @telefono varchar(32)=NULL,@email nvarchar(150)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''ABIERTO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 IF NOT EXISTS(SELECT 1 FROM kfc.detalle WHERE pedido=@pedido) THROW 51110,N''El carrito está vacío.'',1;
 IF @documento IS NULL AND COALESCE(@nombre,@tipo,@direccion,@telefono,@email) IS NOT NULL THROW 51111,N''Consumidor final debe omitir datos personales.'',1;
 IF @documento IS NOT NULL BEGIN
  IF NOT ((DATALENGTH(@documento)=10 AND @tipo=''CEDULA'') OR (DATALENGTH(@documento)=13 AND @tipo=''RUC'')) OR
   @tipo IS NULL OR @documento LIKE ''%[^0-9]%'' OR NULLIF(TRIM(@nombre),'''') IS NULL THROW 51112,N''Documento o nombre inválido.'',1;
  UPDATE kfc.cliente WITH(UPDLOCK,SERIALIZABLE) SET nombre=@nombre,direccion=@direccion,telefono=@telefono,email=@email WHERE documento=@documento;
  IF @@ROWCOUNT=0 INSERT kfc.cliente(documento,tipo,nombre,direccion,telefono,email) VALUES(@documento,@tipo,@nombre,@direccion,@telefono,@email);
  INSERT kfc.receptor_pedido(pedido,documento,tipo,nombre,direccion,telefono,email)
  VALUES(@pedido,@documento,@tipo,@nombre,@direccion,@telefono,@email);
 END
 UPDATE kfc.pedido SET cliente=@documento,donacion=@donacion,estado=''EN_COBRO'' WHERE id=@pedido;
 SELECT @total=total_cobrado FROM kfc.v_total WHERE pedido=@pedido;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 162
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE   PROCEDURE kfc.guardar_carrito
 @pedido uniqueidentifier, @kiosco varchar(64), @modalidad varchar(30), @lista nvarchar(max), @socio nvarchar(255)=NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  EXEC kfc.abrir_pedido @kiosco,@modalidad,@pedido OUTPUT;
  DECLARE @productos TABLE(id int IDENTITY PRIMARY KEY, sku varchar(64), cantidad int, extras nvarchar(max));
  INSERT @productos(sku,cantidad,extras) SELECT sku,cantidad,COALESCE(extras,N''{}'') FROM OPENJSON(@lista)
   WITH(sku varchar(64),cantidad int,extras nvarchar(max) AS JSON);
  IF NOT EXISTS(SELECT 1 FROM @productos) THROW 51402,N''El carrito está vacío.'',1;
  IF EXISTS(SELECT 1 FROM kfc.detalle WHERE pedido=@pedido)
  BEGIN
   DECLARE @solicitadas TABLE(sku varchar(64),cantidad int, firma nvarchar(max));
   DECLARE @guardadas TABLE(sku varchar(64),cantidad int, firma nvarchar(max));
   INSERT @solicitadas
    SELECT p.sku,p.cantidad,COALESCE((SELECT j.[key] AS codigo,CONVERT(int,j.value) AS cantidad
      FROM OPENJSON(p.extras) j ORDER BY j.[key] FOR JSON PATH),N''[]'') FROM @productos p;
   INSERT @guardadas
    SELECT d.sku,d.cantidad,COALESCE((SELECT e.extra AS codigo,e.unidades_por_producto AS cantidad
      FROM kfc.detalle_extra e WHERE e.detalle=d.id ORDER BY e.extra FOR JSON PATH),N''[]'')
    FROM kfc.detalle d WHERE d.pedido=@pedido;
   IF EXISTS(SELECT sku,cantidad,firma,COUNT(*) AS veces FROM @solicitadas GROUP BY sku,cantidad,firma
      EXCEPT SELECT sku,cantidad,firma,COUNT(*) FROM @guardadas GROUP BY sku,cantidad,firma)
    OR EXISTS(SELECT sku,cantidad,firma,COUNT(*) AS veces FROM @guardadas GROUP BY sku,cantidad,firma
      EXCEPT SELECT sku,cantidad,firma,COUNT(*) FROM @solicitadas GROUP BY sku,cantidad,firma)
    THROW 51401,N''El identificador pertenece a otro carrito.'',1;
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
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 163
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE PROCEDURE kfc.emitir_factura
 @pedido uniqueidentifier,@transaccion varchar(64),@numero varchar(24) OUTPUT,@fecha datetimeoffset(0)=NULL,@interna varchar(64)=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND estado IN (''PAGADO'',''ENTREGADO'')) THROW 51101,N''Pedido inexistente o estado incompatible.'',1;

 SET @numero=NULL;
 SELECT @numero=numero FROM kfc.factura WHERE pedido=@pedido;
 IF @numero IS NOT NULL BEGIN
  IF EXISTS(SELECT @transaccion,@interna EXCEPT SELECT transaccion_pos,referencia_interna FROM kfc.factura WHERE pedido=@pedido)
   THROW 51117,N''Factura ya emitida con otras referencias.'',1;
 END
 ELSE BEGIN
  SET @fecha=COALESCE(@fecha,SYSDATETIMEOFFSET());
  IF NOT EXISTS(SELECT 1 FROM kfc.ticket WHERE pedido=@pedido AND emitido<=@fecha) THROW 51118,N''Falta un ticket previo.'',1;
  DECLARE @k varchar(64); SELECT @k=kiosco FROM kfc.pedido WHERE id=@pedido;
  UPDATE kfc.contador_factura WITH(UPDLOCK,SERIALIZABLE) SET ultimo=ultimo+1 WHERE kiosco=@k;
  IF @@ROWCOUNT=0 INSERT kfc.contador_factura(kiosco,ultimo) VALUES(@k,1);
  INSERT kfc.factura(pedido,establecimiento,punto_emision,secuencial,transaccion_pos,referencia_interna,fecha,
   emisor_ruc,emisor_nombre,matriz,direccion_sucursal,obligado_contabilidad,resolucion_especial,resolucion_gran_contribuyente,
   tipo_cliente,documento,nombre_cliente,direccion_cliente,telefono_cliente,email_cliente,subtotal,descuento,iva,total_productos,donacion,total_cobrado)
  SELECT @pedido,s.establecimiento,k.punto_emision,cf.ultimo,@transaccion,@interna,@fecha,e.ruc,e.razon_social,e.direccion_matriz,s.direccion,
   e.obligado_contabilidad,e.resolucion_especial,e.resolucion_gran_contribuyente,COALESCE(r.tipo,''CONSUMIDOR_FINAL''),r.documento,
   COALESCE(r.nombre,N''CONSUMIDOR FINAL''),r.direccion,r.telefono,r.email,v.subtotal,v.descuento,v.iva,v.total_productos,v.donacion,v.total_cobrado
  FROM kfc.kiosco k JOIN kfc.contador_factura cf ON cf.kiosco=k.codigo JOIN kfc.sucursal s ON s.codigo=k.sucursal
  JOIN kfc.empresa e ON e.ruc=s.ruc JOIN kfc.v_total v ON v.pedido=@pedido LEFT JOIN kfc.receptor_pedido r ON r.pedido=@pedido
  WHERE k.codigo=@k;
  SELECT @numero=numero FROM kfc.factura WHERE pedido=@pedido;
 END
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 164
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE   PROCEDURE kfc.consultar_pedido @pedido uniqueidentifier,@kiosco varchar(64)
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM kfc.pedido WHERE id=@pedido AND kiosco=@kiosco) THROW 51501,N''Pedido no encontrado.'',1;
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
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 165
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE   PROCEDURE kfc.pagar_simulacion
 @pedido uniqueidentifier,@kiosco varchar(64),@solicitud uniqueidentifier,@metodo varchar(64),
 @resultado varchar(30),@tipo_tarjeta varchar(30)=NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @estado varchar(30),@importe decimal(12,2),@pago uniqueidentifier,@codigo varchar(16),@numero varchar(24),
   @referencia varchar(64)=''SIM-''+CONVERT(varchar(36),@solicitud),@proveedor varchar(64)=''SIMULADOR'',
   @marca nvarchar(255)=NULL,@ultimos varchar(4)=NULL;
  SELECT @estado=estado FROM kfc.pedido WITH(UPDLOCK,HOLDLOCK) WHERE id=@pedido AND kiosco=@kiosco;
  IF @estado IS NULL THROW 51501,N''Pedido no encontrado.'',1;
  IF @resultado NOT IN (''APROBADO'',''RECHAZADO'') OR @metodo NOT IN (''TARJETA'',''DEUNA'',''EFECTIVO'')
   THROW 51600,N''Pago de simulación inválido.'',1;
  IF @metodo=''TARJETA''
  BEGIN
   IF @tipo_tarjeta IS NULL OR @tipo_tarjeta NOT IN (''DEBITO'',''CREDITO'') THROW 51600,N''Tipo de tarjeta inválido.'',1;
   SET @marca=''PRUEBA''; SET @ultimos=''0000'';
  END
  ELSE SET @tipo_tarjeta=NULL;
  SELECT @importe=total_cobrado FROM kfc.v_total WHERE pedido=@pedido;
  EXEC kfc.registrar_pago @pedido,@solicitud,@metodo,@resultado,@importe,@pago OUTPUT,
   @referencia=@referencia,@proveedor=@proveedor,@marca=@marca,@tipo_tarjeta=@tipo_tarjeta,@ultimos4=@ultimos;
  IF @resultado=''APROBADO''
  BEGIN
   EXEC kfc.emitir_ticket @pedido,@codigo OUTPUT;
   DECLARE @pos varchar(64)=''SIM-''+CONVERT(varchar(36),@pedido);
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
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
-- Lote 166
IF DB_NAME() = N'KFC_AWS' AND CONVERT(int, SERVERPROPERTY('EngineEdition')) = 4 AND CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) = 16
   AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    BEGIN TRY
        EXEC(N'CREATE   PROCEDURE kfc.confirmar_facturacion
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
  IF @estado IS NULL THROW 51501,N''Pedido no encontrado en este kiosco.'',1;

  IF @estado=''EN_COBRO''
  BEGIN
   IF @aporte<>@donacion
    OR (@documento IS NULL AND EXISTS(SELECT 1 FROM kfc.receptor_pedido WHERE pedido=@pedido))
    OR (@documento IS NOT NULL AND EXISTS(
     SELECT @documento,@tipo,@nombre,@direccion,@telefono,@email
     EXCEPT
     SELECT documento,tipo,nombre,direccion,telefono,email FROM kfc.receptor_pedido WHERE pedido=@pedido
    ))
    THROW 51502,N''La facturación ya se confirmó con otros datos.'',1;
  END
  ELSE
  BEGIN
   IF @estado<>''ABIERTO'' THROW 51503,N''El pedido no admite confirmar facturación.'',1;
   EXEC kfc.preparar_cobro @pedido,@total OUTPUT,@donacion,@documento,@tipo,@nombre,@direccion,@telefono,@email;
  END;

  SELECT @total=total_cobrado FROM kfc.v_total WHERE pedido=@pedido;
  COMMIT;
  SELECT @pedido AS id, ''EN_COBRO'' AS estado, @total AS total, @donacion AS donacion,
   COALESCE(@tipo,''CONSUMIDOR_FINAL'') AS tipo_cliente;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH;
END;');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
        THROW;
    END CATCH;
END;
GO
IF DB_NAME() = N'KFC_AWS' AND TRY_CONVERT(int, SESSION_CONTEXT(N'kfc_instalacion_073')) = 1 AND XACT_STATE() = 1
BEGIN
    COMMIT TRANSACTION;
    EXEC sys.sp_set_session_context @key=N'kfc_instalacion_073', @value=NULL;
    PRINT 'Esquema instalado. Revise los mensajes antes de cargar el catalogo.';
END
ELSE PRINT 'Instalacion no completada: revise los errores anteriores.';
GO
