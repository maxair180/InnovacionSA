USE InnovacionSA_DB;
GO

-- =========================================================================
-- 1. CREAR CLIENTE (CON SU PRIMER CONTACTO ASOCIADO EN UNA SOLA TRANSACCIÓN)
-- =========================================================================
CREATE PROCEDURE sp_Clientes_Insertar
    @NombreComercial VARCHAR(150),
    @DireccionEmpresa VARCHAR(250),
    @IdTipoCliente INT,
    @NombreContacto VARCHAR(150),
    @Telefono VARCHAR(20),
    @Celular VARCHAR(20),
    @CorreoElectronico VARCHAR(100),
    @IdClienteGenerado INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Iniciamos la transacción explícita (Modelo ACID)
    BEGIN TRANSACTION;
    
    BEGIN TRY
        -- 1. Insertar en la tabla maestra Clientes
        INSERT INTO Clientes (NombreComercial, DireccionEmpresa, IdTipoCliente)
        VALUES (@NombreComercial, @DireccionEmpresa, @IdTipoCliente);
        
        -- Capturamos el ID asignado automáticamente
        SET @IdClienteGenerado = SCOPE_IDENTITY();
        
        -- 2. Insertar de forma mandatoria su contacto inicial
        INSERT INTO Contactos (IdCliente, NombreContacto, Telefono, Celular, CorreoElectronico)
        VALUES (@IdClienteGenerado, @NombreContacto, @Telefono, @Celular, @CorreoElectronico);
        
        -- Si todo marcha bien, confirmamos la transacción de forma definitiva
        COMMIT TRANSACTION;
        PRINT 'Cliente y Contacto registrados exitosamente.';
    END TRY
    BEGIN CATCH
        -- Si algo falla, revertimos absolutamente todo para evitar datos huérfanos
        ROLLBACK TRANSACTION;
        
        -- Propagamos el error con detalles técnicos estructurados
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrorSeverity INT = ERROR_SEVERITY();
        DECLARE @ErrorState INT = ERROR_STATE();
        
        RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState);
    END CATCH
END;
GO

-- =========================================================================
-- 2. LEER / CONSULTAR CLIENTES (CON FILTRO OPCIONAL POR TIPO)
-- =========================================================================
CREATE PROCEDURE sp_Clientes_Seleccionar
    @IdCliente INT = NULL,
    @IdTipoCliente INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT 
        C.IdCliente,
        C.NombreComercial,
        C.DireccionEmpresa,
        TC.Descripcion AS TipoCliente,
        CO.NombreContacto,
        CO.Celular,
        CO.CorreoElectronico
    FROM Clientes C
    INNER JOIN TiposClientes TC ON C.IdTipoCliente = TC.IdTipoCliente
    LEFT JOIN Contactos CO ON C.IdCliente = CO.IdCliente
    WHERE (@IdCliente IS NULL OR C.IdCliente = @IdCliente)
      AND (@IdTipoCliente IS NULL OR C.IdTipoCliente = @IdTipoCliente);
END;
GO

-- =========================================================================
-- 3. ACTUALIZAR CLIENTE
-- =========================================================================
CREATE PROCEDURE sp_Clientes_Actualizar
    @IdCliente INT,
    @NombreComercial VARCHAR(150),
    @DireccionEmpresa VARCHAR(250),
    @IdTipoCliente INT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Validar primero si el registro existe en el servidor
        IF NOT EXISTS (SELECT 1 FROM Clientes WHERE IdCliente = @IdCliente)
        BEGIN
            THROW 51000, 'El cliente especificado no existe.', 1;
        END
        
        UPDATE Clientes
        SET NombreComercial = @NombreComercial,
            DireccionEmpresa = @DireccionEmpresa,
            IdTipoCliente = @IdTipoCliente
        WHERE IdCliente = @IdCliente;
        
        COMMIT TRANSACTION;
        PRINT 'Cliente actualizado correctamente.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- =========================================================================
-- 4. ELIMINAR CLIENTE
-- =========================================================================
CREATE PROCEDURE sp_Clientes_Eliminar
    @IdCliente INT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Clientes WHERE IdCliente = @IdCliente)
        BEGIN
            THROW 51000, 'El cliente especificado no existe.', 1;
        END
        
        -- Nota: La tabla Contactos se borrará automáticamente gracias al ON DELETE CASCADE configurado
        DELETE FROM Clientes WHERE IdCliente = @IdCliente;
        
        COMMIT TRANSACTION;
        PRINT 'Cliente y sus contactos asociados eliminados del servidor.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO