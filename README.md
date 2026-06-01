# Sistema de Gestión Comercial - Innovación S.A.
### Proyecto Final - Base de Datos II (UMG 2026)
**Catedrático:** Ing. Julio Gomez

---

## 🚀 Descripción del Proyecto
Este repositorio contiene el diseño lógico, físico e implementaciones programables de la base de datos centralizada para **Innovación S.A.** El sistema asegura la persistencia, trazabilidad e integridad transaccional (Modelo ACID) del pipeline de ventas, control de interacciones comerciales (actividades) y reportes gerenciales para la toma de decisiones.

## 🛠️ Arquitectura Técnica y Componentes
* **RDBMS:** SQL Server 2022+ / Management Studio (SSMS).
* **Integridad Corporativa:** Restricciones explícitas (`PK`, `FK`, `CHECK`, `DEFAULT`).
* **Robustez Transaccional:** Control de errores mediante bloques `TRY...CATCH` y transacciones explícitas (`BEGIN TRAN`, `COMMIT`, `ROLLBACK`).
* **Seguridad / Auditoría:** Triggers invisibles de registro histórico (`INSERT`, `UPDATE`, `DELETE`).

## 🌐 Conexión al Servidor Central (Equipo de Trabajo)
Para el desarrollo colaborativo, el servidor de Base de Datos se encuentra alojado localmente y expuesto mediante una Red Privada Virtual:
* **VPN Utilizada:** Radmin VPN
* **Nombre de Red:** `UMG_InnovacionSA` (Solicitar credenciales al Administrador)
* **IP del Servidor:** `pendiente`
* **Autenticación SQL:** `Usuario_Comercial` / `Innovacion2026*`

## 📂 Estructura del Repositorio
* `/Database`: Contiene los scripts SQL ordenados secuencialmente para su despliegue y ejecución en frío.