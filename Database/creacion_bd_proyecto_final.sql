-- ==========================================
-- 1. LIMPIEZA Y RECREACIÓN DE LA BASE DE DATOS
-- ==========================================
USE master;
GO

-- Si la base de datos ya existía a medias, la eliminamos para evitar conflictos
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'InnovacionSA_DB')
BEGIN
    ALTER DATABASE InnovacionSA_DB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE InnovacionSA_DB;
END
GO

CREATE DATABASE InnovacionSA_DB;
GO

USE InnovacionSA_DB;
GO

-- ==========================================
-- 2. CREACIÓN DE TABLAS DE CATÁLOGO (NIVEL 0)
-- ==========================================

-- Catálogo de Tipos de Clientes (Potencial / Final)
CREATE TABLE TiposClientes (
    IdTipoCliente INT IDENTITY(1,1),
    Descripcion VARCHAR(50) NOT NULL,
    CONSTRAINT PK_TiposClientes PRIMARY KEY (IdTipoCliente)
);

-- Catálogo de Roles Comerciales
CREATE TABLE RolesComerciales (
    IdRolComercial INT IDENTITY(1,1),
    Descripcion VARCHAR(50) NOT NULL,
    CONSTRAINT PK_RolesComerciales PRIMARY KEY (IdRolComercial)
);

-- Catálogo de Estados de Oportunidades
CREATE TABLE EstadosOportunidad (
    IdEstadoOportunidad INT IDENTITY(1,1),
    Descripcion VARCHAR(20) NOT NULL,
    CONSTRAINT PK_EstadosOportunidad PRIMARY KEY (IdEstadoOportunidad)
);

-- Catálogo de Etapas de Oportunidad (CORREGIDO: Sintaxis Check corregida)
CREATE TABLE EtapasOportunidad (
    IdEtapa INT IDENTITY(1,1),
    Descripcion VARCHAR(50) NOT NULL,
    PorcentajeCierre INT NOT NULL,
    CONSTRAINT PK_EtapasOportunidad PRIMARY KEY (IdEtapa),
    CONSTRAINT CHK_PorcentajeCierre CHECK (PorcentajeCierre BETWEEN 0 AND 100)
);

-- Catálogo de Tipos de Actividades
CREATE TABLE TiposActividades (
    IdTipoActividad INT IDENTITY(1,1),
    Descripcion VARCHAR(50) NOT NULL,
    CONSTRAINT PK_TiposActividades PRIMARY KEY (IdTipoActividad)
);

-- Catálogo de Estados de Actividades
CREATE TABLE EstadosActividades (
    IdEstadoActividad INT IDENTITY(1,1),
    Descripcion VARCHAR(50) NOT NULL,
    CONSTRAINT PK_EstadosActividades PRIMARY KEY (IdEstadoActividad)
);
GO

-- ==========================================
-- 3. CREACIÓN DE TABLAS MAESTRAS Y OPERATIVAS
-- ==========================================

-- Tabla de Clientes (Cuentas)
CREATE TABLE Clientes (
    IdCliente INT IDENTITY(1,1),
    NombreComercial VARCHAR(150) NOT NULL,
    DireccionEmpresa VARCHAR(250) NOT NULL,
    IdTipoCliente INT NOT NULL,
    CONSTRAINT PK_Clientes PRIMARY KEY (IdCliente),
    CONSTRAINT FK_Clientes_TiposClientes FOREIGN KEY (IdTipoCliente) 
        REFERENCES TiposClientes(IdTipoCliente)
);

-- Tabla de Contactos de las Empresas
CREATE TABLE Contactos (
    IdContacto INT IDENTITY(1,1),
    IdCliente INT NOT NULL,
    NombreContacto VARCHAR(150) NOT NULL,
    Telefono VARCHAR(20) NULL,
    Celular VARCHAR(20) NOT NULL,
    CorreoElectronico VARCHAR(100) NOT NULL,
    CONSTRAINT PK_Contactos PRIMARY KEY (IdContacto),
    CONSTRAINT FK_Contactos_Clientes FOREIGN KEY (IdCliente) 
        REFERENCES Clientes(IdCliente) ON DELETE CASCADE
);

-- Tabla de Personal Comercial de la Empresa
CREATE TABLE PersonalComercial (
    IdPersonal INT IDENTITY(1,1),
    NombreCompleto VARCHAR(150) NOT NULL,
    IdRolComercial INT NOT NULL,
    CONSTRAINT PK_PersonalComercial PRIMARY KEY (IdPersonal),
    CONSTRAINT FK_PersonalComercial_Roles FOREIGN KEY (IdRolComercial) 
        REFERENCES RolesComerciales(IdRolComercial)
);
GO

-- Tabla de Oportunidades (Pipeline comercial)
CREATE TABLE Oportunidades (
    IdOportunidad INT IDENTITY(1,1),
    IdCliente INT NOT NULL,
    IdContacto INT NOT NULL,
    IdAsistenteComercial INT NOT NULL,
    IdGerenteComercial INT NOT NULL,
    NombreOportunidad VARCHAR(150) NOT NULL,
    TipoOportunidad VARCHAR(10) NOT NULL,
    IdEstadoOportunidad INT NOT NULL,
    FechaInicio DATE NOT NULL CONSTRAINT DF_Oportunidades_FechaInicio DEFAULT GETDATE(),
    CierrePlanificadoDias INT NOT NULL,
    FechaCierrePrevista DATE NOT NULL,
    MontoPotencial DECIMAL(18,2) NOT NULL,
    ComentarioCierre VARCHAR(MAX) NULL,
    CONSTRAINT PK_Oportunidades PRIMARY KEY (IdOportunidad),
    CONSTRAINT CHK_TipoOportunidad CHECK (TipoOportunidad IN ('Venta', 'Compra')),
    CONSTRAINT FK_Oportunidades_Clientes FOREIGN KEY (IdCliente) REFERENCES Clientes(IdCliente),
    CONSTRAINT FK_Oportunidades_Contactos FOREIGN KEY (IdContacto) REFERENCES Contactos(IdContacto),
    CONSTRAINT FK_Oportunidades_Asistente FOREIGN KEY (IdAsistenteComercial) REFERENCES PersonalComercial(IdPersonal),
    CONSTRAINT FK_Oportunidades_Gerente FOREIGN KEY (IdGerenteComercial) REFERENCES PersonalComercial(IdPersonal),
    CONSTRAINT FK_Oportunidades_Estado FOREIGN KEY (IdEstadoOportunidad) REFERENCES EstadosOportunidad(IdEstadoOportunidad)
);

-- Historial de Avance de Etapas de Oportunidad
CREATE TABLE HistorialEtapasOportunidad (
    IdHistorial INT IDENTITY(1,1),
    IdOportunidad INT NOT NULL,
    IdEtapa INT NOT NULL,
    FechaCambio DATE NOT NULL CONSTRAINT DF_Historial_FechaCambio DEFAULT GETDATE(),
    MontoPonderado DECIMAL(18,2) NOT NULL,
    CONSTRAINT PK_HistorialEtapas PRIMARY KEY (IdHistorial),
    CONSTRAINT FK_Historial_Oportunidades FOREIGN KEY (IdOportunidad) REFERENCES Oportunidades(IdOportunidad) ON DELETE CASCADE,
    CONSTRAINT FK_Historial_Etapas FOREIGN KEY (IdEtapa) REFERENCES EtapasOportunidad(IdEtapa)
);
GO

-- Tabla General de Actividades y Tareas
CREATE TABLE Actividades (
    IdActividad INT IDENTITY(1,1),
    IdCliente INT NOT NULL,
    IdContacto INT NOT NULL,
    IdPersonalResponsable INT NOT NULL,
    IdTipoActividad INT NOT NULL,
    IdEstadoActividad INT NOT NULL,
    Asunto VARCHAR(150) NOT NULL,
    Prioridad VARCHAR(10) NOT NULL,
    Fecha DATE NOT NULL CONSTRAINT DF_Actividades_Fecha DEFAULT GETDATE(),
    HoraInicio TIME NULL,
    HoraFinal TIME NULL,
    DuracionMinutos INT NULL,
    Comentario VARCHAR(MAX) NULL,
    ReunionCalle VARCHAR(150) NULL,
    ReunionCiudad VARCHAR(100) NULL,
    ReunionSala VARCHAR(50) NULL,
    FlujoEstado VARCHAR(15) NOT NULL,
    CONSTRAINT PK_Actividades PRIMARY KEY (IdActividad),
    CONSTRAINT CHK_PrioridadActividad CHECK (Prioridad IN ('Bajo', 'Normal', 'Alto')),
    CONSTRAINT CHK_FlujoEstado CHECK (FlujoEstado IN ('Inactivo', 'Cerrado')),
    CONSTRAINT FK_Actividades_Clientes FOREIGN KEY (IdCliente) REFERENCES Clientes(IdCliente),
    CONSTRAINT FK_Actividades_Contactos FOREIGN KEY (IdContacto) REFERENCES Contactos(IdContacto),
    CONSTRAINT FK_Actividades_Personal FOREIGN KEY (IdPersonalResponsable) REFERENCES PersonalComercial(IdPersonal),
    CONSTRAINT FK_Actividades_Tipo FOREIGN KEY (IdTipoActividad) REFERENCES TiposActividades(IdTipoActividad),
    CONSTRAINT FK_Actividades_Estado FOREIGN KEY (IdEstadoActividad) REFERENCES EstadosActividades(IdEstadoActividad)
);
GO

-- ==========================================
-- 4. INSERCIÓN DE DATOS DE CATÁLOGO OBLIGATORIOS
-- ==========================================
INSERT INTO TiposClientes (Descripcion) VALUES ('Cliente Potencial'), ('Cliente Final');
INSERT INTO RolesComerciales (Descripcion) VALUES ('Asistente Comercial'), ('Gerente Comercial');
INSERT INTO EstadosOportunidad (Descripcion) VALUES ('Abierto'), ('Ganado'), ('Perdida');

INSERT INTO EtapasOportunidad (Descripcion, PorcentajeCierre) VALUES 
('Proceso Toma de Decisión', 20),
('Toma de Decisión', 30),
('Análisis de Proyecto', 50),
('Presentación de Cotización', 80),
('Validación de Cotización', 95),
('Acuerdo de Cierre', 100);

INSERT INTO TiposActividades (Descripcion) VALUES ('Llamada Telefónica'), ('Reunión'), ('Tarea'), ('Nota');

INSERT INTO EstadosActividades (Descripcion) VALUES 
('No iniciado'), ('En proceso'), ('En Espera'), ('Concluido'), ('No Concluido');
GO