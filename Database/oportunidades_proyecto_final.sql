USE InnovacionSA_DB;
GO

-- =========================================================================
-- 1. CREAR OPORTUNIDAD (E INICIAR HISTORIAL EN UNA MISMA TRANSACCIÓN)
-- =========================================================================
CREATE PROCEDURE sp_Oportunidades_Insertar
    @IdCliente INT,
    @IdContacto INT,
    @IdAsistenteComercial INT,
    @IdGerenteComercial INT,
    @NombreOportunidad VARCHAR(150),
    @TipoOportunidad VARCHAR(10),       -- 'Venta' o 'Compra'
    @CierrePlanificadoDias INT,
    @MontoPotencial DECIMAL(18,2),
    @IdEtapaInicial INT,                -- Ej: 1 (Proceso Toma de Decisión - 20%)
    @IdOportunidadGenerada INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Validación ACID: El estado inicial al crear siempre debe ser 1 ('Abierto')
        DECLARE @IdEstadoAbierto INT;
        SELECT @IdEstadoAbierto = IdEstadoOportunidad FROM EstadosOportunidad WHERE Descripcion = 'Abierto';
        
        -- Calcular automáticamente la Fecha de Cierre Prevista
        DECLARE @FechaCierrePrevista DATE = DATEADD(day, @CierrePlanificadoDias, GETDATE());
        
        -- 1. Insertar la Cabecera de la Oportunidad
        INSERT INTO Oportunidades (
            IdCliente, IdContacto, IdAsistenteComercial, IdGerenteComercial, 
            NombreOportunidad, TipoOportunidad, IdEstadoOportunidad, 
            CierrePlanificadoDias, FechaCierrePrevista, MontoPotencial, ComentarioCierre
        )
        VALUES (
            @IdCliente, @IdContacto, @IdAsistenteComercial, @IdGerenteComercial, 
            @NombreOportunidad, @TipoOportunidad, @IdEstadoAbierto, 
            @CierrePlanificadoDias, @FechaCierrePrevista, @MontoPotencial, NULL
        );
        
        SET @IdOportunidadGenerada = SCOPE_IDENTITY();
        
        -- Obtener el porcentaje de la etapa para calcular el monto ponderado inicial
        DECLARE @Porcentaje INT;
        SELECT @Porcentaje = PorcentajeCierre FROM EtapasOportunidad WHERE IdEtapa = @IdEtapaInicial;
        
        DECLARE @MontoPonderado DECIMAL(18,2) = (@MontoPotencial * @Porcentaje) / 100.00;
        
        -- 2. Insertar el primer registro en el Historial/Grid de avances
        INSERT INTO HistorialEtapasOportunidad (IdOportunidad, IdEtapa, FechaCambio, MontoPonderado)
        VALUES (@IdOportunidadGenerada, @IdEtapaInicial, GETDATE(), @MontoPonderado);
        
        COMMIT TRANSACTION;
        PRINT 'Oportunidad y registro de historial inicial creados exitosamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =========================================================================
-- 2. LEER OPORTUNIDADES (CON SU ESTADO ACTUAL Y MONTO PONDERADO RECIENTE)
-- =========================================================================
CREATE PROCEDURE sp_Oportunidades_Seleccionar
    @IdOportunidad INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT 
        O.IdOportunidad,
        O.NombreOportunidad,
        C.NombreComercial AS Cliente,
        CT.NombreContacto AS ContactoCliente,
        O.TipoOportunidad,
        EO.Descripcion AS EstadoActual,
        O.FechaInicio,
        O.FechaCierrePrevista,
        O.MontoPotencial,
        -- Traemos la última etapa registrada en su historial
        (SELECT TOP 1 E.Descripcion FROM HistorialEtapasOportunidad H 
         INNER JOIN EtapasOportunidad E ON H.IdEtapa = E.IdEtapa 
         WHERE H.IdOportunidad = O.IdOportunidad ORDER BY H.IdHistorial DESC) AS EtapaActual,
        (SELECT TOP 1 E.PorcentajeCierre FROM HistorialEtapasOportunidad H 
         INNER JOIN EtapasOportunidad E ON H.IdEtapa = E.IdEtapa 
         WHERE H.IdOportunidad = O.IdOportunidad ORDER BY H.IdHistorial DESC) AS PorcentajeAvance
    FROM Oportunidades O
    INNER JOIN Clientes C ON O.IdCliente = C.IdCliente
    INNER JOIN Contactos CT ON O.IdContacto = CT.IdContacto
    INNER JOIN EstadosOportunidad EO ON O.IdEstadoOportunidad = EO.IdEstadoOportunidad
    WHERE (@IdOportunidad IS NULL OR O.IdOportunidad = @IdOportunidad);
