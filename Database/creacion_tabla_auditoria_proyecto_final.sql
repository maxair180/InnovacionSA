USE InnovacionSA_DB;
GO

-- Crear la tabla que almacenará todo el rastro de auditoría
CREATE TABLE AuditoriaSistema (
    IdAuditoria INT IDENTITY(1,1),
    TablaAfectada VARCHAR(50) NOT NULL,
    Accion VARCHAR(20) NOT NULL,          -- 'INSERT', 'UPDATE', 'DELETE'
    IdRegistroAfectado INT NOT NULL,
    UsuarioSQL VARCHAR(100) NOT NULL CONSTRAINT DF_Auditoria_User DEFAULT SYSTEM_USER,
    FechaRegistro DATETIME NOT NULL CONSTRAINT DF_Auditoria_Fecha DEFAULT GETDATE(),
    CONSTRAINT PK_AuditoriaSistema PRIMARY KEY (IdAuditoria)
);
GO