USE master;
GO

-- 1. Crear el inicio de sesión en el servidor
CREATE LOGIN [Usuario_Comercial] 
WITH PASSWORD = N'Innovacion2026*', 
DEFAULT_DATABASE = [InnovacionSA_DB], 
CHECK_EXPIRATION = OFF, 
CHECK_POLICY = OFF;
GO

USE InnovacionSA_DB;
GO

-- 2. Crear el usuario dentro de la base de datos del proyecto
CREATE USER [Usuario_Comercial] FOR LOGIN [Usuario_Comercial];
GO

-- 3. Darle permisos de lectura, escritura y ejecución de los CRUDs
ALTER ROLE [db_datareader] ADD MEMBER [Usuario_Comercial];
ALTER ROLE [db_datawriter] ADD MEMBER [Usuario_Comercial];
GRANT EXECUTE TO [Usuario_Comercial];
GO