END;
GO

-- =========================================================================
-- 3. ACTUALIZAR AVANCE DE ETAPA O CAMBIO DE ESTADO (LOGICA DE NEGOCIO AVANZADA)
-- =========================================================================
CREATE PROCEDURE sp_Oportunidades_CambiarEtapaOEstado
    @IdOportunidad INT,
    @IdNuevaEtapa INT = NULL,          -- Opcional si solo cambia el estado final
    @IdNuevoEstado INT = NULL,         -- Opcional si sigue abierta pero avanza de etapa
    @ComentarioCierre VARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Verificar existencia
        IF NOT EXISTS (SELECT 1 FROM Oportunidades WHERE IdOportunidad = @IdOportunidad)
        BEGIN
            THROW 51000, 'La oportunidad especificada no existe.', 1;
        END

        -- 1. Si se solicita cambio de Estado Final (Ganado/Perdido)
        IF @IdNuevoEstado IS NOT NULL
        BEGIN
            DECLARE @DescEstado VARCHAR(20);
            SELECT @DescEstado = Descripcion FROM EstadosOportunidad WHERE IdEstadoOportunidad = @IdNuevoEstado;
            
            -- Validar condicional de negocio: Si se cierra como Ganada o Perdida, exige comentario
            IF (@DescEstado IN ('Ganado', 'Perdida') AND (@ComentarioCierre IS NULL OR LTRIM(RTRIM(@ComentarioCierre)) = ''))
            BEGIN
                THROW 51001, 'Error: Debe de ingresar un comentario de cierre si la negociación ha finalizado (Ganado/Perdido).', 1;
            END
            
            UPDATE Oportunidades
            SET IdEstadoOportunidad = @IdNuevoEstado,
                ComentarioCierre = @ComentarioCierre
            WHERE IdOportunidad = @IdOportunidad;
        END

        -- 2. Si se solicita avanzar/cambiar de Etapa en el Pipeline
        IF @IdNuevaEtapa IS NOT NULL
        BEGIN
            DECLARE @MontoPotencial DECIMAL(18,2);
            DECLARE @Porcentaje INT;
            
            SELECT @MontoPotencial = MontoPotencial FROM Oportunidades WHERE IdOportunidad = @IdOportunidad;
            SELECT @Porcentaje = PorcentajeCierre FROM EtapasOportunidad WHERE IdEtapa = @IdNuevaEtapa;
            
            -- Calcular el nuevo monto ponderado en base al porcentaje de la nueva etapa
            DECLARE @NuevoMontoPonderado DECIMAL(18,2) = (@MontoPotencial * @Porcentaje) / 100.00;
            
            -- Insertar nueva línea en el GRID / Historial
            INSERT INTO HistorialEtapasOportunidad (IdOportunidad, IdEtapa, FechaCambio, MontoPonderado)
            VALUES (@IdOportunidad, @IdNuevaEtapa, GETDATE(), @NuevoMontoPonderado);
        END
        
        COMMIT TRANSACTION;
        PRINT 'Pipeline de oportunidad actualizado correctamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =========================================================================
-- 4. ELIMINAR OPORTUNIDAD
-- =========================================================================
CREATE PROCEDURE sp_Oportunidades_Eliminar
    @IdOportunidad INT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Oportunidades WHERE IdOportunidad = @IdOportunidad)
        BEGIN
            THROW 51000, 'La oportunidad especificada no existe.', 1;
        END
        
        -- Al borrar la cabecera se borra el historial gracias al ON DELETE CASCADE de la FK
        DELETE FROM Oportunidades WHERE IdOportunidad = @IdOportunidad;
        
        COMMIT TRANSACTION;
        PRINT 'Oportunidad e historial eliminados del servidor.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO