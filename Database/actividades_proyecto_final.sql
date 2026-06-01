USE InnovacionSA_DB;
GO

-- =========================================================================
-- 1. CREAR ACTIVIDAD (CON VALIDACIONES CONDICIONALES ESTRICTAS)
-- =========================================================================
CREATE OR ALTER PROCEDURE sp_Actividades_Insertar
    @IdCliente INT,
    @IdContacto INT,
    @IdPersonalResponsable INT,
    @IdTipoActividad INT,
    @IdEstadoActividad INT,
    @Asunto VARCHAR(150),
    @Prioridad VARCHAR(10),        -- 'Bajo', 'Normal', 'Alto'
    @HoraInicio TIME = NULL,
    @HoraFinal TIME = NULL,
    @Comentario VARCHAR(MAX) = NULL,
    -- Campos de Reunión
    @ReunionCalle VARCHAR(150) = NULL,
    @ReunionCiudad VARCHAR(100) = NULL,
    @ReunionSala VARCHAR(50) = NULL,
    @IdActividadGenerada INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Obtener el nombre del tipo de actividad para aplicar las reglas de negocio del PDF
        DECLARE @TipoDesc VARCHAR(50);
        SELECT @TipoDesc = Descripcion FROM TiposActividades WHERE IdTipoActividad = @IdTipoActividad;
        
        -- REGLA 1: Si es REUNIÓN, exigir obligatoriamente la ubicación (Calle, Ciudad, Sala)
        IF @TipoDesc = 'Reunión' AND (@ReunionCalle IS NULL OR @ReunionCiudad IS NULL OR @ReunionSala IS NULL)
        BEGIN
            THROW 52001, 'Error: Si la actividad es una Reunión, debe rellenar obligatoriamente los campos de Calle, Ciudad y Sala.', 1;
        END
        
        -- REGLA 2: Si es Nota, el PDF dice que solo requiere fecha, hora y prioridad (limpiamos horas/dirección si mandan basura)
        IF @TipoDesc = 'Nota'
        BEGIN
            SET @HoraFinal = NULL;
            SET @ReunionCalle = NULL;
            SET @ReunionCiudad = NULL;
            SET @ReunionSala = NULL;
        END

        -- Calcular duración automáticamente en minutos si envían hora de inicio y fin
        DECLARE @Duracion INT = NULL;
        IF @HoraInicio IS NOT NULL AND @HoraFinal IS NOT NULL
        BEGIN
            SET @Duracion = DATEDIFF(minute, @HoraInicio, @HoraFinal);
        END

        -- Toda actividad nueva arranca en flujo activo
        DECLARE @FlujoEstado VARCHAR(15) = 'Inactivo'; -- Al iniciar o agendar, se mantendrá en control de flujo básico hasta cerrarse

        -- Insertar en el servidor central
        INSERT INTO Actividades (
            IdCliente, IdContacto, IdPersonalResponsable, IdTipoActividad, IdEstadoActividad,
            Asunto, Prioridad, Fecha, HoraInicio, HoraFinal, DuracionMinutos, Comentario,
            ReunionCalle, ReunionCiudad, ReunionSala, FlujoEstado
        )
        VALUES (
            @IdCliente, @IdContacto, @IdPersonalResponsable, @IdTipoActividad, @IdEstadoActividad,
            @Asunto, @Prioridad, GETDATE(), @HoraInicio, @HoraFinal, @Duracion, @Comentario,
            @ReunionCalle, @ReunionCiudad, @ReunionSala, 'Inactivo'
        );

        SET @IdActividadGenerada = SCOPE_IDENTITY();

        COMMIT TRANSACTION;
        PRINT 'Actividad registrada correctamente bajo las reglas de Innovación S.A.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =========================================================================
-- 2. LEER ACTIVIDADES (CON DETALLES DE CLIENTE Y RESPONSABLE)
-- =========================================================================
CREATE OR ALTER PROCEDURE sp_Actividades_Seleccionar
    @IdActividad INT = NULL,
    @IdPersonalResponsable INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT 
        A.IdActividad,
        A.Asunto,
        TA.Descripcion AS TipoActividad,
        EA.Descripcion AS EstadoActividad,
        C.NombreComercial AS Cliente,
        CO.NombreContacto AS Contacto,
        P.NombreCompleto AS ResponsableInterno,
        A.Fecha,
        A.HoraInicio,
        A.HoraFinal,
        A.DuracionMinutos,
        A.Prioridad,
        A.FlujoEstado AS EstadoFinalizacion,
        A.ReunionCalle, A.ReunionCiudad, A.ReunionSala
    FROM Actividades A
    INNER JOIN TiposActividades TA ON A.IdTipoActividad = TA.IdTipoActividad
    INNER JOIN EstadosActividades EA ON A.IdEstadoActividad = EA.IdEstadoActividad
    INNER JOIN Clientes C ON A.IdCliente = C.IdCliente
    INNER JOIN Contactos CO ON A.IdContacto = CO.IdContacto
    INNER JOIN PersonalComercial P ON A.IdPersonalResponsable = P.IdPersonal
    WHERE (@IdActividad IS NULL OR A.IdActividad = @IdActividad)
      AND (@IdPersonalResponsable IS NULL OR A.IdPersonalResponsable = @IdPersonalResponsable);
END;
GO

-- =========================================================================
-- 3. ACTUALIZAR / MODIFICAR ACTIVIDAD
-- =========================================================================
CREATE OR ALTER PROCEDURE sp_Actividades_Actualizar
    @IdActividad INT,
    @IdEstadoActividad INT,
    @Asunto VARCHAR(150),
    @Prioridad VARCHAR(10),
    @Comentario VARCHAR(MAX),
    @FlujoEstado VARCHAR(15) -- 'Inactivo' o 'Cerrado'
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Actividades WHERE IdActividad = @IdActividad)
        BEGIN
            THROW 51000, 'La actividad especificada no existe en el servidor.', 1;
        END

        UPDATE Actividades
        SET IdEstadoActividad = @IdEstadoActividad,
            Asunto = @Asunto,
            Prioridad = @Prioridad,
            Comentario = @Comentario,
            FlujoEstado = @FlujoEstado
        WHERE IdActividad = @IdActividad;

        COMMIT TRANSACTION;
        PRINT 'Actividad actualizada con éxito.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =========================================================================
-- 4. ELIMINAR ACTIVIDAD
-- =========================================================================
CREATE OR ALTER PROCEDURE sp_Actividades_Eliminar
    @IdActividad INT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Actividades WHERE IdActividad = @IdActividad)
        BEGIN
            THROW 51000, 'La actividad especificada no existe.', 1;
        END

        DELETE FROM Actividades WHERE IdActividad = @IdActividad;

        COMMIT TRANSACTION;
        PRINT 'Actividad eliminada correctamente del servidor principal.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO