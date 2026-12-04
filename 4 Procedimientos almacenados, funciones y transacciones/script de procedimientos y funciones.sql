USE PROY_SIS_ALQ_AUT
Go


CREATE PROCEDURE sp_registrar_Alquiler 
		@Id_Cliente int,
		@Fecha_inicio date,
		@Fecha_fin date,
		@vehiculo dbo.tipoVehiculoAlquiler READONLY
AS
	BEGIN
		SET NOCOUNT ON;
			BEGIN TRY
				BEGIN TRANSACTION;
							IF EXISTS (
							SELECT 1
							FROM @vehiculo l
							INNER JOIN Vehiculos v ON v.Id_Vehiculo = l.Id_Vehiculo
							INNER JOIN Estado e    ON e.Id_Estado   = v.Id_Estado
							WHERE e.Descripcion_Estado <> 'Disponible'
							)
							THROW 50001, 'Hay vehículos que no están disponibles', 1;

							IF NOT EXISTS (SELECT 1 FROM @vehiculo)
							THROW 50002, 'Debe indicar al menos un vehículo', 1;

							-- B) Crear el alquiler
							INSERT INTO Alquiler (Id_Cliente, Fecha_Inicio, Fecha_Fin)
							VALUES (@Id_Cliente, @Fecha_inicio, @Fecha_fin);

							DECLARE @IdAlquiler INT = SCOPE_IDENTITY();   -- guarda el id que acaba de generarse

							-- C) Agregar el vehículo a ese alquiler
							INSERT INTO Detalle_Alquiler (Id_Alquiler, Id_Vehiculo, Precio_dia)
							SELECT @IdAlquiler, id_vehiculo, Precio_dia
							from @vehiculo;

							-- D) Pasar el vehículo a Alquilado
							UPDATE Vehiculos
							SET Id_Estado = (SELECT Id_Estado FROM Estado WHERE Descripcion_Estado = 'Alquilado')
							WHERE Id_Vehiculo in (select Id_Vehiculo from @vehiculo)

				COMMIT TRANSACTION;
			END TRY
			BEGIN CATCH 
				IF @@TRANCOUNT > 0 rollback transaction;
				THROW;
			END CATCH
	END;
GO

--PRUEBA 1
BEGIN TRANSACTION;

UPDATE Vehiculos SET Id_Estado = 1 WHERE Id_Vehiculo = 2;   -- solo para la prueba

DECLARE @Lista dbo.TipoVehiculoAlquiler;
INSERT INTO @Lista (Id_Vehiculo, Precio_dia) VALUES (2, 85), (3, 110);

EXEC dbo.sp_registrar_Alquiler @Id_Cliente = 1, @Fecha_inicio = '2026-10-24',
     @Fecha_fin = '2026-10-27', @vehiculo = @Lista;

SELECT * FROM Detalle_Alquiler WHERE Id_Alquiler = (SELECT MAX(Id_Alquiler) FROM Alquiler);
SELECT Id_Vehiculo, Id_Estado FROM Vehiculos WHERE Id_Vehiculo IN (2, 3);

ROLLBACK TRANSACTION;

-- Prueba 2: vehículo no disponible (el 1 está alquilado)
DECLARE @L5 dbo.TipoVehiculoAlquiler;
INSERT INTO @L5 VALUES (3, 110), (999, 100);   -- el 999 no existe
EXEC dbo.sp_registrar_Alquiler 1, '2026-10-24', '2026-10-27', @L5;

-- Prueba 3: lista vacía
DECLARE @L3 dbo.TipoVehiculoAlquiler;
EXEC dbo.sp_registrar_Alquiler 1, '2026-10-24', '2026-10-27', @L3;

-- Prueba 4: fechas invertidas (el vehículo 3 sí está disponible)
DECLARE @L4 dbo.TipoVehiculoAlquiler;
INSERT INTO @L4 VALUES (3, 110);
EXEC dbo.sp_registrar_Alquiler 1, '2026-10-27', '2026-10-24', @L4;

SELECT COUNT(*) AS Alquileres FROM Alquiler;   -- debe ser 8
SELECT Id_Vehiculo, Id_Estado FROM Vehiculos;

--CREANDO FUNCION fn_TotalAlquiler
CREATE FUNCTION dbo.fn_TotalAlquiler (@Id_Alquiler INT)   -- recibe el alquiler
RETURNS DECIMAL(12,2)                                      -- devuelve UN número
AS
BEGIN
    DECLARE @Total DECIMAL(12,2);

    SELECT @Total = SUM(d.Precio_dia) * DATEDIFF(DAY, a.Fecha_Inicio, a.Fecha_Fin)
    FROM Alquiler a
    INNER JOIN Detalle_Alquiler d ON d.Id_Alquiler = a.Id_Alquiler
    WHERE a.Id_Alquiler = @Id_Alquiler
    GROUP BY a.Fecha_Inicio, a.Fecha_Fin;

    RETURN @Total;
