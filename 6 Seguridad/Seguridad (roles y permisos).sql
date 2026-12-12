Use PROY_SIS_ALQ_AUT
go

--Creando rol_recepcion
Create role rol_recepcion
grant execute on dbo.sp_registrar_alquiler to rol_recepcion
grant execute on type::dbo.TipoVehiculoAlquiler  to rol_recepcion;
grant execute on dbo.sp_devolvervehiculo to rol_recepcion
grant select on dbo.vw_AlquileresActivos to rol_recepcion

--creando usuario para rol_recepcion 
create user recepcion1 without login 
--agregando usuario recepcion1 a rol_recepcion
alter role rol_recepcion add member recepcion1

--probando
execute as user = 'recepcion1';
select * from dbo.vw_AlquileresActivos 
revert;

execute as user = 'recepcion1';
insert into Categoria values ('prueba')
revert;

select user_name() as Usuario_logueado;

--Creando rol_analista
create role rol_analista
--como vemos podra hacer select para las tablas para ello emplearemos un rol definido por sql server
alter role db_datareader add member rol_analista
--ahora denegaremos el acceso a la columna DNI y Log precios
deny select on dbo.Cliente (dni) to rol_analista
deny select on dbo.Logprecios to rol_analista

--creando usuario
create user analista1 without login 
--agregando usuario al rol
alter role rol_analista add member analista1

--probando 
execute as user = 'analista1'
select * from LogPrecios
revert;

execute as user = 'analista1'
select Dni from Cliente
revert;

--Creando rol auditor

create role rol_auditor 
grant select on logprecios to rol_auditor
--creando usuario
create user auditor1 without login 
--agregado usuario al rol
alter role rol_auditor add member auditor1

--probando
execute as user = 'auditor1'
select * from Cliente
revert;

execute as user = 'auditor1'
select * from LogPrecios
revert;

EXECUTE AS USER = 'auditor1';
UPDATE dbo.LogPrecios SET PrecioNuevo = 0;   -- debe fallar: error 229
REVERT;
GO





