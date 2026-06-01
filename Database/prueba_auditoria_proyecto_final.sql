USE InnovacionSA_DB;
GO

-- =========================================================================
-- PASO 1: INSERTAR DATOS MAESTROS DE PRUEBA (Para cumplir con las FK)
-- =========================================================================
-- Insertamos un Personal Comercial (IdPersonal = 1)
INSERT INTO PersonalComercial (NombreCompleto, IdRolComercial)
VALUES ('Carlos Mendoza', 1); -- 1 = Asistente Comercial

-- Insertamos un Cliente (IdCliente = 1) y su Contacto (IdContacto = 1)
-- Usamos el procedimiento almacenado que ya creamos antes
DECLARE @ClienteID INT;
EXEC sp_Clientes_Insertar 
    @NombreComercial = 'Corporación Alpha S.A.',
    @DireccionEmpresa = 'Ciudad de Guatemala, Zona 10',
    @IdTipoCliente = 1, -- 1 = Cliente Potencial
    @NombreContacto = 'Ing. Luis Fuentes',
    @Telefono = '2200-1122',
    @Celular = '5544-3322',
    @CorreoElectronico = 'lfuentes@alpha.com',
    @IdClienteGenerado = @ClienteID OUTPUT;
GO

-- =========================================================================
-- PASO 2: PROBAR EL TRIGGER DE INSERCIÓN (INSERT)
-- =========================================================================
-- Insertamos una nueva actividad de tipo 'Nota' (IdTipoActividad = 4)
DECLARE @ActividadID INT;
EXEC sp_Actividades_Insertar
    @IdCliente = 1,
    @IdContacto = 1,
    @IdPersonalResponsable = 1,
    @IdTipoActividad = 4, -- Nota
    @IdEstadoActividad = 1, -- No iniciado
    @Asunto = 'Nota de seguimiento inicial',
    @Prioridad = 'Normal',
    @IdActividadGenerada = @ActividadID OUTPUT;

-- Consultamos la tabla de auditoría para verificar que el TRIGGER se disparó solo
SELECT * FROM AuditoriaSistema WHERE TablaAfectada = 'Actividades';
GO

-- =========================================================================
-- PASO 3: PROBAR EL TRIGGER DE ACTUALIZACIÓN (UPDATE)
-- =========================================================================
-- Modificamos la actividad que acabamos de crear (IdActividad = 1)
EXEC sp_Actividades_Actualizar
    @IdActividad = 1,
    @IdEstadoActividad = 4, -- Concluido
    @Asunto = 'Nota de seguimiento inicial - REVISADA',
    @Prioridad = 'Alto',
    @Comentario = 'El cliente se mostró muy interesado en la propuesta.',
    @FlujoEstado = 'Cerrado';

-- Verificamos la bitácora de auditoría nuevamente
SELECT * FROM AuditoriaSistema WHERE TablaAfectada = 'Actividades';
GO