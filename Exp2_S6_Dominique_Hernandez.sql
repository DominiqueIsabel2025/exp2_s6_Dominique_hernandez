

--Caso 1
SELECT 
    p.id_profesional AS "ID",
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS "PROFESIONAL",

    -- Banca
    (SELECT COUNT(*) 
     FROM asesoria a 
     JOIN empresa e ON a.cod_empresa = e.cod_empresa
     WHERE e.cod_sector = 3
       AND a.id_profesional = p.id_profesional) AS "NRO ASESORIA BANCA",

    TO_CHAR(
        (SELECT NVL(SUM(a.honorario),0)
         FROM asesoria a 
         JOIN empresa e ON a.cod_empresa = e.cod_empresa
         WHERE e.cod_sector = 3
           AND a.id_profesional = p.id_profesional),
        'L999G999G999G999'
    ) AS "MONTO_TOTAL_BANCA",

    -- Retail
    (SELECT COUNT(*) 
     FROM asesoria a 
     JOIN empresa e ON a.cod_empresa = e.cod_empresa
     WHERE e.cod_sector = 4
       AND a.id_profesional = p.id_profesional) AS "NRO ASESORIA RETAIL",

    TO_CHAR(
        (SELECT NVL(SUM(a.honorario),0)
         FROM asesoria a 
         JOIN empresa e ON a.cod_empresa = e.cod_empresa
         WHERE e.cod_sector = 4
           AND a.id_profesional = p.id_profesional),
        'L999G999G999G999'
    ) AS "MONTO_TOTAL_RETAIL",

    -- Totales
    (SELECT COUNT(*) 
     FROM asesoria a 
     JOIN empresa e ON a.cod_empresa = e.cod_empresa
     WHERE a.id_profesional = p.id_profesional
       AND e.cod_sector IN (3,4)
    ) AS "TOTAL ASESORIAS",

    TO_CHAR(
        (SELECT NVL(SUM(a.honorario),0)
         FROM asesoria a 
         JOIN empresa e ON a.cod_empresa = e.cod_empresa
         WHERE a.id_profesional = p.id_profesional
           AND e.cod_sector IN (3,4)),
        'L999G999G999G999'
    ) AS "TOTAL HONORARIOS"

FROM profesional p
WHERE 
   p.id_profesional IN (
        SELECT id_profesional FROM (
            SELECT a.id_profesional
            FROM asesoria a 
            JOIN empresa e ON a.cod_empresa = e.cod_empresa
            WHERE e.cod_sector = 3

            UNION ALL

            SELECT a.id_profesional
            FROM asesoria a 
            JOIN empresa e ON a.cod_empresa = e.cod_empresa
            WHERE e.cod_sector = 4
        )
        GROUP BY id_profesional
        HAVING COUNT(*) > 1
   )
ORDER BY p.id_profesional;

*******************************************
--Caso 2
CREATE TABLE REPORTE_MES AS
SELECT
    p.id_profesional       AS id,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS profesional,
    pr.nombre_profesion    AS profesion,
    c.nom_comuna           AS comuna,
    COUNT(*)               AS nro_asesorias,
    ROUND(SUM(a.honorario)) AS monto_total,
    ROUND(AVG(a.honorario)) AS honorario_prom,
    ROUND(MIN(a.honorario)) AS honorario_min,
    ROUND(MAX(a.honorario)) AS honorario_max
FROM asesoria a
JOIN profesional p ON a.id_profesional = p.id_profesional
JOIN profesion pr ON p.cod_profesion = pr.cod_profesion
LEFT JOIN comuna c ON p.cod_comuna = c.cod_comuna
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 4
  AND EXTRACT(YEAR FROM a.fin_asesoria) = (EXTRACT(YEAR FROM SYSDATE) - 1)
GROUP BY 
    p.id_profesional,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre,
    pr.nombre_profesion,
    c.nom_comuna
ORDER BY p.id_profesional;

Select *
From REPORTE_MES;

--Caso 3

SELECT 
    ROUND(SUM(a.honorario)) AS "HONORARIO", 
    p.id_profesional AS "ID_PROFESIONAL",
    p.numrun_prof AS "NUMRUN_PROF",
    p.sueldo AS "SUELDO" 
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
-- Filtrado Paramétrico: Marzo del Año Anterior
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 3 
  AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional;

UPDATE profesional p
SET sueldo = ROUND( -- Redondeo
    CASE 
        -- 15% de aumento si Honorario Total es >= 1.000.000
        WHEN (
            SELECT SUM(a.honorario) 
            FROM asesoria a
            WHERE a.id_profesional = p.id_profesional
              AND EXTRACT(MONTH FROM a.fin_asesoria) = 3 
              AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
        ) >= 1000000 
        THEN p.sueldo * 1.15  
        
        -- 10% de aumento si Honorario Total es < 1.000.000
        ELSE p.sueldo * 1.10   
    END
)
-- Restricción: Solo afecta a profesionales que califican
WHERE EXISTS (
    SELECT 1
    FROM asesoria a
    WHERE a.id_profesional = p.id_profesional
      AND EXTRACT(MONTH FROM a.fin_asesoria) = 3
      AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
);

COMMIT;

---

-- 3. REPORTE FINAL: Muestra los resultados

SELECT 
    ROUND(SUM(a.honorario)) AS "HONORARIO",
    p.id_profesional AS "ID_PROFESIONAL",
    p.numrun_prof AS "NUMRUN_PROF",
    p.sueldo AS "SUELDO" 
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 3 
  AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional;