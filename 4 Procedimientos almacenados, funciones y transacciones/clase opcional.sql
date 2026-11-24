Use PROY_SIS_ALQ_AUT
Go

/*						Parametro de tipo tabla
Es una lista de filas que le pasas al procedimiento en una sola llamada.*/

--Paso 1 Crear el tipo (Una sola vez)
CREATE TYPE dbo.TipoVehiculoAlquiler AS TABLE (
	Id_Vehiculo INT NOT NULL,
	Precio_dia DECIMAl(10,2) NOT NULL,
	PRIMARY KEY (Id_Vehiculo)
);
Go
/*	Puntual: CREATE TYPE ... AS TABLE define la forma de la lista, como un molde. 
	Ahora es un objeto de la base de datos. La PRIMARY KEY impide que el mismo 
	vehículo aparezca dos veces en la lista.	
*/
--Paso 2 Un procedimiento que reciba 
CREATE PROCEDURE dbo.Sp_Demo_Lista
	@vehiculos dbo.TipoVehiculoAlquiler READONLY
AS
BEGIN 
	SELECT vh.Id_Vehiculo, vh.Precio_dia, v.Placa
	FROM @vehiculos vh inner join Vehiculos v on vh.Id_Vehiculo = v.Id_Vehiculo;
END;
Go

/*	Puntual: dentro del procedimiento, @Vehiculos se usa como una tabla:
	SELECT, JOIN, EXISTS. READONLY es obligatorio y significa que solo puedes leerla,
	no hacerle INSERT, UPDATE ni DELETE.*/

--Paso 3 llamarlo
DECLARE @Lista dbo.TipoVehiculoAlquiler
Insert into @Lista (Id_Vehiculo, Precio_dia) values (3, 110), (2, 85);
exec dbo.Sp_Demo_Lista @vehiculos = @Lista;

/*	

Puntual: DECLARE crea una variable con la forma del tipo, la llenas con INSERT, y se la entregas al procedimiento. Debe devolver las placas SEH951 y ADJ852.

Pruébalo, y luego borra la demo con DROP PROCEDURE dbo.sp_Demo_Lista;.

📓 Para tu cuaderno
CREATE TYPE ... AS TABLE define el molde, y el parámetro se declara con READONLY.
Dentro del procedimiento se trata como una tabla de solo lectura.
💡 Desde una aplicación .NET se envía con un DataTable como parámetro estructurado, y es el motivo por el que se ve tanto en la práctica.
⚠️ Para borrar o cambiar un tipo, antes hay que borrar los procedimientos que lo usan.*/