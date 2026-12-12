use PROY_SIS_ALQ_AUT
Go

--Alquiler, cliente, vehículo y categoría en un solo listado
Select C.Id_Cliente, A.Id_Alquiler, C.Nombre, CONCAT(V.Marca,' ', v.Modelo,' ', v.Placa) AS Vehiculo_Alquilado, CA.Descripcion_Categoria
From Alquiler A inner join  Cliente C on A.Id_Cliente = C.Id_Cliente 
				inner join  Detalle_Alquiler DT on A.Id_Alquiler = DT.Id_Alquiler
				inner join  Vehiculos V on DT.Id_Vehiculo = V.Id_Vehiculo
				inner join  Categoria CA on CA.Id_Categoria = V.Id_Categoria

--Total de cada alquiler (Usaremos la funcion fn_totalAlquiler)
SELECT A.Id_Alquiler,
       C.Nombre,
       dbo.fn_TotalAlquiler(A.Id_Alquiler) AS Total_Alquiler
FROM Alquiler A
INNER JOIN Cliente C ON C.Id_Cliente = A.Id_Cliente
ORDER BY A.Id_Alquiler;

--Clientes con más de 1 alquiler

SELECT C.Id_Cliente,
       C.Nombre,
       COUNT(A.Id_Alquiler) AS Cantidad_Alquileres
FROM Cliente C
INNER JOIN Alquiler A ON C.Id_Cliente = A.Id_Cliente
GROUP BY C.Id_Cliente, C.Nombre
HAVING COUNT(A.Id_Alquiler) > 1
ORDER BY Cantidad_Alquileres DESC, C.Nombre;

--Ingresos por categoría

select C.Id_Categoria, C.Descripcion_Categoria ,SUM(DT.Precio_dia * (DATEDIFF(day, A.Fecha_Inicio, A.Fecha_Fin))) AS Ingresos_por_Categoria
from Alquiler A inner join Detalle_Alquiler DT on A.Id_Alquiler = DT.Id_Alquiler
                inner join Vehiculos V on DT.Id_Vehiculo = V.Id_Vehiculo
                inner join Categoria C on V.Id_Categoria = C.Id_Categoria
group by C.Id_Categoria, C.Descripcion_Categoria
order by Ingresos_por_Categoria desc

--Vehículos que nunca se alquilaron
Select V.Id_Vehiculo, V.Marca , V.Modelo, V.Placa
From Vehiculos V left join Detalle_Alquiler DT on V.Id_Vehiculo = DT.Id_Vehiculo
where DT.Id_Vehiculo is null 

--Vehículos con precio mayor al promedio
Select distinct V.Id_Vehiculo, v.Marca ,v.Modelo, v.Placa, DT.Precio_dia
from Detalle_Alquiler DT inner join Vehiculos V on DT.Id_Vehiculo = V.Id_Vehiculo
Where DT.Precio_dia > (Select AVG(Precio_dia) from Detalle_Alquiler)
ORDER BY DT.Precio_dia desc, V.Id_Vehiculo;

--Alquileres vencidos sin devolver
Select  dt.Id_Alquiler, C.Nombre, dt.Precio_dia, A.Fecha_Inicio, A.Fecha_Fin, dt.Fecha_devolucion, 'Vencido' as Estado
From Alquiler A inner join Detalle_Alquiler DT on A.Id_Alquiler = DT.Id_Alquiler
                inner join Cliente C on A.Id_Cliente = C.Id_Cliente
Where A.Fecha_Fin < CAST(GETDATE() as date) and DT.Fecha_devolucion is null  

--Ingresos por categoría y estado, con subtotales

select C.Descripcion_Categoria, E.Descripcion_Estado ,
        SUM(DT.Precio_dia * (DATEDIFF(day, A.Fecha_Inicio, A.Fecha_Fin))) AS Ingresos_por_Categoria
from Alquiler A inner join Detalle_Alquiler DT on A.Id_Alquiler = DT.Id_Alquiler
                inner join Vehiculos V on DT.Id_Vehiculo = V.Id_Vehiculo
                inner join Categoria C on V.Id_Categoria = C.Id_Categoria
                inner join Estado E on  V.Id_Estado = E.Id_Estado
group by cube (C.Descripcion_Categoria, E.Descripcion_Estado)
order by C.Descripcion_Categoria desc

--numero 8 utilizando CASE WHEN GROUPING 
/*SELECT CASE WHEN GROUPING(C.Descripcion_Categoria) = 1 THEN 'TODAS' ELSE C.Descripcion_Categoria END AS Categoria,
       CASE WHEN GROUPING(E.Descripcion_Estado)    = 1 THEN 'TODOS' ELSE E.Descripcion_Estado    END AS Estado,
       SUM(DT.Precio_dia * DATEDIFF(DAY, A.Fecha_Inicio, A.Fecha_Fin)) AS Ingresos
FROM Alquiler A
INNER JOIN Detalle_Alquiler DT ON A.Id_Alquiler  = DT.Id_Alquiler
INNER JOIN Vehiculos V         ON DT.Id_Vehiculo = V.Id_Vehiculo
INNER JOIN Categoria C         ON V.Id_Categoria = C.Id_Categoria
INNER JOIN Estado E            ON V.Id_Estado    = E.Id_Estado
GROUP BY CUBE (C.Descripcion_Categoria, E.Descripcion_Estado)
ORDER BY GROUPING(C.Descripcion_Categoria), C.Descripcion_Categoria,
         GROUPING(E.Descripcion_Estado),    E.Descripcion_Estado;*/
