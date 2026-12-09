-- SOLO LECTURA. Ejecutar por separado conectado directamente a cada base.
-- No devuelve nombres de clientes, claves, cuentas ni identificadores de pedido.
SET NOCOUNT ON;
SELECT DB_NAME() AS base_actual, SYSDATETIMEOFFSET() AS reloj_servidor,
       SYSUTCDATETIME() AS reloj_utc,
       SWITCHOFFSET(SYSDATETIMEOFFSET(),'-05:00') AS reloj_continental,
       SWITCHOFFSET(SYSDATETIMEOFFSET(),'-06:00') AS reloj_galapagos;

-- Tipos de fecha y valores predeterminados, incluida la precision.
SELECT o.name AS objeto,c.name AS columna,TYPE_NAME(c.user_type_id) AS tipo,
       c.scale AS precision_fraccionaria,d.definition AS valor_predeterminado
FROM sys.objects o JOIN sys.schemas s ON s.schema_id=o.schema_id
JOIN sys.columns c ON c.object_id=o.object_id
LEFT JOIN sys.default_constraints d ON d.object_id=c.default_object_id
WHERE s.name='kfc' AND o.type IN ('U','V')
  AND TYPE_NAME(c.user_type_id) IN ('date','datetime','datetime2','datetimeoffset','smalldatetime')
ORDER BY o.name,c.column_id;

-- Procedimientos visibles que generan fechas o contienen el offset continental fijo.
SELECT o.name AS procedimiento,
       CASE WHEN m.definition LIKE '%SYSDATETIMEOFFSET%' THEN 1 ELSE 0 END AS usa_reloj_con_offset,
       CASE WHEN m.definition LIKE '%SYSUTCDATETIME%' THEN 1 ELSE 0 END AS usa_reloj_utc,
       CASE WHEN m.definition LIKE '%-05:00%' THEN 1 ELSE 0 END AS usa_offset_fijo
FROM sys.sql_modules m JOIN sys.objects o ON o.object_id=m.object_id
JOIN sys.schemas s ON s.schema_id=o.schema_id
WHERE s.name='kfc' AND (m.definition LIKE '%SYSDATETIMEOFFSET%'
  OR m.definition LIKE '%SYSUTCDATETIME%' OR m.definition LIKE '%-05:00%')
ORDER BY o.name;

-- Conteo de pedidos cuyo dia guardado difiere del dia de cada zona.
-- No demuestra que el instante original sea correcto o incorrecto.
SELECT COUNT_BIG(*) AS pedidos,
  COALESCE(SUM(CONVERT(bigint,CASE WHEN CONVERT(date,creado)<>CONVERT(date,SWITCHOFFSET(creado,'-05:00')) THEN 1 ELSE 0 END)),0) AS dia_distinto_continental,
  COALESCE(SUM(CONVERT(bigint,CASE WHEN CONVERT(date,creado)<>CONVERT(date,SWITCHOFFSET(creado,'-06:00')) THEN 1 ELSE 0 END)),0) AS dia_distinto_galapagos
FROM kfc.pedido;

-- Instante sintetico: continental ya cambio de dia; Galapagos todavia no.
DECLARE @instante datetimeoffset(0)='2026-12-09T05:30:00+00:00';
SELECT @instante AS instante_utc,
       SWITCHOFFSET(@instante,'-05:00') AS continental,
       SWITCHOFFSET(@instante,'-06:00') AS galapagos,
       CONVERT(date,SWITCHOFFSET(@instante,'-05:00')) AS dia_continental,
       CONVERT(date,SWITCHOFFSET(@instante,'-06:00')) AS dia_galapagos;
