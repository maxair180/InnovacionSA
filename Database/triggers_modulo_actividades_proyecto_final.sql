USE InnovacionSA_DB;
GO

-- =========================================================================
-- TRIGGER 1: AUDITORÍA DE INSERCIÓN (NUEVAS ACTIVIDADES AGENDADAS)
-- =========================================================================
CREATE OR ALTER TRIGGER TR_Actividades_Auditoria_Insert
ON Actividades
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Insertamos en la bitácora el ID de la nueva actividad registrada
    INSERT INTO AuditoriaSistema (TablaAfectada, Accion, IdRegistroAfectado)
    SELECT 'Actividades', 'INSERT', IdActividad
    FROM inserted;
END;
GO

-- =========================================================================
-- TRIGGER 2: AUDITORÍA DE ACTUALIZACIÓN (CAMBIOS DE ESTADO O ASUNTOS)
-- =========================================================================
CREATE OR ALTER TRIGGER TR_Actividades_Auditoria_Update
ON Actividades
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Capturamos el ID del registro que acaba de sufrir una modificación
    INSERT INTO AuditoriaSistema (TablaAfectada, Accion, IdRegistroAfectado)
    SELECT 'Actividades', 'UPDATE', IdActividad
    FROM inserted;
END;
GO

-- =========================================================================
-- TRIGGER 3: AUDITORÍA DE ELIMINACIÓN (REGISTROS BORRADOS)
-- =========================================================================
CREATE OR ALTER TRIGGER TR_Actividades_Auditoria_Delete
ON Actividades
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- En un DELETE, los datos viejos viven temporalmente en la tabla 'deleted'
    INSERT INTO AuditoriaSistema (TablaAfectada, Accion, IdRegistroAfectado)
    SELECT 'Actividades', 'DELETE', IdActividad
    FROM deleted;
END;
GO