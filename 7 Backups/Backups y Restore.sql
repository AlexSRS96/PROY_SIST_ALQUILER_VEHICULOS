Use PROY_SIS_ALQ_AUT
Go

--BLOQUE A:
--1_ Consulta el modelo de recuperación
SELECT name, recovery_model_desc FROM sys.databases WHERE name = 'PROY_SIS_ALQ_AUT';

--2_ Crea una carpeta, por ejemplo D:\SQLSERVER_BDs_Backups. SQL Server no la crea, y su servicio necesita permiso de escritura ahí.

--3_ Haz el backup completo con BACKUP DATABASE ... TO DISK = '...' WITH INIT.
Backup database PROY_SIS_ALQ_AUT
TO DISK = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_full.bak'
with init

--BLOQUE B
--Haz un cambio pequeño en los datos (por ejemplo, un UPDATE o un INSERT en Categoria) y saca un diferencial (WITH DIFFERENTIAL).
insert into Categoria (Descripcion_Categoria) values ('Presidencial')
--generando backup diferencial
backup database PROY_SIS_ALQ_AUT
to disk = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_diff.bak'
with differential

--Haz otro cambio y saca un backup del log (BACKUP LOG).
insert into Cliente (Nombre, Dni) values ('Julio Huaman Alvarez', '76165820')
--generando backup del LOG
backup LOG PROY_SIS_ALQ_AUT
to disk = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_log.bak'

--BLOQUE C
--RESTORE FILELISTONLY FROM DISK = '...' te da los nombres lógicos de los archivos, que necesitas para MOVE.
RESTORE FILELISTONLY
FROM DISK = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_full.bak';
--restaurando bd 
restore database  PROY_SIS_ALQ_AUT_RESTORE
from disk = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_full.bak'
with move 'PROY_SIS_ALQ_AUT_data' to 'D:\SQLSERVER_BDs\PROY_SIS_ALQ_AUT_RESTORE.mdf',
	 move 'PROY_SIS_ALQ_AUT_log' to 'D:\SQLSERVER_BDs\PROY_SIS_ALQ_AUT_RESTORE.ldf',
	 norecovery;

--Restaura en PROY_SIS_ALQ_AUT_RESTORE encadenando: completo con NORECOVERY, diferencial con NORECOVERY y log con RECOVERY.
--Usa MOVE para que la copia use archivos con otro nombre.
--restaurando diferencial
restore database PROY_SIS_ALQ_AUT_RESTORE
from disk = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_diff.bak'
with norecovery;
--restaurando log
restore log PROY_SIS_ALQ_AUT_RESTORE
from disk = 'D:\SQLSERVER_BDs_Backups\PROY_SIS_ALQ_AUT_log.bak'
with recovery;

-- Compara con COUNT(*) las tablas de la original y de la copia.
SELECT 'ORIGINAL' AS Base,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Categoria)         AS Categoria,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Estado)            AS Estado,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Vehiculos)         AS Vehiculos,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Cliente)           AS Cliente,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Contacto)          AS Contacto,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Alquiler)          AS Alquiler,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.Detalle_Alquiler)  AS Detalle,
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT.dbo.LogPrecios)        AS LogPrecios
UNION ALL
SELECT 'RESTORE',
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Categoria),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Estado),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Vehiculos),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Cliente),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Contacto),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Alquiler),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.Detalle_Alquiler),
       (SELECT COUNT(*) FROM PROY_SIS_ALQ_AUT_RESTORE.dbo.LogPrecios);

--BLOQUE D
--DBCC CHECKDB ('PROY_SIS_ALQ_AUT'). Debe terminar con 0 errors.

DBCC CHECKDB ('PROY_SIS_ALQ_AUT') with no_infomsgs;

DBCC CHECKDB ('PROY_SIS_ALQ_AUT_RESTORE') with no_infomsgs;
