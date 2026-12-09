-- SOLO LECTURA. Ejecutar por separado en cada una de las tres bases.
-- Cuatro instantes alrededor de la medianoche continental del 8 de diciembre.
-- Debe haber 4 filas correctas y el filtro debe incluir solo las dos centrales.
DECLARE @dia date='2026-12-08';
DECLARE @inicio datetimeoffset(0)=TODATETIMEOFFSET(CONVERT(datetime2(0),@dia),'-05:00');
DECLARE @fin datetimeoffset(0)=TODATETIMEOFFSET(DATEADD(day,1,CONVERT(datetime2(0),@dia)),'-05:00');
WITH instantes AS (
  SELECT * FROM (VALUES
    (CONVERT(datetimeoffset(0),'2026-12-08T04:59:59+00:00'),0),
    (CONVERT(datetimeoffset(0),'2026-12-08T05:00:00+00:00'),1),
    (CONVERT(datetimeoffset(0),'2026-12-09T04:59:59+00:00'),1),
    (CONVERT(datetimeoffset(0),'2026-12-09T05:00:00+00:00'),0)
  ) AS v(instante,esperado)
)
SELECT DB_NAME() AS base_actual,instante,SWITCHOFFSET(instante,'-05:00') AS hora_continental,
       esperado,CASE WHEN instante>=@inicio AND instante<@fin THEN 1 ELSE 0 END AS incluido,
       CASE WHEN esperado=CASE WHEN instante>=@inicio AND instante<@fin THEN 1 ELSE 0 END
            THEN 'OK' ELSE 'ERROR' END AS resultado
FROM instantes ORDER BY instante;

-- Contrasta el intervalo del panel con la fecha continental en datos existentes.
-- Una coincidencia confirma esta fecha de prueba, no todas las fechas historicas.
SELECT COALESCE(SUM(CONVERT(bigint,CASE WHEN creado>=@inicio AND creado<@fin THEN 1 ELSE 0 END)),0) AS pedidos_en_intervalo,
  COALESCE(SUM(CONVERT(bigint,CASE WHEN CONVERT(date,SWITCHOFFSET(creado,'-05:00'))=@dia THEN 1 ELSE 0 END)),0) AS de_ese_dia_continental,
  COALESCE(SUM(CONVERT(bigint,CASE
    WHEN creado>=@inicio AND creado<@fin AND CONVERT(date,SWITCHOFFSET(creado,'-05:00'))<>@dia THEN 1
    WHEN NOT (creado>=@inicio AND creado<@fin) AND CONVERT(date,SWITCHOFFSET(creado,'-05:00'))=@dia THEN 1
    ELSE 0 END)),0) AS diferencias
FROM kfc.pedido;
