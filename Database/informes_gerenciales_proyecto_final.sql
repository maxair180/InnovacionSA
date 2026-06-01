USE InnovacionSA_DB;
GO

-- =========================================================================
-- REPORTE 1: INFORME DE OPORTUNIDADES POR RANGO DE FECHAS
-- =========================================================================
CREATE OR ALTER PROCEDURE sp_Reporte_OportunidadesPorFecha
    @FechaInicio DATE,
    @FechaFin DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        O.IdOportunidad,
        O.NombreOportunidad,
        C.NombreComercial AS Cliente,
        O.TipoOportunidad AS [Tipo (Compra/Venta)],
        EO.Descripcion AS EstadoActual,
        O.FechaInicio AS [Fecha de Apertura],
        O.FechaCierrePrevista AS [Fecha Cierre Estimada],
        O.MontoPotencial AS [Monto Bruto],
        -- Obtenemos dinámicamente la última etapa y su monto ponderado calculado
        ISNULL(H.EtapaActual, 'Sin Etapa') AS EtapaActual,
        ISNULL(H.PorcentajeAvance, 0) AS [% Avance],
        ISNULL(H.MontoPonderadoActual, 0) AS [Monto Ponderado (Probabilidad)]
    FROM Oportunidades O
    INNER JOIN Clientes C ON O.IdCliente = C.IdCliente
    INNER JOIN EstadosOportunidad EO ON O.IdEstadoOportunidad = EO.IdEstadoOportunidad
    -- Hacemos un CROSS APPLY para jalar de manera eficiente la última línea del GRID de avances
    CROSS APPLY (
        SELECT TOP 1 
            E.Descripcion AS EtapaActual,
            E.PorcentajeCierre AS PorcentajeAvance,
            Hist.MontoPonderado AS MontoPonderadoActual
        FROM HistorialEtapasOportunidad Hist
        INNER JOIN EtapasOportunidad E ON Hist.IdEtapa = E.IdEtapa
        WHERE Hist.IdOportunidad = O.IdOportunidad
        ORDER BY Hist.IdHistorial DESC
    ) H
    WHERE O.FechaInicio BETWEEN @FechaInicio AND @FechaFin
    ORDER BY O.FechaInicio DESC;
END;
GO

-- =========================================================================
-- REPORTE 2: INFORME ESTRATÉGICO DE NEGOCIACIONES POR ESTADO
-- =========================================================================
CREATE OR ALTER PROCEDURE sp_Reporte_OportunidadesPorEstado
    @IdEstado INT = NULL -- Filtro opcional. Si se envía NULL muestra todos agrupados
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        EO.Descripcion AS EstadoNegociacion,
        O.IdOportunidad,
        O.NombreOportunidad,
        C.NombreComercial AS Cliente,
        P_Asistente.NombreCompleto AS AsistenteAsignado,
        P_Gerente.NombreCompleto AS GerenteResponsable,
        O.MontoPotencial AS [Monto del Negocio],
        O.FechaInicio AS [Fecha Apertura],
        ISNULL(O.ComentarioCierre, 'Negociación aún en proceso') AS [Comentarios de Cierre]
    FROM Oportunidades O
    INNER JOIN EstadosOportunidad EO ON O.IdEstadoOportunidad = EO.IdEstadoOportunidad
    INNER JOIN Clientes C ON O.IdCliente = C.IdCliente
    INNER JOIN PersonalComercial P_Asistente ON O.IdAsistenteComercial = P_Asistente.IdPersonal
    INNER JOIN PersonalComercial P_Gerente ON O.IdGerenteComercial = P_Gerente.IdPersonal
    WHERE (@IdEstado IS NULL OR O.IdEstadoOportunidad = @IdEstado)
    ORDER BY EO.Descripcion, O.MontoPotencial DESC;
END;
GO