END;
GO
--probando
select dbo.fn_TotalAlquiler(1) as TotalAlquiler_1



--Creando sp_DevolverVehiculo
CREATE PROCEDURE dbo.sp_DevolverVehiculo
    @Id_Alquiler      INT,
    @Id_Vehiculo      INT,
    @Fecha_Devolucion DATE
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
			 -- 1) La línea debe existir y no estar ya devuelta
			IF NOT EXISTS (SELECT 1 FROM Detalle_Alquiler
						   WHERE Id_Alquiler = @Id_Alquiler
							 AND Id_Vehiculo = @Id_Vehiculo
							 AND Fecha_devolucion IS NULL)
				THROW 50003, 'Ese vehículo no está pendiente de devolución en ese alquiler', 1;

			-- 2) La fecha no puede ser anterior al inicio del alquiler
			IF @Fecha_Devolucion < (SELECT Fecha_Inicio FROM Alquiler WHERE Id_Alquiler = @Id_Alquiler)
				THROW 50004, 'La fecha de devolución es anterior al inicio del alquiler', 1;

			-- 3) Registrar la devolución en el detalle
			UPDATE Detalle_Alquiler
			SET Fecha_devolucion = @Fecha_Devolucion
			WHERE Id_Alquiler = @Id_Alquiler AND Id_Vehiculo = @Id_Vehiculo;

			-- 4) El vehículo vuelve a estar disponible
			UPDATE Vehiculos
			SET Id_Estado = (SELECT Id_Estado FROM Estado WHERE Descripcion_Estado = 'Disponible')
			WHERE Id_Vehiculo = @Id_Vehiculo;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

--probando sp_devolverVehiculo
BEGIN TRANSACTION;
EXEC dbo.sp_DevolverVehiculo @Id_Alquiler = 7, @Id_Vehiculo = 4, @Fecha_Devolucion = '2026-10-24';
SELECT * FROM Detalle_Alquiler WHERE Id_Alquiler = 7;                 -- ya tiene fecha
SELECT Id_Vehiculo, Id_Estado FROM Vehiculos WHERE Id_Vehiculo = 4;   -- debe pasar a 1
ROLLBACK TRANSACTION;

--creando vw_AlquileresActivos
CREATE VIEW dbo.vw_AlquileresActivos AS
SELECT a.Id_Alquiler, c.Nombre AS Cliente, a.Fecha_Inicio, a.Fecha_Fin,
       v.Placa, d.Precio_dia
FROM Alquiler a
INNER JOIN Cliente c          ON c.Id_Cliente   = a.Id_Cliente
INNER JOIN Detalle_Alquiler d ON d.Id_Alquiler  = a.Id_Alquiler
INNER JOIN Vehiculos v        ON v.Id_Vehiculo  = d.Id_Vehiculo
WHERE d.Fecha_devolucion IS NULL;
GO

--probando vw_AquileresActivos
Select * from dbo.vw_AlquileresActivos

select v.Marca, dt.Precio_dia, dt.Id_Alquiler from Detalle_Alquiler dt inner join Vehiculos v on dt.Id_Vehiculo= v.Id_Vehiculo

--Creando trigger de auditoria
create table LogPrecios (
		IdLog int identity (1,1) primary key,
		IdAlquiler int,
		IdVehiculo int,
		PrecioAnterior decimal(10,2),
		PrecioNuevo decimal(10,2),
		FechaCambio datetime2 default getdate()
)


Create Trigger trg_Cambio_PreciosxDia 
on Detalle_Alquiler
After UPDATE
AS 
BEGIN 
	Set nocount on;
		if update (precio_dia)
			Begin 
				insert into LogPrecios (IdAlquiler, IdVehiculo, PrecioAnterior, PrecioNuevo)
				select i.Id_Alquiler, i.Id_Vehiculo, d.Precio_dia, i.Precio_dia
				from inserted i inner join deleted d on i.Id_Alquiler = d.Id_Alquiler and i.Id_Vehiculo = d.Id_Vehiculo
				where ISNULL(i.Precio_dia, -1) <> ISNULL(d.Precio_dia, -1)
			end
end

--probando
update Detalle_Alquiler
set Precio_dia = 90
where Id_Alquiler = 1 and Id_Vehiculo = 2

select * from Detalle_Alquiler
Select * from LogPrecios

SELECT name, type_desc FROM sys.objects
WHERE name IN ('fn_TotalAlquiler','sp_DevolverVehiculo','vw_AlquileresActivos',
               'sp_registrar_Alquiler','trg_Cambio_PreciosxDia');


