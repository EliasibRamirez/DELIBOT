/* ============================================================
   DELIBOT - SCRIPT SQL DEFINITIVO Y LIMPIO PARA RELEVO
   Fecha de generación: 2026-07-01

   USO:
   1) Ejecutar completo en SSMS.
   2) Si trabajan en otra BD, cambiar solamente la linea USE.
   3) Este script deja robots y casilleros libres para asignación en tiempo real.
   4) CarritoCompra, CarritoProducto, casilleros ocupados y robots con pedido se mantienen vacíos para no romper la lógica del programa.

   Credenciales demo:
   Admin:   DNI 00000000 / admin123 / nivel 1
   Cliente: DNI 22222222 / cliente123 / RFID 5C147F3C
   Cliente con favoritos: DNI 99999999 / favorito123 / RFID 5C147F3C
   ============================================================ */

USE [bd1inf53_L11_20232382];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

/* ---------- TABLAS BASE ---------- */
IF OBJECT_ID('dbo.Usuario','U') IS NULL
CREATE TABLE dbo.Usuario(
 idUsuario INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
 nombre VARCHAR(80) NOT NULL,
 apellidos VARCHAR(120) NOT NULL,
 dni CHAR(8) NOT NULL UNIQUE,
 correo VARCHAR(120) NOT NULL,
 telefono VARCHAR(20) NOT NULL,
 tipoUsuario VARCHAR(20) NOT NULL CHECK (tipoUsuario IN ('Administrador','Cliente'))
);
GO

IF OBJECT_ID('dbo.Cliente','U') IS NULL
CREATE TABLE dbo.Cliente(
 idCliente INT NOT NULL PRIMARY KEY,
 idUsuario INT NOT NULL UNIQUE,
 tarjetaRFID VARCHAR(50) NULL,
 direccion VARCHAR(200) NOT NULL,
 frecuenciaCompra INT NOT NULL DEFAULT 0
);
GO

IF OBJECT_ID('dbo.Administrador','U') IS NULL
CREATE TABLE dbo.Administrador(
 idAdministrador INT NOT NULL PRIMARY KEY,
 idUsuario INT NOT NULL UNIQUE,
 nivel INT NOT NULL CHECK (nivel IN (1,2,3)),
 turno VARCHAR(30) NOT NULL CHECK (turno IN ('Manana','Tarde','Noche')),
 ultimaAccion VARCHAR(200) NULL,
 permisos VARCHAR(500) NULL
);
GO

IF OBJECT_ID('dbo.CuentaUsuario','U') IS NULL
CREATE TABLE dbo.CuentaUsuario(
 idCuenta INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
 idUsuario INT NOT NULL UNIQUE,
 contrasena VARCHAR(100) NOT NULL,
 estado VARCHAR(20) NOT NULL CHECK (estado IN ('Activa','Suspendida','Bloqueada')),
 sesionActiva BIT NOT NULL DEFAULT 0,
 fechaUltimoAcceso DATETIME NULL,
 motivoSuspension VARCHAR(200) NULL
);
GO

/* Quita UNIQUE viejo sobre RFID para que todos usen la tarjeta demo. */
DECLARE @dropRFID NVARCHAR(MAX)=N'';
SELECT @dropRFID = @dropRFID + N'ALTER TABLE dbo.Cliente DROP CONSTRAINT '+QUOTENAME(kc.name)+N';'
FROM sys.key_constraints kc
JOIN sys.index_columns ic ON kc.parent_object_id=ic.object_id AND kc.unique_index_id=ic.index_id
JOIN sys.columns c ON ic.object_id=c.object_id AND ic.column_id=c.column_id
WHERE kc.parent_object_id=OBJECT_ID('dbo.Cliente') AND kc.type='UQ' AND c.name='tarjetaRFID';
IF @dropRFID<>N'' EXEC sp_executesql @dropRFID;
GO

SET IDENTITY_INSERT dbo.Usuario ON;
MERGE dbo.Usuario AS D
USING (VALUES
 (1,'Admin','Principal Delibot','00000000','admin.principal@delibot.com','900000001','Administrador'),
 (2,'Valeria','Torres Salazar','11111111','valeria.torres@delibot.com','900000002','Administrador'),
 (3,'Miguel','Arias Paredes','33333333','miguel.arias@delibot.com','900000003','Administrador'),
 (4,'Carlos','Ramirez Lopez','22222222','carlos.ramirez@demo.com','955222222','Cliente'),
 (5,'Maria Fernanda','Lopez Torres','44444444','mlopez@empresa.com','955444444','Cliente'),
 (6,'Renzo Gabriel','Vargas Salas','55555555','rvargas@empresa.com','955555555','Cliente'),
 (7,'Lucia Andrea','Flores Diaz','66666666','lflores@empresa.com','955666666','Cliente'),
 (8,'Diego Alonso','Mendoza Rivas','77777777','dmendoza@empresa.com','955777777','Cliente'),
 (9,'Camila Sofia','Rojas Castillo','88888888','crojas@empresa.com','955888888','Cliente'),
 (10,'Sofia Alessandra','Navarro Campos','99999999','sofia.navarro@demo.com','955999999','Cliente')
) AS S(idUsuario,nombre,apellidos,dni,correo,telefono,tipoUsuario)
ON D.idUsuario=S.idUsuario
WHEN MATCHED THEN UPDATE SET nombre=S.nombre,apellidos=S.apellidos,dni=S.dni,correo=S.correo,telefono=S.telefono,tipoUsuario=S.tipoUsuario
WHEN NOT MATCHED THEN INSERT(idUsuario,nombre,apellidos,dni,correo,telefono,tipoUsuario)
VALUES(S.idUsuario,S.nombre,S.apellidos,S.dni,S.correo,S.telefono,S.tipoUsuario);
SET IDENTITY_INSERT dbo.Usuario OFF;
GO

MERGE dbo.Administrador AS D
USING (VALUES
 (1,1,1,'Manana','Administrador principal corregido para demo final','Usuarios, Productos y catalogo, Inventario, Pedidos, Pagos, Operaciones, Casilleros, Robots, Incidencias, Reportes'),
 (2,2,2,'Tarde','Gestion operativa de tiendas y pedidos','Productos, catalogos, inventario, casilleros, robots y reportes'),
 (3,3,3,'Noche','Supervision de soporte e incidencias','Consulta de pedidos, incidencias y reportes')
) AS S(idAdministrador,idUsuario,nivel,turno,ultimaAccion,permisos)
ON D.idAdministrador=S.idAdministrador
WHEN MATCHED THEN UPDATE SET idUsuario=S.idUsuario,nivel=S.nivel,turno=S.turno,ultimaAccion=S.ultimaAccion,permisos=S.permisos
WHEN NOT MATCHED THEN INSERT(idAdministrador,idUsuario,nivel,turno,ultimaAccion,permisos)
VALUES(S.idAdministrador,S.idUsuario,S.nivel,S.turno,S.ultimaAccion,S.permisos);
GO

MERGE dbo.Cliente AS D
USING (VALUES
 (4,4,'5C147F3C','Av. Javier Prado Este 1234, San Isidro, Lima',8),
 (5,5,'5C147F3C','Calle Los Alamos 245, Santiago de Surco, Lima',5),
 (6,6,'5C147F3C','Jr. Las Magnolias 456, Miraflores, Lima',3),
 (7,7,'5C147F3C','Av. La Marina 1890, Pueblo Libre, Lima',6),
 (8,8,'5C147F3C','Calle Central 789, San Borja, Lima',2),
 (9,9,'5C147F3C','Av. Universitaria 1801, San Miguel, Lima',4),
 (10,10,'5C147F3C','Av. Caminos del Inca 1500, Santiago de Surco, Lima',7)
) AS S(idCliente,idUsuario,tarjetaRFID,direccion,frecuenciaCompra)
ON D.idCliente=S.idCliente
WHEN MATCHED THEN UPDATE SET idUsuario=S.idUsuario,tarjetaRFID=S.tarjetaRFID,direccion=S.direccion,frecuenciaCompra=S.frecuenciaCompra
WHEN NOT MATCHED THEN INSERT(idCliente,idUsuario,tarjetaRFID,direccion,frecuenciaCompra)
VALUES(S.idCliente,S.idUsuario,S.tarjetaRFID,S.direccion,S.frecuenciaCompra);
GO

MERGE dbo.CuentaUsuario AS D
USING (VALUES
 (1,'admin123','Activa',0,NULL,''),
 (2,'operador123','Activa',0,NULL,''),
 (3,'soporte123','Activa',0,NULL,''),
 (4,'cliente123','Activa',0,NULL,''),
 (5,'cliente456','Activa',0,NULL,''),
 (6,'cliente789','Activa',0,NULL,''),
 (7,'cliente321','Activa',0,NULL,''),
 (8,'cliente654','Activa',0,NULL,''),
 (9,'cliente987','Activa',0,NULL,''),
 (10,'favorito123','Activa',0,NULL,'')
) AS S(idUsuario,contrasena,estado,sesionActiva,fechaUltimoAcceso,motivoSuspension)
ON D.idUsuario=S.idUsuario
WHEN MATCHED THEN UPDATE SET contrasena=S.contrasena,estado=S.estado,sesionActiva=S.sesionActiva,fechaUltimoAcceso=S.fechaUltimoAcceso,motivoSuspension=S.motivoSuspension
WHEN NOT MATCHED THEN INSERT(idUsuario,contrasena,estado,sesionActiva,fechaUltimoAcceso,motivoSuspension)
VALUES(S.idUsuario,S.contrasena,S.estado,S.sesionActiva,S.fechaUltimoAcceso,S.motivoSuspension);
GO

/* ---------- TIENDAS, ESTACIONES Y CASILLEROS ---------- */
IF OBJECT_ID('dbo.Tienda','U') IS NULL
CREATE TABLE dbo.Tienda(idTienda INT IDENTITY(1,1) NOT NULL PRIMARY KEY,nombre VARCHAR(100) NOT NULL,pisoTienda INT NOT NULL,pabellonTienda INT NOT NULL,tiendaAbierta BIT NOT NULL DEFAULT 0,horaApertura VARCHAR(20) NULL,horaCierre VARCHAR(20) NULL);
GO
IF OBJECT_ID('dbo.EstacionEntrega','U') IS NULL
CREATE TABLE dbo.EstacionEntrega(idEstacionEntrega INT IDENTITY(1,1) NOT NULL PRIMARY KEY,idTienda INT NOT NULL,numEstacionEntrega VARCHAR(50) NOT NULL,habilitado BIT NOT NULL DEFAULT 1,idUltimoRobotDeposito INT NULL,nombreTienda VARCHAR(100) NULL,saturado BIT NOT NULL DEFAULT 0,capacidadTotal INT NOT NULL DEFAULT 0,casillerosOcupados INT NOT NULL DEFAULT 0);
GO
IF OBJECT_ID('dbo.Casillero','U') IS NULL
CREATE TABLE dbo.Casillero(idCasillero INT IDENTITY(1,1) NOT NULL PRIMARY KEY,idEstacionEntrega INT NOT NULL,idTienda INT NOT NULL,idPedidoAsignado INT NULL,ocupado BIT NOT NULL DEFAULT 0,habilitado BIT NOT NULL DEFAULT 1,tiempoRecojo DATETIME NULL);
GO

SET IDENTITY_INSERT dbo.Tienda ON;
MERGE dbo.Tienda AS D
USING (VALUES
 (1,'Tech Store Delibot',1,3,1,'08:00 AM','10:00 PM'),
 (2,'Libreria Central',2,1,1,'09:00 AM','08:00 PM'),
 (3,'Mini Market Campus',1,2,1,'08:30 AM','09:30 PM')
) AS S(idTienda,nombre,pisoTienda,pabellonTienda,tiendaAbierta,horaApertura,horaCierre)
ON D.idTienda=S.idTienda
WHEN MATCHED THEN UPDATE SET nombre=S.nombre,pisoTienda=S.pisoTienda,pabellonTienda=S.pabellonTienda,tiendaAbierta=S.tiendaAbierta,horaApertura=S.horaApertura,horaCierre=S.horaCierre
WHEN NOT MATCHED THEN INSERT(idTienda,nombre,pisoTienda,pabellonTienda,tiendaAbierta,horaApertura,horaCierre)
VALUES(S.idTienda,S.nombre,S.pisoTienda,S.pabellonTienda,S.tiendaAbierta,S.horaApertura,S.horaCierre);
SET IDENTITY_INSERT dbo.Tienda OFF;
GO

SET IDENTITY_INSERT dbo.EstacionEntrega ON;
MERGE dbo.EstacionEntrega AS D
USING (VALUES
 (1,1,'EST-TECH-01',1,NULL,'Tech Store Delibot',0,4,0),
 (2,1,'EST-TECH-02',1,NULL,'Tech Store Delibot',0,4,0),
 (3,2,'EST-LIB-01',1,NULL,'Libreria Central',0,4,0),
 (4,2,'EST-LIB-02',1,NULL,'Libreria Central',0,4,0),
 (5,3,'EST-MARKET-01',1,NULL,'Mini Market Campus',0,4,0),
 (6,3,'EST-MARKET-02',1,NULL,'Mini Market Campus',0,4,0)
) AS S(idEstacionEntrega,idTienda,numEstacionEntrega,habilitado,idUltimoRobotDeposito,nombreTienda,saturado,capacidadTotal,casillerosOcupados)
ON D.idEstacionEntrega=S.idEstacionEntrega
WHEN MATCHED THEN UPDATE SET idTienda=S.idTienda,numEstacionEntrega=S.numEstacionEntrega,habilitado=S.habilitado,idUltimoRobotDeposito=S.idUltimoRobotDeposito,nombreTienda=S.nombreTienda,saturado=S.saturado,capacidadTotal=S.capacidadTotal,casillerosOcupados=S.casillerosOcupados
WHEN NOT MATCHED THEN INSERT(idEstacionEntrega,idTienda,numEstacionEntrega,habilitado,idUltimoRobotDeposito,nombreTienda,saturado,capacidadTotal,casillerosOcupados)
VALUES(S.idEstacionEntrega,S.idTienda,S.numEstacionEntrega,S.habilitado,S.idUltimoRobotDeposito,S.nombreTienda,S.saturado,S.capacidadTotal,S.casillerosOcupados);
SET IDENTITY_INSERT dbo.EstacionEntrega OFF;
GO

UPDATE dbo.Casillero SET idPedidoAsignado=NULL,ocupado=0,habilitado=1,tiempoRecojo=NULL;
SET IDENTITY_INSERT dbo.Casillero ON;
MERGE dbo.Casillero AS D
USING (VALUES
 (1,1,1,NULL,0,1,NULL),(2,1,1,NULL,0,1,NULL),(3,1,1,NULL,0,1,NULL),(4,1,1,NULL,0,1,NULL),
 (5,2,1,NULL,0,1,NULL),(6,2,1,NULL,0,1,NULL),(7,2,1,NULL,0,1,NULL),(8,2,1,NULL,0,1,NULL),
 (9,3,2,NULL,0,1,NULL),(10,3,2,NULL,0,1,NULL),(11,3,2,NULL,0,1,NULL),(12,3,2,NULL,0,1,NULL),
 (13,4,2,NULL,0,1,NULL),(14,4,2,NULL,0,1,NULL),(15,4,2,NULL,0,1,NULL),(16,4,2,NULL,0,1,NULL),
 (17,5,3,NULL,0,1,NULL),(18,5,3,NULL,0,1,NULL),(19,5,3,NULL,0,1,NULL),(20,5,3,NULL,0,1,NULL),
 (21,6,3,NULL,0,1,NULL),(22,6,3,NULL,0,1,NULL),(23,6,3,NULL,0,1,NULL),(24,6,3,NULL,0,1,NULL)
) AS S(idCasillero,idEstacionEntrega,idTienda,idPedidoAsignado,ocupado,habilitado,tiempoRecojo)
ON D.idCasillero=S.idCasillero
WHEN MATCHED THEN UPDATE SET idEstacionEntrega=S.idEstacionEntrega,idTienda=S.idTienda,idPedidoAsignado=S.idPedidoAsignado,ocupado=S.ocupado,habilitado=S.habilitado,tiempoRecojo=S.tiempoRecojo
WHEN NOT MATCHED THEN INSERT(idCasillero,idEstacionEntrega,idTienda,idPedidoAsignado,ocupado,habilitado,tiempoRecojo)
VALUES(S.idCasillero,S.idEstacionEntrega,S.idTienda,S.idPedidoAsignado,S.ocupado,S.habilitado,S.tiempoRecojo);
SET IDENTITY_INSERT dbo.Casillero OFF;
GO

/* ---------- PRODUCTOS, STOCK, INVENTARIO, CATALOGO ---------- */
IF OBJECT_ID('dbo.Categoria','U') IS NULL
CREATE TABLE dbo.Categoria(IdCategoria INT NOT NULL PRIMARY KEY,NombreCategoria NVARCHAR(100) NOT NULL,Descripcion NVARCHAR(300) NOT NULL,Activa BIT NOT NULL DEFAULT 1);
GO
MERGE dbo.Categoria AS D USING (VALUES
 (1,N'Tecnologia',N'Accesorios, computo y dispositivos electronicos',1),(2,N'Electrohogar',N'Equipos pequenos para casa y uso diario',1),(3,N'Libreria',N'Utiles, libros y materiales academicos',1),(4,N'Abarrotes',N'Productos de consumo basico para el hogar',1),(5,N'Bebidas',N'Bebidas familiares y personales',1),(6,N'Snacks',N'Galletas, golosinas y productos de consumo rapido',1),(7,N'Limpieza',N'Limpieza del hogar y cuidado personal',1),(8,N'Frutas y Verduras',N'Productos frescos seleccionados',1),(9,N'Lacteos',N'Leche, derivados y productos lacteos',1),(10,N'Golosinas',N'Chocolates, dulces y productos personales',1),(11,N'Frutas',N'Frutas frescas para consumo diario',1),(12,N'Panaderia',N'Panes y productos de panaderia',1)
) AS S(IdCategoria,NombreCategoria,Descripcion,Activa) ON D.IdCategoria=S.IdCategoria
WHEN MATCHED THEN UPDATE SET NombreCategoria=S.NombreCategoria,Descripcion=S.Descripcion,Activa=S.Activa
WHEN NOT MATCHED THEN INSERT(IdCategoria,NombreCategoria,Descripcion,Activa) VALUES(S.IdCategoria,S.NombreCategoria,S.Descripcion,S.Activa);
GO

IF OBJECT_ID('dbo.Productos','U') IS NULL
CREATE TABLE dbo.Productos(ProductoId INT NOT NULL PRIMARY KEY,Categoria NVARCHAR(100) NOT NULL,Nombre NVARCHAR(150) NOT NULL,UnidadMedida NVARCHAR(50) NOT NULL,Precio DECIMAL(10,2) NOT NULL,Descripcion NVARCHAR(500) NOT NULL,Peso DECIMAL(10,2) NOT NULL,FechaVencimiento DATETIME NOT NULL,esOrganico BIT NOT NULL);
GO
IF OBJECT_ID('dbo.Favoritos','U') IS NULL
CREATE TABLE dbo.Favoritos(FavoritoId INT NOT NULL PRIMARY KEY,ClienteId INT NOT NULL,ProductoId INT NOT NULL,FechaAgregado DATETIME NOT NULL,Active BIT NOT NULL DEFAULT 1,PriceAlertActive BIT NOT NULL DEFAULT 0,PrecioObjetivo DECIMAL(10,2) NOT NULL DEFAULT 0,EstadoAlerta NVARCHAR(50) NOT NULL DEFAULT N'Normal');
GO
IF OBJECT_ID('dbo.CatalogoProducto','U') IS NOT NULL DELETE FROM dbo.CatalogoProducto;
IF OBJECT_ID('dbo.Favoritos','U') IS NOT NULL DELETE FROM dbo.Favoritos;
IF OBJECT_ID('dbo.Stock','U') IS NOT NULL DELETE FROM dbo.Stock;
DELETE FROM dbo.Productos;
GO
MERGE dbo.Productos AS D
USING (VALUES
(1001,N'Tecnologia',N'Audifonos Bluetooth UrbanSound',N'Unidad',CAST(89.90 AS DECIMAL(10,2)),N'Audifonos inalambricos con microfono, estuche compacto y carga rapida',CAST(0.06 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1002,N'Tecnologia',N'Laptop Lenovo IdeaPad 15',N'Unidad',CAST(2299.00 AS DECIMAL(10,2)),N'Laptop Core i5 para clases, trabajo ligero y videollamadas',CAST(1.65 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1003,N'Tecnologia',N'Mouse Inalambrico Logitech M170',N'Unidad',CAST(49.90 AS DECIMAL(10,2)),N'Mouse compacto de buena precision para laptop y oficina diaria',CAST(0.08 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1004,N'Tecnologia',N'Smartphone Xiaomi Redmi Note',N'Unidad',CAST(799.00 AS DECIMAL(10,2)),N'Celular Android con buena bateria, camara nitida y pantalla amplia',CAST(0.19 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1005,N'Tecnologia',N'Teclado Mecanico Redragon Kumara',N'Unidad',CAST(179.90 AS DECIMAL(10,2)),N'Teclado mecanico compacto con iluminacion para estudio y juegos',CAST(0.88 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1006,N'Electrohogar',N'Licuadora Oster 1.5 Litros',N'Unidad',CAST(189.90 AS DECIMAL(10,2)),N'Licuadora familiar con vaso resistente y motor de varias velocidades',CAST(2.10 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1007,N'Tecnologia',N'Power Bank Xiaomi 10000mAh',N'Unidad',CAST(99.90 AS DECIMAL(10,2)),N'Bateria portatil de carga rapida para celular y audifonos',CAST(0.25 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1008,N'Tecnologia',N'Parlante Bluetooth JBL Go',N'Unidad',CAST(139.90 AS DECIMAL(10,2)),N'Parlante compacto con sonido claro para habitacion y reuniones pequenas',CAST(0.21 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1009,N'Tecnologia',N'Cable USB C Carga Rapida',N'Unidad',CAST(19.90 AS DECIMAL(10,2)),N'Cable reforzado para carga rapida y transferencia de datos',CAST(0.05 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1010,N'Tecnologia',N'Memoria USB Kingston 64GB',N'Unidad',CAST(32.90 AS DECIMAL(10,2)),N'Memoria portatil para trabajos, fotos y archivos universitarios',CAST(0.02 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1011,N'Tecnologia',N'Camara Web Full HD',N'Unidad',CAST(119.90 AS DECIMAL(10,2)),N'Camara web con microfono integrado para reuniones y clases virtuales',CAST(0.14 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1012,N'Electrohogar',N'Hervidor Electrico 1.7L',N'Unidad',CAST(79.90 AS DECIMAL(10,2)),N'Hervidor rapido de acero para agua caliente diaria',CAST(0.95 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2001,N'Libreria',N'Cuaderno A4 Universitario Justus',N'Unidad',CAST(12.90 AS DECIMAL(10,2)),N'Cuaderno anillado de cien hojas para cursos universitarios diarios',CAST(0.35 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2002,N'Libreria',N'Lapicero Faber Castell Azul',N'Unidad',CAST(2.50 AS DECIMAL(10,2)),N'Lapicero azul de tinta suave para escritura continua',CAST(0.01 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2003,N'Libreria',N'Resaltadores Pastel Stabilo',N'Unidad',CAST(6.90 AS DECIMAL(10,2)),N'Resaltador pastel de punta suave para apuntes y separatas',CAST(0.02 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2004,N'Libreria',N'Mochila Universitaria PortaLaptop',N'Unidad',CAST(89.90 AS DECIMAL(10,2)),N'Mochila resistente con compartimento para laptop y utiles diarios',CAST(0.85 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2005,N'Libreria',N'Calculadora Cientifica Casio',N'Unidad',CAST(79.90 AS DECIMAL(10,2)),N'Calculadora cientifica para algebra, fisica y cursos de ingenieria',CAST(0.12 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2006,N'Libreria',N'Libro Bolsillo Lectura Clasica',N'Unidad',CAST(24.90 AS DECIMAL(10,2)),N'Libro compacto de lectura ligera para trayectos y descanso',CAST(0.22 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2007,N'Libreria',N'Cartuchera Escolar Negra',N'Unidad',CAST(14.90 AS DECIMAL(10,2)),N'Cartuchera de tela para lapiceros, resaltadores y accesorios',CAST(0.08 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2008,N'Libreria',N'Papel Bond A4 500 Hojas',N'Unidad',CAST(18.90 AS DECIMAL(10,2)),N'Resma de papel bond para impresiones, tareas y fotocopias',CAST(2.30 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2009,N'Libreria',N'Corrector Liquido Artesco',N'Unidad',CAST(4.50 AS DECIMAL(10,2)),N'Corrector liquido de secado rapido para trabajos escritos',CAST(0.03 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2010,N'Libreria',N'Regla Plastica 30cm',N'Unidad',CAST(2.90 AS DECIMAL(10,2)),N'Regla transparente para trazos escolares y dibujos tecnicos basicos',CAST(0.03 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2011,N'Libreria',N'Archivador Lomo Ancho',N'Unidad',CAST(13.90 AS DECIMAL(10,2)),N'Archivador resistente para documentos de cursos y oficinas pequenas',CAST(0.45 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2012,N'Libreria',N'Silicona Liquida 250ml',N'Mililitro',CAST(8.90 AS DECIMAL(10,2)),N'Silicona liquida para manualidades, maquetas y reparaciones simples',CAST(250.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(3001,N'Abarrotes',N'Arroz Costeno Bolsa 5kg',N'Kilogramo',CAST(24.90 AS DECIMAL(10,2)),N'Arroz familiar de grano rendidor para menu diario peruano',CAST(5.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-08-15',120),CONVERT(BIT,0)),
(3002,N'Snacks',N'Galletas Oreo Personal',N'Gramo',CAST(3.50 AS DECIMAL(10,2)),N'Galletas dulces personales para lonchera, oficina o descanso rapido',CAST(36.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-08-20',120),CONVERT(BIT,0)),
(3003,N'Bebidas',N'Gaseosa Inca Kola 1.5L',N'Litro',CAST(8.50 AS DECIMAL(10,2)),N'Gaseosa familiar clasica para almuerzo, reuniones y lonchera',CAST(1.50 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-04-15',120),CONVERT(BIT,0)),
(3004,N'Limpieza',N'Detergente Bolivar 2kg',N'Kilogramo',CAST(18.90 AS DECIMAL(10,2)),N'Detergente rendidor para lavado de ropa diaria en casa',CAST(2.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2028-01-15',120),CONVERT(BIT,0)),
(3005,N'Lacteos',N'Leche Gloria Entera 1L',N'Litro',CAST(6.20 AS DECIMAL(10,2)),N'Leche entera de caja para desayuno y preparaciones caseras',CAST(1.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2026-12-25',120),CONVERT(BIT,0)),
(3006,N'Abarrotes',N'Aceite Primor 1L',N'Litro',CAST(9.90 AS DECIMAL(10,2)),N'Aceite vegetal para frituras, aderezos y cocina cotidiana peruana',CAST(1.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-10-10',120),CONVERT(BIT,0)),
(3007,N'Golosinas',N'Chocolate Sublime Personal',N'Gramo',CAST(2.50 AS DECIMAL(10,2)),N'Chocolate personal para antojo rapido y complemento de lonchera',CAST(30.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-09-18',120),CONVERT(BIT,0)),
(3008,N'Abarrotes',N'Azucar Rubia 1kg',N'Kilogramo',CAST(4.50 AS DECIMAL(10,2)),N'Azucar rubia para bebidas, postres y uso diario familiar',CAST(1.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-09-20',120),CONVERT(BIT,0)),
(3009,N'Abarrotes',N'Fideos Don Vittorio 500g',N'Gramo',CAST(4.20 AS DECIMAL(10,2)),N'Fideos largos para tallarines, sopas y comidas familiares',CAST(500.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-07-12',120),CONVERT(BIT,0)),
(3010,N'Frutas',N'Manzana Roja 1kg',N'Kilogramo',CAST(6.90 AS DECIMAL(10,2)),N'Manzana fresca seleccionada para lonchera y consumo diario',CAST(1.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2026-12-20',120),CONVERT(BIT,1)),
(3011,N'Panaderia',N'Pan de Molde 500g',N'Gramo',CAST(8.90 AS DECIMAL(10,2)),N'Pan familiar suave para sandwich, tostadas y desayunos rapidos',CAST(500.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2026-12-17',120),CONVERT(BIT,0)),
(3012,N'Bebidas',N'Agua San Luis 2.5L',N'Litro',CAST(3.90 AS DECIMAL(10,2)),N'Agua embotellada familiar para hidratacion diaria y reuniones',CAST(2.50 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-05-10',120),CONVERT(BIT,0)),
(1013,N'Tecnologia',N'Tablet Samsung Galaxy Tab A9',N'Unidad',CAST(599.90 AS DECIMAL(10,2)),N'Tablet portatil para clases, lectura digital y reuniones virtuales',CAST(0.37 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1014,N'Tecnologia',N'Monitor LG 24 Pulgadas Full HD',N'Unidad',CAST(499.90 AS DECIMAL(10,2)),N'Monitor para escritorio, programacion, diseno y estudio prolongado',CAST(3.10 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1015,N'Tecnologia',N'Cargador USB C 33W',N'Unidad',CAST(59.90 AS DECIMAL(10,2)),N'Cargador compacto de carga rapida para celulares compatibles',CAST(0.09 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(1016,N'Electrohogar',N'Freidora de Aire 3.5L',N'Unidad',CAST(249.90 AS DECIMAL(10,2)),N'Freidora de aire para preparaciones rapidas con menor uso de aceite',CAST(3.80 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2013,N'Libreria',N'Grapadora Metalica Mediana',N'Unidad',CAST(16.90 AS DECIMAL(10,2)),N'Grapadora resistente para oficina, tareas y documentos academicos',CAST(0.25 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2014,N'Libreria',N'Separadores Adhesivos Neon',N'Unidad',CAST(7.90 AS DECIMAL(10,2)),N'Separadores adhesivos para marcar apuntes, libros y documentos',CAST(0.04 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2015,N'Libreria',N'Libro Calculo Basico Universitario',N'Unidad',CAST(59.90 AS DECIMAL(10,2)),N'Texto de apoyo para limites, derivadas e integrales iniciales',CAST(0.72 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(2016,N'Libreria',N'Compas Metalico de Precision',N'Unidad',CAST(11.90 AS DECIMAL(10,2)),N'Compas para geometria, dibujo tecnico y trazos de precision',CAST(0.06 AS DECIMAL(10,2)),CONVERT(DATETIME,'2030-12-31',120),CONVERT(BIT,0)),
(3013,N'Abarrotes',N'Cafe Altomayo Molido 250g',N'Gramo',CAST(15.90 AS DECIMAL(10,2)),N'Cafe molido aromatico para desayuno y consumo diario',CAST(250.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-09-10',120),CONVERT(BIT,0)),
(3014,N'Lacteos',N'Yogurt Gloria Fresa 1L',N'Litro',CAST(7.50 AS DECIMAL(10,2)),N'Yogurt sabor fresa para desayuno, lonchera y merienda',CAST(1.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2026-12-28',120),CONVERT(BIT,0)),
(3015,N'Snacks',N'Papas Lays Clasicas 150g',N'Gramo',CAST(6.90 AS DECIMAL(10,2)),N'Snack salado familiar para reuniones y consumo rapido',CAST(150.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2027-06-15',120),CONVERT(BIT,0)),
(3016,N'Limpieza',N'Jabon Liquido Antibacterial 500ml',N'Mililitro',CAST(10.90 AS DECIMAL(10,2)),N'Jabon liquido para higiene diaria y lavado de manos',CAST(500.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2028-03-20',120),CONVERT(BIT,0)),
(3017,N'Frutas',N'Platano de Seda 1kg',N'Kilogramo',CAST(4.90 AS DECIMAL(10,2)),N'Platano fresco seleccionado para lonchera y consumo diario',CAST(1.00 AS DECIMAL(10,2)),CONVERT(DATETIME,'2026-12-18',120),CONVERT(BIT,1)),
(3018,N'Panaderia',N'Croissant de Mantequilla 2 unidades',N'Unidad',CAST(5.90 AS DECIMAL(10,2)),N'Croissants suaves para desayuno o merienda rapida',CAST(0.18 AS DECIMAL(10,2)),CONVERT(DATETIME,'2026-12-16',120),CONVERT(BIT,0))
) AS S(ProductoId,Categoria,Nombre,UnidadMedida,Precio,Descripcion,Peso,FechaVencimiento,esOrganico)
ON D.ProductoId=S.ProductoId
WHEN MATCHED THEN UPDATE SET Categoria=S.Categoria,Nombre=S.Nombre,UnidadMedida=S.UnidadMedida,Precio=S.Precio,Descripcion=S.Descripcion,Peso=S.Peso,FechaVencimiento=S.FechaVencimiento,esOrganico=S.esOrganico
WHEN NOT MATCHED THEN INSERT(ProductoId,Categoria,Nombre,UnidadMedida,Precio,Descripcion,Peso,FechaVencimiento,esOrganico)
VALUES(S.ProductoId,S.Categoria,S.Nombre,S.UnidadMedida,S.Precio,S.Descripcion,S.Peso,S.FechaVencimiento,S.esOrganico);
GO

IF OBJECT_ID('dbo.Stock','U') IS NULL
CREATE TABLE dbo.Stock(IdStock INT NOT NULL PRIMARY KEY,IdTienda INT NOT NULL DEFAULT 0,IdProducto INT NOT NULL,CantidadDisponible INT NOT NULL DEFAULT 0,StockMinimo INT NOT NULL DEFAULT 0,StockMaximo INT NOT NULL DEFAULT 0,UbicacionAlmacen NVARCHAR(150) NOT NULL DEFAULT N'',FechaActualizacion DATETIME NOT NULL DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.InventarioTienda','U') IS NULL
CREATE TABLE dbo.InventarioTienda(IdInventarioTienda INT NOT NULL PRIMARY KEY,IdTienda INT NOT NULL DEFAULT 0,CapacidadMaxima INT NOT NULL DEFAULT 0,FechaUltimaRevision DATETIME NOT NULL DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.InventarioTiendaStock','U') IS NULL
CREATE TABLE dbo.InventarioTiendaStock(IdInventarioTiendaStock INT IDENTITY(1,1) NOT NULL PRIMARY KEY,IdInventarioTienda INT NOT NULL,IdStock INT NOT NULL);
GO

DECLARE @PT TABLE(IdTienda INT NOT NULL,IdProducto INT NOT NULL);
INSERT INTO @PT(IdTienda,IdProducto) VALUES
(1,1001),
(1,1002),
(1,1003),
(1,1004),
(1,1005),
(1,1006),
(1,1007),
(1,1008),
(1,1009),
(1,1010),
(1,1011),
(1,1012),
(2,2001),
(2,2002),
(2,2003),
(2,2004),
(2,2005),
(2,2006),
(2,2007),
(2,2008),
(2,2009),
(2,2010),
(2,2011),
(2,2012),
(3,3001),
(3,3002),
(3,3003),
(3,3004),
(3,3005),
(3,3006),
(3,3007),
(3,3008),
(3,3009),
(3,3010),
(3,3011),
(3,3012),
(1,1013),
(1,1014),
(1,1015),
(1,1016),
(2,2013),
(2,2014),
(2,2015),
(2,2016),
(3,3013),
(3,3014),
(3,3015),
(3,3016),
(3,3017),
(3,3018);

MERGE dbo.Stock AS D
USING(SELECT IdTienda*100000+IdProducto AS IdStock,IdTienda,IdProducto,75 AS CantidadDisponible,5 AS StockMinimo,300 AS StockMaximo,
CASE WHEN IdTienda=1 THEN N'Almacen Tech Store - Lima Norte' WHEN IdTienda=2 THEN N'Almacen Libreria Central - Lima Norte' ELSE N'Almacen Mini Market - Lima Norte' END AS UbicacionAlmacen,GETDATE() AS FechaActualizacion FROM @PT) AS S
ON D.IdTienda=S.IdTienda AND D.IdProducto=S.IdProducto
WHEN MATCHED THEN UPDATE SET CantidadDisponible=S.CantidadDisponible,StockMinimo=S.StockMinimo,StockMaximo=S.StockMaximo,UbicacionAlmacen=S.UbicacionAlmacen,FechaActualizacion=S.FechaActualizacion
WHEN NOT MATCHED THEN INSERT(IdStock,IdTienda,IdProducto,CantidadDisponible,StockMinimo,StockMaximo,UbicacionAlmacen,FechaActualizacion)
VALUES(S.IdStock,S.IdTienda,S.IdProducto,S.CantidadDisponible,S.StockMinimo,S.StockMaximo,S.UbicacionAlmacen,S.FechaActualizacion);
GO

MERGE dbo.InventarioTienda AS D USING (VALUES (1,1,3000,GETDATE()),(2,2,3000,GETDATE()),(3,3,3000,GETDATE())) AS S(IdInventarioTienda,IdTienda,CapacidadMaxima,FechaUltimaRevision)
ON D.IdInventarioTienda=S.IdInventarioTienda
WHEN MATCHED THEN UPDATE SET IdTienda=S.IdTienda,CapacidadMaxima=S.CapacidadMaxima,FechaUltimaRevision=S.FechaUltimaRevision
WHEN NOT MATCHED THEN INSERT(IdInventarioTienda,IdTienda,CapacidadMaxima,FechaUltimaRevision) VALUES(S.IdInventarioTienda,S.IdTienda,S.CapacidadMaxima,S.FechaUltimaRevision);
GO
INSERT INTO dbo.InventarioTiendaStock(IdInventarioTienda,IdStock)
SELECT IT.IdInventarioTienda,S.IdStock FROM dbo.InventarioTienda IT INNER JOIN dbo.Stock S ON IT.IdTienda=S.IdTienda
WHERE NOT EXISTS(SELECT 1 FROM dbo.InventarioTiendaStock X WHERE X.IdInventarioTienda=IT.IdInventarioTienda AND X.IdStock=S.IdStock);
GO

IF OBJECT_ID('dbo.Catalogo','U') IS NULL
CREATE TABLE dbo.Catalogo(IdCatalogo INT NOT NULL,IdTienda INT NOT NULL,NombreCatalogo NVARCHAR(150) NOT NULL,Descripcion NVARCHAR(300) NOT NULL,FechaInicio DATE NOT NULL,FechaFin DATE NOT NULL,FechaCreacion DATE NOT NULL,Activo BIT NOT NULL DEFAULT 1,Version NVARCHAR(20) NOT NULL,CreadoPor NVARCHAR(100) NOT NULL,CONSTRAINT PK_Catalogo PRIMARY KEY(IdCatalogo,IdTienda,Version));
GO
IF OBJECT_ID('dbo.CatalogoProducto','U') IS NULL
CREATE TABLE dbo.CatalogoProducto(IdCatalogoProducto INT IDENTITY(1,1) NOT NULL PRIMARY KEY,IdCatalogo INT NOT NULL,IdTienda INT NOT NULL,Version NVARCHAR(20) NOT NULL,IdProducto INT NOT NULL);
GO
DECLARE @V NVARCHAR(20)=N'2026.3', @FI DATE=DATEADD(DAY,-10,CAST(GETDATE() AS DATE)), @FF DATE=DATEADD(DAY,60,CAST(GETDATE() AS DATE));
MERGE dbo.Catalogo AS D USING (VALUES
 (1,1,N'Catalogo Tech Store Delibot',N'Tecnologia, accesorios y electrohogar',@FI,@FF,CAST(GETDATE() AS DATE),1,@V,N'Admin Principal'),
 (2,2,N'Catalogo Libreria Central',N'Utiles, libros y materiales academicos',@FI,@FF,CAST(GETDATE() AS DATE),1,@V,N'Admin Principal'),
 (3,3,N'Catalogo Mini Market Campus',N'Abarrotes, bebidas, snacks y limpieza',@FI,@FF,CAST(GETDATE() AS DATE),1,@V,N'Admin Principal')
) AS S(IdCatalogo,IdTienda,NombreCatalogo,Descripcion,FechaInicio,FechaFin,FechaCreacion,Activo,Version,CreadoPor)
ON D.IdCatalogo=S.IdCatalogo AND D.IdTienda=S.IdTienda AND D.Version=S.Version
WHEN MATCHED THEN UPDATE SET NombreCatalogo=S.NombreCatalogo,Descripcion=S.Descripcion,FechaInicio=S.FechaInicio,FechaFin=S.FechaFin,FechaCreacion=S.FechaCreacion,Activo=S.Activo,CreadoPor=S.CreadoPor
WHEN NOT MATCHED THEN INSERT(IdCatalogo,IdTienda,NombreCatalogo,Descripcion,FechaInicio,FechaFin,FechaCreacion,Activo,Version,CreadoPor)
VALUES(S.IdCatalogo,S.IdTienda,S.NombreCatalogo,S.Descripcion,S.FechaInicio,S.FechaFin,S.FechaCreacion,S.Activo,S.Version,S.CreadoPor);
GO
DELETE FROM dbo.CatalogoProducto WHERE Version=N'2026.3';
INSERT INTO dbo.CatalogoProducto(IdCatalogo,IdTienda,Version,IdProducto) VALUES
 (1,1,N'2026.3',1001),
 (1,1,N'2026.3',1002),
 (1,1,N'2026.3',1003),
 (1,1,N'2026.3',1004),
 (1,1,N'2026.3',1005),
 (1,1,N'2026.3',1006),
 (1,1,N'2026.3',1007),
 (1,1,N'2026.3',1008),
 (1,1,N'2026.3',1009),
 (1,1,N'2026.3',1010),
 (1,1,N'2026.3',1011),
 (1,1,N'2026.3',1012),
 (1,1,N'2026.3',1013),
 (1,1,N'2026.3',1014),
 (1,1,N'2026.3',1015),
 (1,1,N'2026.3',1016),
 (2,2,N'2026.3',2001),
 (2,2,N'2026.3',2002),
 (2,2,N'2026.3',2003),
 (2,2,N'2026.3',2004),
 (2,2,N'2026.3',2005),
 (2,2,N'2026.3',2006),
 (2,2,N'2026.3',2007),
 (2,2,N'2026.3',2008),
 (2,2,N'2026.3',2009),
 (2,2,N'2026.3',2010),
 (2,2,N'2026.3',2011),
 (2,2,N'2026.3',2012),
 (2,2,N'2026.3',2013),
 (2,2,N'2026.3',2014),
 (2,2,N'2026.3',2015),
 (2,2,N'2026.3',2016),
 (3,3,N'2026.3',3001),
 (3,3,N'2026.3',3002),
 (3,3,N'2026.3',3003),
 (3,3,N'2026.3',3004),
 (3,3,N'2026.3',3005),
 (3,3,N'2026.3',3006),
 (3,3,N'2026.3',3007),
 (3,3,N'2026.3',3008),
 (3,3,N'2026.3',3009),
 (3,3,N'2026.3',3010),
 (3,3,N'2026.3',3011),
 (3,3,N'2026.3',3012),
 (3,3,N'2026.3',3013),
 (3,3,N'2026.3',3014),
 (3,3,N'2026.3',3015),
 (3,3,N'2026.3',3016),
 (3,3,N'2026.3',3017),
 (3,3,N'2026.3',3018);
GO

/* ---------- CARRITO, FAVORITOS, PAGOS Y TRANSACCIONES ---------- */
IF OBJECT_ID('dbo.CarritoProducto','U') IS NOT NULL DELETE FROM dbo.CarritoProducto;
IF OBJECT_ID('dbo.CarritoCompra','U') IS NOT NULL DELETE FROM dbo.CarritoCompra;
GO
IF OBJECT_ID('dbo.CarritoCompra','U') IS NULL
CREATE TABLE dbo.CarritoCompra(IdCarrito INT NOT NULL PRIMARY KEY,IdCliente INT NOT NULL,MontoTotal DECIMAL(10,2) NOT NULL DEFAULT 0,Estado NVARCHAR(30) NOT NULL DEFAULT N'Activo',FechaCreacion NVARCHAR(30) NOT NULL);
GO
IF OBJECT_ID('dbo.CarritoProducto','U') IS NULL
CREATE TABLE dbo.CarritoProducto(IdCarritoProducto INT IDENTITY(1,1) NOT NULL PRIMARY KEY,IdCarrito INT NOT NULL,IdProducto INT NOT NULL,Cantidad INT NOT NULL,IdTienda INT NOT NULL,IdPromocion INT NULL,GrupoPromocion NVARCHAR(80) NULL,PrecioUnitarioAplicado DECIMAL(10,2) NULL,DescripcionPromocion NVARCHAR(300) NULL);
GO
/* CarritoCompra y CarritoProducto se dejan vacíos.
   La aplicación los crea en tiempo de ejecución durante la compra. */



MERGE dbo.Favoritos AS D
USING (VALUES
 (1,4,1001,DATEADD(DAY,-20,GETDATE()),1,1,CAST(79.90 AS DECIMAL(10,2)),N'Precio vigilado'),
 (2,4,3003,DATEADD(DAY,-15,GETDATE()),1,0,CAST(0.00 AS DECIMAL(10,2)),N'Normal'),
 (3,10,1013,DATEADD(DAY,-12,GETDATE()),1,1,CAST(549.90 AS DECIMAL(10,2)),N'Precio vigilado'),
 (4,10,2005,DATEADD(DAY,-10,GETDATE()),1,0,CAST(0.00 AS DECIMAL(10,2)),N'Normal'),
 (5,10,3014,DATEADD(DAY,-8,GETDATE()),1,0,CAST(0.00 AS DECIMAL(10,2)),N'Normal'),
 (6,10,3015,DATEADD(DAY,-6,GETDATE()),1,1,CAST(5.90 AS DECIMAL(10,2)),N'Precio vigilado')
) AS S(FavoritoId,ClienteId,ProductoId,FechaAgregado,Active,PriceAlertActive,PrecioObjetivo,EstadoAlerta)
ON D.FavoritoId=S.FavoritoId
WHEN MATCHED THEN UPDATE SET ClienteId=S.ClienteId,ProductoId=S.ProductoId,FechaAgregado=S.FechaAgregado,Active=S.Active,PriceAlertActive=S.PriceAlertActive,PrecioObjetivo=S.PrecioObjetivo,EstadoAlerta=S.EstadoAlerta
WHEN NOT MATCHED THEN INSERT(FavoritoId,ClienteId,ProductoId,FechaAgregado,Active,PriceAlertActive,PrecioObjetivo,EstadoAlerta)
VALUES(S.FavoritoId,S.ClienteId,S.ProductoId,S.FechaAgregado,S.Active,S.PriceAlertActive,S.PrecioObjetivo,S.EstadoAlerta);
GO

IF OBJECT_ID('dbo.Pago','U') IS NULL
CREATE TABLE dbo.Pago(IdPago INT NOT NULL PRIMARY KEY,Monto DECIMAL(10,2) NOT NULL,MetodoPago NVARCHAR(50) NOT NULL,NumTarjeta NVARCHAR(30) NULL,FechaExpiracion NVARCHAR(20) NULL,CodigoSeguridad NVARCHAR(10) NULL,EstadoPago NVARCHAR(40) NOT NULL,FechaPago NVARCHAR(30) NOT NULL,Confirmado BIT NOT NULL DEFAULT 0,Moneda NVARCHAR(10) NOT NULL DEFAULT N'PEN');
GO
IF OBJECT_ID('dbo.Transaccion','U') IS NULL
CREATE TABLE dbo.Transaccion(IdTransaccion INT NOT NULL PRIMARY KEY,Tipo NVARCHAR(50) NOT NULL,Monto DECIMAL(10,2) NOT NULL,Estado NVARCHAR(40) NOT NULL,Fecha NVARCHAR(30) NOT NULL,Descripcion NVARCHAR(300) NULL);
GO
MERGE dbo.Pago AS D USING (VALUES
 (1,CAST(3.50 AS DECIMAL(10,2)),N'CarteraDigital',N'',N'',N'',N'Confirmado',CONVERT(NVARCHAR(30),GETDATE(),103),1,N'PEN'),
 (2,CAST(129.80 AS DECIMAL(10,2)),N'TarjetaCredito',N'4111111111111111',N'12/30',N'123',N'Confirmado',CONVERT(NVARCHAR(30),DATEADD(DAY,-10,GETDATE()),103),1,N'PEN')
) AS S(IdPago,Monto,MetodoPago,NumTarjeta,FechaExpiracion,CodigoSeguridad,EstadoPago,FechaPago,Confirmado,Moneda)
ON D.IdPago=S.IdPago
WHEN MATCHED THEN UPDATE SET Monto=S.Monto,MetodoPago=S.MetodoPago,NumTarjeta=S.NumTarjeta,FechaExpiracion=S.FechaExpiracion,CodigoSeguridad=S.CodigoSeguridad,EstadoPago=S.EstadoPago,FechaPago=S.FechaPago,Confirmado=S.Confirmado,Moneda=S.Moneda
WHEN NOT MATCHED THEN INSERT(IdPago,Monto,MetodoPago,NumTarjeta,FechaExpiracion,CodigoSeguridad,EstadoPago,FechaPago,Confirmado,Moneda) VALUES(S.IdPago,S.Monto,S.MetodoPago,S.NumTarjeta,S.FechaExpiracion,S.CodigoSeguridad,S.EstadoPago,S.FechaPago,S.Confirmado,S.Moneda);
GO
MERGE dbo.Transaccion AS D USING (VALUES
 (1,N'Compra',CAST(3.50 AS DECIMAL(10,2)),N'Confirmada',CONVERT(NVARCHAR(30),GETDATE(),103),N'Compra demo registrada'),
 (2,N'Recarga',CAST(100.00 AS DECIMAL(10,2)),N'Confirmada',CONVERT(NVARCHAR(30),GETDATE(),103),N'Recarga demo de cartera digital')
) AS S(IdTransaccion,Tipo,Monto,Estado,Fecha,Descripcion)
ON D.IdTransaccion=S.IdTransaccion
WHEN MATCHED THEN UPDATE SET Tipo=S.Tipo,Monto=S.Monto,Estado=S.Estado,Fecha=S.Fecha,Descripcion=S.Descripcion
WHEN NOT MATCHED THEN INSERT(IdTransaccion,Tipo,Monto,Estado,Fecha,Descripcion) VALUES(S.IdTransaccion,S.Tipo,S.Monto,S.Estado,S.Fecha,S.Descripcion);
GO

/* ---------- DESCUENTOS, PROMOCIONES, PAGO, CARTERA, ROBOTS ---------- */
IF OBJECT_ID('dbo.Descuento','U') IS NULL CREATE TABLE dbo.Descuento(IdDescuento INT NOT NULL PRIMARY KEY,IdTienda INT NOT NULL DEFAULT 0,IdProducto INT NOT NULL,PorcentajeRebaja FLOAT NOT NULL,FechaInicio DATE NOT NULL,FechaFin DATE NOT NULL,Activo BIT NOT NULL DEFAULT 1);
GO
IF OBJECT_ID('dbo.Promocion','U') IS NULL CREATE TABLE dbo.Promocion(IdPromocion INT NOT NULL PRIMARY KEY,IdTienda INT NOT NULL DEFAULT 0,NombrePromocion NVARCHAR(150) NOT NULL,TipoPromocion INT NOT NULL,IdProducto INT NOT NULL,IdProductoBeneficio INT NOT NULL,DescuentoProductoBeneficio FLOAT NOT NULL DEFAULT 0,FechaInicio DATE NOT NULL,FechaFin DATE NOT NULL,Activa BIT NOT NULL DEFAULT 1);
GO
MERGE dbo.Descuento AS D USING (VALUES
 (1,1,1001,15,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),(2,1,1009,20,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),
 (3,2,2001,10,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),(4,2,2005,12,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),
 (5,3,3003,8,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),(6,3,3005,15,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1)
) AS S(IdDescuento,IdTienda,IdProducto,PorcentajeRebaja,FechaInicio,FechaFin,Activo) ON D.IdDescuento=S.IdDescuento
WHEN MATCHED THEN UPDATE SET IdTienda=S.IdTienda,IdProducto=S.IdProducto,PorcentajeRebaja=S.PorcentajeRebaja,FechaInicio=S.FechaInicio,FechaFin=S.FechaFin,Activo=S.Activo
WHEN NOT MATCHED THEN INSERT(IdDescuento,IdTienda,IdProducto,PorcentajeRebaja,FechaInicio,FechaFin,Activo) VALUES(S.IdDescuento,S.IdTienda,S.IdProducto,S.PorcentajeRebaja,S.FechaInicio,S.FechaFin,S.Activo);
GO
MERGE dbo.Promocion AS D USING (VALUES
 (1,1,N'Combo audifonos con cable USB',1,1001,1009,50,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),
 (2,2,N'Cuaderno con lapicero promocional',2,2001,2002,0,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1),
 (3,3,N'Gaseosa con galletas para lonchera',1,3003,3002,30,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),DATEADD(DAY,30,CAST(GETDATE() AS DATE)),1)
) AS S(IdPromocion,IdTienda,NombrePromocion,TipoPromocion,IdProducto,IdProductoBeneficio,DescuentoProductoBeneficio,FechaInicio,FechaFin,Activa) ON D.IdPromocion=S.IdPromocion
WHEN MATCHED THEN UPDATE SET IdTienda=S.IdTienda,NombrePromocion=S.NombrePromocion,TipoPromocion=S.TipoPromocion,IdProducto=S.IdProducto,IdProductoBeneficio=S.IdProductoBeneficio,DescuentoProductoBeneficio=S.DescuentoProductoBeneficio,FechaInicio=S.FechaInicio,FechaFin=S.FechaFin,Activa=S.Activa
WHEN NOT MATCHED THEN INSERT(IdPromocion,IdTienda,NombrePromocion,TipoPromocion,IdProducto,IdProductoBeneficio,DescuentoProductoBeneficio,FechaInicio,FechaFin,Activa) VALUES(S.IdPromocion,S.IdTienda,S.NombrePromocion,S.TipoPromocion,S.IdProducto,S.IdProductoBeneficio,S.DescuentoProductoBeneficio,S.FechaInicio,S.FechaFin,S.Activa);
GO

IF OBJECT_ID('dbo.CarteraDigital','U') IS NULL CREATE TABLE dbo.CarteraDigital(IdCarteraDigital INT NOT NULL PRIMARY KEY,IdCliente INT NOT NULL,SaldoActual DECIMAL(10,2) NOT NULL,Moneda NVARCHAR(10) NOT NULL,PuntosAcumulados FLOAT NOT NULL,Estado NVARCHAR(20) NOT NULL,LimiteMaximo DECIMAL(10,2) NOT NULL);
GO
MERGE dbo.CarteraDigital AS D USING (VALUES
 (4,4,CAST(500.00 AS DECIMAL(10,2)),N'PEN',120,N'Activa',CAST(1500.00 AS DECIMAL(10,2))),(5,5,CAST(320.50 AS DECIMAL(10,2)),N'PEN',80,N'Activa',CAST(1200.00 AS DECIMAL(10,2))),
 (6,6,CAST(180.00 AS DECIMAL(10,2)),N'PEN',45,N'Activa',CAST(1000.00 AS DECIMAL(10,2))),(7,7,CAST(275.00 AS DECIMAL(10,2)),N'PEN',66,N'Activa',CAST(1000.00 AS DECIMAL(10,2))),
 (8,8,CAST(150.00 AS DECIMAL(10,2)),N'PEN',30,N'Activa',CAST(800.00 AS DECIMAL(10,2))),(9,9,CAST(410.00 AS DECIMAL(10,2)),N'PEN',90,N'Activa',CAST(1500.00 AS DECIMAL(10,2))),(10,10,CAST(260.00 AS DECIMAL(10,2)),N'PEN',72,N'Activa',CAST(1200.00 AS DECIMAL(10,2)))
) AS S(IdCarteraDigital,IdCliente,SaldoActual,Moneda,PuntosAcumulados,Estado,LimiteMaximo) ON D.IdCarteraDigital=S.IdCarteraDigital
WHEN MATCHED THEN UPDATE SET IdCliente=S.IdCliente,SaldoActual=S.SaldoActual,Moneda=S.Moneda,PuntosAcumulados=S.PuntosAcumulados,Estado=S.Estado,LimiteMaximo=S.LimiteMaximo
WHEN NOT MATCHED THEN INSERT(IdCarteraDigital,IdCliente,SaldoActual,Moneda,PuntosAcumulados,Estado,LimiteMaximo) VALUES(S.IdCarteraDigital,S.IdCliente,S.SaldoActual,S.Moneda,S.PuntosAcumulados,S.Estado,S.LimiteMaximo);
GO

IF OBJECT_ID('dbo.EstacionCarga','U') IS NULL CREATE TABLE dbo.EstacionCarga(IdEstacionCarga INT NOT NULL PRIMARY KEY,IdTienda INT NOT NULL,IdUltimoRobot INT NULL,CapacidadRobot INT NOT NULL,RobotsEnCarga INT NOT NULL,Disponible BIT NOT NULL,TiempoCargaPromedio DECIMAL(10,2) NOT NULL);
GO
MERGE dbo.EstacionCarga AS D USING (VALUES (1,1,NULL,3,1,1,CAST(45.00 AS DECIMAL(10,2))),(2,2,NULL,3,0,1,CAST(50.00 AS DECIMAL(10,2))),(3,3,NULL,3,1,1,CAST(40.00 AS DECIMAL(10,2)))) AS S(IdEstacionCarga,IdTienda,IdUltimoRobot,CapacidadRobot,RobotsEnCarga,Disponible,TiempoCargaPromedio)
ON D.IdEstacionCarga=S.IdEstacionCarga
WHEN MATCHED THEN UPDATE SET IdTienda=S.IdTienda,IdUltimoRobot=S.IdUltimoRobot,CapacidadRobot=S.CapacidadRobot,RobotsEnCarga=S.RobotsEnCarga,Disponible=S.Disponible,TiempoCargaPromedio=S.TiempoCargaPromedio
WHEN NOT MATCHED THEN INSERT(IdEstacionCarga,IdTienda,IdUltimoRobot,CapacidadRobot,RobotsEnCarga,Disponible,TiempoCargaPromedio) VALUES(S.IdEstacionCarga,S.IdTienda,S.IdUltimoRobot,S.CapacidadRobot,S.RobotsEnCarga,S.Disponible,S.TiempoCargaPromedio);
GO

IF OBJECT_ID('dbo.RobotDelivery','U') IS NULL
CREATE TABLE dbo.RobotDelivery(IdRobot INT NOT NULL PRIMARY KEY,IdTienda INT NOT NULL,Nombre NVARCHAR(100) NOT NULL,Estado NVARCHAR(50) NOT NULL,VelocidadBase DECIMAL(5,2) NOT NULL,UbicacionActual NVARCHAR(100) NOT NULL,PedidoActualId INT NULL,CapacidadMaxProductos INT NOT NULL,NivelBateria INT NOT NULL,CapacidadBateria INT NOT NULL,NivelMinOperativo INT NOT NULL,NivelMaxOperativo INT NOT NULL,IdEstacionCarga INT NULL,IdEstacionEntrega INT NULL);
GO
IF COL_LENGTH('dbo.RobotDelivery','IdEstacionCarga') IS NULL ALTER TABLE dbo.RobotDelivery ADD IdEstacionCarga INT NULL;
IF COL_LENGTH('dbo.RobotDelivery','IdEstacionEntrega') IS NULL ALTER TABLE dbo.RobotDelivery ADD IdEstacionEntrega INT NULL;
GO
UPDATE dbo.RobotDelivery SET PedidoActualId=NULL WHERE PedidoActualId=0;
UPDATE dbo.RobotDelivery SET Estado=N'EnOperacion' WHERE Estado=N'EnRuta';
UPDATE dbo.RobotDelivery SET Estado=N'EnCarga' WHERE Estado=N'Recargando';
GO
MERGE dbo.RobotDelivery AS D USING (VALUES
 (1,1,N'Robot Tech Alpha',N'Disponible',CAST(1.50 AS DECIMAL(5,2)),N'Estacion de carga',NULL,10,90,100,50,100,1,1),
 (2,1,N'Robot Tech Beta',N'Disponible',CAST(1.40 AS DECIMAL(5,2)),N'Estacion de carga',NULL,10,65,100,50,100,1,2),
 (3,2,N'Robot Libreria A',N'Disponible',CAST(1.30 AS DECIMAL(5,2)),N'Estacion de carga',NULL,8,85,100,50,100,2,3),
 (4,2,N'Robot Libreria B',N'Disponible',CAST(1.25 AS DECIMAL(5,2)),N'Estacion de carga',NULL,8,55,100,50,100,2,4),
 (5,3,N'Robot Market A',N'Disponible',CAST(1.45 AS DECIMAL(5,2)),N'Estacion de carga',NULL,12,95,100,50,100,3,5),
 (6,3,N'Robot Market B',N'Disponible',CAST(1.35 AS DECIMAL(5,2)),N'Estacion de carga',NULL,12,60,100,50,100,3,6)
) AS S(IdRobot,IdTienda,Nombre,Estado,VelocidadBase,UbicacionActual,PedidoActualId,CapacidadMaxProductos,NivelBateria,CapacidadBateria,NivelMinOperativo,NivelMaxOperativo,IdEstacionCarga,IdEstacionEntrega)
ON D.IdRobot=S.IdRobot
WHEN MATCHED THEN UPDATE SET IdTienda=S.IdTienda,Nombre=S.Nombre,Estado=S.Estado,VelocidadBase=S.VelocidadBase,UbicacionActual=S.UbicacionActual,PedidoActualId=S.PedidoActualId,CapacidadMaxProductos=S.CapacidadMaxProductos,NivelBateria=S.NivelBateria,CapacidadBateria=S.CapacidadBateria,NivelMinOperativo=S.NivelMinOperativo,NivelMaxOperativo=S.NivelMaxOperativo,IdEstacionCarga=S.IdEstacionCarga,IdEstacionEntrega=S.IdEstacionEntrega
WHEN NOT MATCHED THEN INSERT(IdRobot,IdTienda,Nombre,Estado,VelocidadBase,UbicacionActual,PedidoActualId,CapacidadMaxProductos,NivelBateria,CapacidadBateria,NivelMinOperativo,NivelMaxOperativo,IdEstacionCarga,IdEstacionEntrega) VALUES(S.IdRobot,S.IdTienda,S.Nombre,S.Estado,S.VelocidadBase,S.UbicacionActual,S.PedidoActualId,S.CapacidadMaxProductos,S.NivelBateria,S.CapacidadBateria,S.NivelMinOperativo,S.NivelMaxOperativo,S.IdEstacionCarga,S.IdEstacionEntrega);
GO

/* ---------- TABLAS PENDIENTES DEL ENTREGABLE ---------- */
IF OBJECT_ID('dbo.Pedido','U') IS NULL
CREATE TABLE dbo.Pedido(IdPedido INT NOT NULL PRIMARY KEY,IdCliente INT NOT NULL,IdTienda INT NOT NULL,Estado NVARCHAR(40) NOT NULL,MontoTotal DECIMAL(10,2) NOT NULL,FechaRegistro DATETIME NOT NULL,FechaLimiteCancelacion DATETIME NULL,TiempoEstimadoEntrega INT NULL,IdRobot INT NULL,IdCasillero INT NULL,Observacion NVARCHAR(300) NULL);
GO
IF COL_LENGTH('dbo.Pedido','FechaLimiteCancelacion') IS NULL ALTER TABLE dbo.Pedido ADD FechaLimiteCancelacion DATETIME NULL;
IF COL_LENGTH('dbo.Pedido','TiempoEstimadoEntrega') IS NULL ALTER TABLE dbo.Pedido ADD TiempoEstimadoEntrega INT NULL;
GO
IF OBJECT_ID('dbo.ColaPedido','U') IS NULL CREATE TABLE dbo.ColaPedido(IdColaPedido INT NOT NULL PRIMARY KEY,IdPedido INT NOT NULL,Prioridad INT NOT NULL,EstadoCola NVARCHAR(40) NOT NULL,FechaIngreso DATETIME NOT NULL,FechaSalida DATETIME NULL);
GO
IF OBJECT_ID('dbo.Incidencia','U') IS NULL CREATE TABLE dbo.Incidencia(IdIncidencia INT NOT NULL PRIMARY KEY,IdPedido INT NULL,IdRobot INT NULL,TipoIncidencia NVARCHAR(80) NOT NULL,Descripcion NVARCHAR(400) NOT NULL,Estado NVARCHAR(40) NOT NULL,FechaRegistro DATETIME NOT NULL);
GO
IF OBJECT_ID('dbo.ReporteDia','U') IS NULL CREATE TABLE dbo.ReporteDia(IdReporteDia INT NOT NULL PRIMARY KEY,FechaReporte DATE NOT NULL,PedidosTotales INT NOT NULL,PedidosEntregados INT NOT NULL,PedidosCancelados INT NOT NULL,IngresosTotales DECIMAL(10,2) NOT NULL,IncidenciasRegistradas INT NOT NULL);
GO

MERGE dbo.Pedido AS D USING (VALUES
 (9001,4,1,N'Entregado',CAST(129.80 AS DECIMAL(10,2)),DATEADD(DAY,-10,GETDATE()),1,1,N'Pedido historico entregado en Tech Store'),
 (9002,5,2,N'Entregado',CAST(89.90 AS DECIMAL(10,2)),DATEADD(DAY,-8,GETDATE()),3,9,N'Pedido historico entregado en Libreria'),
 (9003,6,3,N'Cancelado',CAST(42.70 AS DECIMAL(10,2)),DATEADD(DAY,-5,GETDATE()),NULL,NULL,N'Cancelado por cliente antes de despacho')
) AS S(IdPedido,IdCliente,IdTienda,Estado,MontoTotal,FechaRegistro,IdRobot,IdCasillero,Observacion)
ON D.IdPedido=S.IdPedido
WHEN MATCHED THEN UPDATE SET IdCliente=S.IdCliente,IdTienda=S.IdTienda,Estado=S.Estado,MontoTotal=S.MontoTotal,FechaRegistro=S.FechaRegistro,IdRobot=S.IdRobot,IdCasillero=S.IdCasillero,Observacion=S.Observacion
WHEN NOT MATCHED THEN INSERT(IdPedido,IdCliente,IdTienda,Estado,MontoTotal,FechaRegistro,IdRobot,IdCasillero,Observacion) VALUES(S.IdPedido,S.IdCliente,S.IdTienda,S.Estado,S.MontoTotal,S.FechaRegistro,S.IdRobot,S.IdCasillero,S.Observacion);
GO

MERGE dbo.Incidencia AS D USING (VALUES
 (1,9003,NULL,N'Cancelacion',N'Cliente cancelo pedido antes de asignacion a robot',N'Cerrada',DATEADD(DAY,-5,GETDATE())),
 (2,NULL,2,N'Bateria baja',N'Robot Beta fue derivado a estacion de carga por bateria baja',N'Cerrada',DATEADD(DAY,-2,GETDATE()))
) AS S(IdIncidencia,IdPedido,IdRobot,TipoIncidencia,Descripcion,Estado,FechaRegistro)
ON D.IdIncidencia=S.IdIncidencia
WHEN MATCHED THEN UPDATE SET IdPedido=S.IdPedido,IdRobot=S.IdRobot,TipoIncidencia=S.TipoIncidencia,Descripcion=S.Descripcion,Estado=S.Estado,FechaRegistro=S.FechaRegistro
WHEN NOT MATCHED THEN INSERT(IdIncidencia,IdPedido,IdRobot,TipoIncidencia,Descripcion,Estado,FechaRegistro) VALUES(S.IdIncidencia,S.IdPedido,S.IdRobot,S.TipoIncidencia,S.Descripcion,S.Estado,S.FechaRegistro);
GO

MERGE dbo.ReporteDia AS D USING (VALUES
 (1,CAST(DATEADD(DAY,-10,GETDATE()) AS DATE),6,5,1,CAST(420.70 AS DECIMAL(10,2)),0),
 (2,CAST(DATEADD(DAY,-5,GETDATE()) AS DATE),8,7,1,CAST(610.50 AS DECIMAL(10,2)),1),
 (3,CAST(GETDATE() AS DATE),4,3,0,CAST(278.10 AS DECIMAL(10,2)),0)
) AS S(IdReporteDia,FechaReporte,PedidosTotales,PedidosEntregados,PedidosCancelados,IngresosTotales,IncidenciasRegistradas)
ON D.IdReporteDia=S.IdReporteDia
WHEN MATCHED THEN UPDATE SET FechaReporte=S.FechaReporte,PedidosTotales=S.PedidosTotales,PedidosEntregados=S.PedidosEntregados,PedidosCancelados=S.PedidosCancelados,IngresosTotales=S.IngresosTotales,IncidenciasRegistradas=S.IncidenciasRegistradas
WHEN NOT MATCHED THEN INSERT(IdReporteDia,FechaReporte,PedidosTotales,PedidosEntregados,PedidosCancelados,IngresosTotales,IncidenciasRegistradas) VALUES(S.IdReporteDia,S.FechaReporte,S.PedidosTotales,S.PedidosEntregados,S.PedidosCancelados,S.IngresosTotales,S.IncidenciasRegistradas);
GO


/* ---------- AJUSTES DE PEDIDO PARA QUE EL FLUJO QUEDE EN SQL ---------- */
IF COL_LENGTH('dbo.Pedido','Progreso') IS NULL ALTER TABLE dbo.Pedido ADD Progreso FLOAT NOT NULL DEFAULT 0;
GO
IF COL_LENGTH('dbo.Pedido','MotivoCancelacion') IS NULL ALTER TABLE dbo.Pedido ADD MotivoCancelacion NVARCHAR(300) NULL;
GO
IF COL_LENGTH('dbo.Pedido','FechaCancelacion') IS NULL ALTER TABLE dbo.Pedido ADD FechaCancelacion DATETIME NULL;
GO
IF COL_LENGTH('dbo.Pedido','MetodoPagoPendiente') IS NULL ALTER TABLE dbo.Pedido ADD MetodoPagoPendiente NVARCHAR(50) NULL;
GO
IF COL_LENGTH('dbo.Pedido','NumTarjetaPendiente') IS NULL ALTER TABLE dbo.Pedido ADD NumTarjetaPendiente NVARCHAR(30) NULL;
GO
IF COL_LENGTH('dbo.Pedido','FechaExpiracionPendiente') IS NULL ALTER TABLE dbo.Pedido ADD FechaExpiracionPendiente NVARCHAR(20) NULL;
GO
IF COL_LENGTH('dbo.Pedido','CodigoSeguridadPendiente') IS NULL ALTER TABLE dbo.Pedido ADD CodigoSeguridadPendiente NVARCHAR(10) NULL;
GO
IF COL_LENGTH('dbo.Pedido','MonedaPendiente') IS NULL ALTER TABLE dbo.Pedido ADD MonedaPendiente NVARCHAR(10) NULL;
GO

UPDATE dbo.Pedido SET FechaLimiteCancelacion = DATEADD(SECOND, 60, FechaRegistro) WHERE FechaLimiteCancelacion IS NULL;
GO
UPDATE dbo.Pedido SET MetodoPagoPendiente = N'CarteraDigital' WHERE MetodoPagoPendiente IS NULL;
GO
UPDATE dbo.Pedido SET MonedaPendiente = N'PEN' WHERE MonedaPendiente IS NULL;
GO
UPDATE dbo.Pedido
SET Progreso = CASE
    WHEN Estado = N'Entregado' THEN 100
    WHEN Estado = N'EnCasillero' THEN 80
    WHEN Estado = N'Asignado' THEN 50
    WHEN Estado = N'EnCola' THEN 25
    WHEN Estado = N'Cancelado' THEN 0
    ELSE Progreso
END;
GO

/* ---------- DETALLE DE PRODUCTOS POR PEDIDO ---------- */
IF OBJECT_ID('dbo.PedidoProducto','U') IS NULL
BEGIN
    CREATE TABLE dbo.PedidoProducto(
        IdPedidoProducto INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        IdPedido INT NOT NULL,
        IdProducto INT NOT NULL,
        Cantidad INT NOT NULL DEFAULT 1,
        PrecioUnitario DECIMAL(10,2) NOT NULL DEFAULT 0,
        Subtotal DECIMAL(10,2) NOT NULL DEFAULT 0,
        IdTienda INT NOT NULL DEFAULT 0,
        IdPromocion INT NULL,
        GrupoPromocion NVARCHAR(80) NULL,
        DescripcionPromocion NVARCHAR(300) NULL
    );
END;
GO
IF COL_LENGTH('dbo.PedidoProducto','Cantidad') IS NULL ALTER TABLE dbo.PedidoProducto ADD Cantidad INT NOT NULL DEFAULT 1;
GO
IF COL_LENGTH('dbo.PedidoProducto','PrecioUnitario') IS NULL ALTER TABLE dbo.PedidoProducto ADD PrecioUnitario DECIMAL(10,2) NOT NULL DEFAULT 0;
GO
IF COL_LENGTH('dbo.PedidoProducto','Subtotal') IS NULL ALTER TABLE dbo.PedidoProducto ADD Subtotal DECIMAL(10,2) NOT NULL DEFAULT 0;
GO
IF COL_LENGTH('dbo.PedidoProducto','IdTienda') IS NULL ALTER TABLE dbo.PedidoProducto ADD IdTienda INT NOT NULL DEFAULT 0;
GO
IF COL_LENGTH('dbo.PedidoProducto','IdPromocion') IS NULL ALTER TABLE dbo.PedidoProducto ADD IdPromocion INT NULL;
GO
IF COL_LENGTH('dbo.PedidoProducto','GrupoPromocion') IS NULL ALTER TABLE dbo.PedidoProducto ADD GrupoPromocion NVARCHAR(80) NULL;
GO
IF COL_LENGTH('dbo.PedidoProducto','DescripcionPromocion') IS NULL ALTER TABLE dbo.PedidoProducto ADD DescripcionPromocion NVARCHAR(300) NULL;
GO

/* ---------- COLA, INCIDENCIAS Y REPORTE POR TIENDA ---------- */
IF COL_LENGTH('dbo.ColaPedido','TotalPedidosAtendidos') IS NULL ALTER TABLE dbo.ColaPedido ADD TotalPedidosAtendidos INT NOT NULL DEFAULT 0;
GO
IF COL_LENGTH('dbo.Incidencia','Severidad') IS NULL ALTER TABLE dbo.Incidencia ADD Severidad NVARCHAR(40) NULL;
GO
IF COL_LENGTH('dbo.Incidencia','Origen') IS NULL ALTER TABLE dbo.Incidencia ADD Origen NVARCHAR(40) NULL;
GO
IF COL_LENGTH('dbo.Incidencia','IdReferencia') IS NULL ALTER TABLE dbo.Incidencia ADD IdReferencia INT NULL;
GO
IF COL_LENGTH('dbo.Incidencia','IdTienda') IS NULL ALTER TABLE dbo.Incidencia ADD IdTienda INT NULL;
GO
IF COL_LENGTH('dbo.ReporteDia','IdTienda') IS NULL ALTER TABLE dbo.ReporteDia ADD IdTienda INT NULL;
GO

UPDATE I
SET Severidad = ISNULL(I.Severidad, N'Media'),
    Origen = CASE WHEN I.Origen IS NOT NULL THEN I.Origen WHEN I.IdPedido IS NOT NULL THEN N'Pedido' WHEN I.IdRobot IS NOT NULL THEN N'Robot' ELSE N'Sistema' END,
    IdReferencia = CASE WHEN I.IdReferencia IS NOT NULL THEN I.IdReferencia WHEN I.IdPedido IS NOT NULL THEN I.IdPedido WHEN I.IdRobot IS NOT NULL THEN I.IdRobot ELSE 0 END,
    IdTienda = COALESCE(I.IdTienda, P.IdTienda, R.IdTienda, 0)
FROM dbo.Incidencia I
LEFT JOIN dbo.Pedido P ON I.IdPedido = P.IdPedido
LEFT JOIN dbo.RobotDelivery R ON I.IdRobot = R.IdRobot;
GO

UPDATE R
SET R.IdTienda = COALESCE(R.IdTienda, P.IdTienda, 1)
FROM dbo.ReporteDia R
LEFT JOIN dbo.Pedido P ON CAST(P.FechaRegistro AS DATE) = R.FechaReporte
WHERE R.IdTienda IS NULL;
GO

/* ---------- EJEMPLOS COMPLETOS DE PEDIDO Y DETALLE ---------- */
INSERT INTO dbo.PedidoProducto(IdPedido, IdProducto, Cantidad, PrecioUnitario, Subtotal, IdTienda, IdPromocion, GrupoPromocion, DescripcionPromocion)
SELECT 9001, 1001, 1, 89.90, 89.90, 1, NULL, NULL, NULL
WHERE EXISTS(SELECT 1 FROM dbo.Pedido WHERE IdPedido = 9001)
AND NOT EXISTS(SELECT 1 FROM dbo.PedidoProducto WHERE IdPedido = 9001 AND IdProducto = 1001);
GO
INSERT INTO dbo.PedidoProducto(IdPedido, IdProducto, Cantidad, PrecioUnitario, Subtotal, IdTienda, IdPromocion, GrupoPromocion, DescripcionPromocion)
SELECT 9001, 1009, 2, 19.95, 39.90, 1, NULL, NULL, NULL
WHERE EXISTS(SELECT 1 FROM dbo.Pedido WHERE IdPedido = 9001)
AND NOT EXISTS(SELECT 1 FROM dbo.PedidoProducto WHERE IdPedido = 9001 AND IdProducto = 1009);
GO
INSERT INTO dbo.PedidoProducto(IdPedido, IdProducto, Cantidad, PrecioUnitario, Subtotal, IdTienda, IdPromocion, GrupoPromocion, DescripcionPromocion)
SELECT 9002, 2004, 1, 89.90, 89.90, 2, NULL, NULL, NULL
WHERE EXISTS(SELECT 1 FROM dbo.Pedido WHERE IdPedido = 9002)
AND NOT EXISTS(SELECT 1 FROM dbo.PedidoProducto WHERE IdPedido = 9002 AND IdProducto = 2004);
GO
INSERT INTO dbo.PedidoProducto(IdPedido, IdProducto, Cantidad, PrecioUnitario, Subtotal, IdTienda, IdPromocion, GrupoPromocion, DescripcionPromocion)
SELECT 9003, 3003, 1, 8.50, 8.50, 3, NULL, NULL, NULL
WHERE EXISTS(SELECT 1 FROM dbo.Pedido WHERE IdPedido = 9003)
AND NOT EXISTS(SELECT 1 FROM dbo.PedidoProducto WHERE IdPedido = 9003 AND IdProducto = 3003);
GO
INSERT INTO dbo.PedidoProducto(IdPedido, IdProducto, Cantidad, PrecioUnitario, Subtotal, IdTienda, IdPromocion, GrupoPromocion, DescripcionPromocion)
SELECT 9003, 3002, 2, 17.10, 34.20, 3, NULL, NULL, NULL
WHERE EXISTS(SELECT 1 FROM dbo.Pedido WHERE IdPedido = 9003)
AND NOT EXISTS(SELECT 1 FROM dbo.PedidoProducto WHERE IdPedido = 9003 AND IdProducto = 3002);
GO

MERGE dbo.ColaPedido AS D
USING (VALUES
 (1, 9001, 1, N'Salio', DATEADD(MINUTE,-30,GETDATE()), DATEADD(MINUTE,-15,GETDATE()), 1),
 (2, 9002, 1, N'Salio', DATEADD(MINUTE,-25,GETDATE()), DATEADD(MINUTE,-10,GETDATE()), 1),
 (3, 9003, 2, N'Salio', DATEADD(MINUTE,-20,GETDATE()), DATEADD(MINUTE,-18,GETDATE()), 0)
) AS S(IdColaPedido, IdPedido, Prioridad, EstadoCola, FechaIngreso, FechaSalida, TotalPedidosAtendidos)
ON D.IdColaPedido = S.IdColaPedido
WHEN MATCHED THEN UPDATE SET IdPedido=S.IdPedido, Prioridad=S.Prioridad, EstadoCola=S.EstadoCola, FechaIngreso=S.FechaIngreso, FechaSalida=S.FechaSalida, TotalPedidosAtendidos=S.TotalPedidosAtendidos
WHEN NOT MATCHED THEN INSERT(IdColaPedido, IdPedido, Prioridad, EstadoCola, FechaIngreso, FechaSalida, TotalPedidosAtendidos)
VALUES(S.IdColaPedido, S.IdPedido, S.Prioridad, S.EstadoCola, S.FechaIngreso, S.FechaSalida, S.TotalPedidosAtendidos);
GO

MERGE dbo.Incidencia AS D
USING (VALUES
 (1, 9003, NULL, N'Cancelacion', N'Cliente cancelo pedido antes de asignacion a robot', N'Cerrada', DATEADD(DAY,-5,GETDATE()), N'Media', N'Pedido', 9003, 3),
 (2, NULL, 2, N'Bateria baja', N'Robot Tech Beta fue derivado a estacion de carga por bateria baja', N'Cerrada', DATEADD(DAY,-2,GETDATE()), N'Baja', N'Robot', 2, 1),
 (3, 9001, 1, N'Demora de entrega', N'El robot demoro mas de lo estimado en dejar el pedido en casillero', N'Cerrada', DATEADD(DAY,-1,GETDATE()), N'Baja', N'Pedido', 9001, 1),
 (4, 9002, 3, N'Casillero ocupado', N'El sistema detecto un casillero ocupado durante la asignacion del pedido', N'Abierta', GETDATE(), N'Alta', N'Casillero', 9, 2)
) AS S(IdIncidencia, IdPedido, IdRobot, TipoIncidencia, Descripcion, Estado, FechaRegistro, Severidad, Origen, IdReferencia, IdTienda)
ON D.IdIncidencia = S.IdIncidencia
WHEN MATCHED THEN UPDATE SET IdPedido=S.IdPedido, IdRobot=S.IdRobot, TipoIncidencia=S.TipoIncidencia, Descripcion=S.Descripcion, Estado=S.Estado, FechaRegistro=S.FechaRegistro, Severidad=S.Severidad, Origen=S.Origen, IdReferencia=S.IdReferencia, IdTienda=S.IdTienda
WHEN NOT MATCHED THEN INSERT(IdIncidencia, IdPedido, IdRobot, TipoIncidencia, Descripcion, Estado, FechaRegistro, Severidad, Origen, IdReferencia, IdTienda)
VALUES(S.IdIncidencia, S.IdPedido, S.IdRobot, S.TipoIncidencia, S.Descripcion, S.Estado, S.FechaRegistro, S.Severidad, S.Origen, S.IdReferencia, S.IdTienda);
GO


/* ---------- PROCEDIMIENTOS ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_GetAllCatalogos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT C.IdCatalogo,C.IdTienda,C.NombreCatalogo,C.Descripcion,C.FechaInicio,C.FechaFin,C.FechaCreacion,C.Activo,C.Version,C.CreadoPor,
        ISNULL(STUFF((
            SELECT ',' + CAST(CP2.IdProducto AS NVARCHAR(20))
            FROM dbo.CatalogoProducto CP2
            WHERE CP2.IdCatalogo=C.IdCatalogo AND CP2.IdTienda=C.IdTienda AND CP2.Version=C.Version
            ORDER BY CP2.IdProducto
            FOR XML PATH(''), TYPE
        ).value('.','NVARCHAR(MAX)'),1,1,''),'') AS IdsProductos
    FROM dbo.Catalogo C
    ORDER BY C.IdTienda,C.Activo DESC,C.Version DESC,C.IdCatalogo;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetAllProductos AS
BEGIN SET NOCOUNT ON; SELECT ProductoId,Categoria,Nombre,UnidadMedida,Precio,Descripcion,Peso,FechaVencimiento,esOrganico FROM dbo.Productos ORDER BY ProductoId; END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_QueryAllDeliBot AS
BEGIN SET NOCOUNT ON; SELECT IdRobot,IdTienda,IdEstacionCarga,IdEstacionEntrega,Nombre,Estado,VelocidadBase,UbicacionActual,PedidoActualId,CapacidadMaxProductos,NivelBateria,CapacidadBateria,NivelMinOperativo,NivelMaxOperativo FROM dbo.RobotDelivery ORDER BY IdRobot; END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_QueryAllCarteraDigital AS
BEGIN SET NOCOUNT ON; SELECT IdCarteraDigital,IdCliente,SaldoActual,Moneda,PuntosAcumulados,Estado,LimiteMaximo FROM dbo.CarteraDigital ORDER BY IdCarteraDigital; END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_QueryAllEstacionCarga AS
BEGIN SET NOCOUNT ON; SELECT IdEstacionCarga,IdTienda,IdUltimoRobot,CapacidadRobot,RobotsEnCarga,Disponible,TiempoCargaPromedio FROM dbo.EstacionCarga ORDER BY IdEstacionCarga; END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_GetAllFavoritos
AS
BEGIN
    SET NOCOUNT ON;
    SELECT FavoritoId, ClienteId, ProductoId, FechaAgregado, Active, PriceAlertActive, PrecioObjetivo, EstadoAlerta
    FROM dbo.Favoritos
    ORDER BY FavoritoId;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_AddFavorito
    @FavoritoId INT,
    @ClienteId INT,
    @ProductoId INT,
    @FechaAgregado DATETIME,
    @Active BIT,
    @PriceAlertActive BIT,
    @PrecioObjetivo DECIMAL(10,2),
    @EstadoAlerta NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    MERGE dbo.Favoritos AS D
    USING (SELECT @FavoritoId AS FavoritoId) AS S
    ON D.FavoritoId = S.FavoritoId
    WHEN MATCHED THEN UPDATE SET ClienteId=@ClienteId,ProductoId=@ProductoId,FechaAgregado=@FechaAgregado,Active=@Active,PriceAlertActive=@PriceAlertActive,PrecioObjetivo=@PrecioObjetivo,EstadoAlerta=@EstadoAlerta
    WHEN NOT MATCHED THEN INSERT(FavoritoId,ClienteId,ProductoId,FechaAgregado,Active,PriceAlertActive,PrecioObjetivo,EstadoAlerta)
    VALUES(@FavoritoId,@ClienteId,@ProductoId,@FechaAgregado,@Active,@PriceAlertActive,@PrecioObjetivo,@EstadoAlerta);
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_UpdateFavorito
    @FavoritoId INT,
    @ClienteId INT,
    @ProductoId INT,
    @FechaAgregado DATETIME,
    @Active BIT,
    @PriceAlertActive BIT,
    @PrecioObjetivo DECIMAL(10,2),
    @EstadoAlerta NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Favoritos
    SET ClienteId=@ClienteId,ProductoId=@ProductoId,FechaAgregado=@FechaAgregado,Active=@Active,PriceAlertActive=@PriceAlertActive,PrecioObjetivo=@PrecioObjetivo,EstadoAlerta=@EstadoAlerta
    WHERE FavoritoId=@FavoritoId;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_DeleteFavorito
    @FavoritoId INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.Favoritos WHERE FavoritoId=@FavoritoId;
END;
GO


/* ---------- PROCEDIMIENTOS QUE USAN LOS CONTROLLERS ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_AddProducto
    @ProductoId INT,
    @Categoria NVARCHAR(100),
    @Nombre NVARCHAR(150),
    @UnidadMedida NVARCHAR(50),
    @Precio DECIMAL(10,2),
    @Descripcion NVARCHAR(500),
    @Peso DECIMAL(10,2),
    @FechaVencimiento DATETIME,
    @esOrganico BIT
AS
BEGIN
    SET NOCOUNT ON;
    MERGE dbo.Productos AS D
    USING (SELECT @ProductoId AS ProductoId) AS S
    ON D.ProductoId = S.ProductoId
    WHEN MATCHED THEN UPDATE SET Categoria=@Categoria, Nombre=@Nombre, UnidadMedida=@UnidadMedida, Precio=@Precio, Descripcion=@Descripcion, Peso=@Peso, FechaVencimiento=@FechaVencimiento, esOrganico=@esOrganico
    WHEN NOT MATCHED THEN INSERT(ProductoId, Categoria, Nombre, UnidadMedida, Precio, Descripcion, Peso, FechaVencimiento, esOrganico)
    VALUES(@ProductoId, @Categoria, @Nombre, @UnidadMedida, @Precio, @Descripcion, @Peso, @FechaVencimiento, @esOrganico);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_UpdateProducto
    @ProductoId INT,
    @Categoria NVARCHAR(100),
    @Nombre NVARCHAR(150),
    @UnidadMedida NVARCHAR(50),
    @Precio DECIMAL(10,2),
    @Descripcion NVARCHAR(500),
    @Peso DECIMAL(10,2),
    @FechaVencimiento DATETIME,
    @esOrganico BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Productos
    SET Categoria=@Categoria, Nombre=@Nombre, UnidadMedida=@UnidadMedida, Precio=@Precio, Descripcion=@Descripcion, Peso=@Peso, FechaVencimiento=@FechaVencimiento, esOrganico=@esOrganico
    WHERE ProductoId=@ProductoId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_DeleteProducto
    @ProductoId INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.CatalogoProducto WHERE IdProducto=@ProductoId;
    DELETE FROM dbo.Stock WHERE IdProducto=@ProductoId;
    DELETE FROM dbo.Productos WHERE ProductoId=@ProductoId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_AddCatalogo
    @IdCatalogo INT,
    @IdTienda INT,
    @NombreCatalogo NVARCHAR(150),
    @Descripcion NVARCHAR(300),
    @FechaInicio DATE,
    @FechaFin DATE,
    @FechaCreacion DATE,
    @Activo BIT,
    @Version NVARCHAR(20),
    @CreadoPor NVARCHAR(100),
    @IdsProductos NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    MERGE dbo.Catalogo AS D
    USING (SELECT @IdCatalogo AS IdCatalogo, @IdTienda AS IdTienda, @Version AS Version) AS S
    ON D.IdCatalogo=S.IdCatalogo AND D.IdTienda=S.IdTienda AND D.Version=S.Version
    WHEN MATCHED THEN UPDATE SET NombreCatalogo=@NombreCatalogo, Descripcion=@Descripcion, FechaInicio=@FechaInicio, FechaFin=@FechaFin, FechaCreacion=@FechaCreacion, Activo=@Activo, CreadoPor=@CreadoPor
    WHEN NOT MATCHED THEN INSERT(IdCatalogo, IdTienda, NombreCatalogo, Descripcion, FechaInicio, FechaFin, FechaCreacion, Activo, Version, CreadoPor)
    VALUES(@IdCatalogo, @IdTienda, @NombreCatalogo, @Descripcion, @FechaInicio, @FechaFin, @FechaCreacion, @Activo, @Version, @CreadoPor);

    DELETE FROM dbo.CatalogoProducto WHERE IdCatalogo=@IdCatalogo AND IdTienda=@IdTienda AND Version=@Version;
    INSERT INTO dbo.CatalogoProducto(IdCatalogo, IdTienda, Version, IdProducto)
    SELECT @IdCatalogo, @IdTienda, @Version, TRY_CAST(value AS INT)
    FROM STRING_SPLIT(ISNULL(@IdsProductos,''), ',')
    WHERE TRY_CAST(value AS INT) IS NOT NULL;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_UpdateCatalogo
    @IdCatalogo INT,
    @IdTienda INT,
    @NombreCatalogo NVARCHAR(150),
    @Descripcion NVARCHAR(300),
    @FechaInicio DATE,
    @FechaFin DATE,
    @FechaCreacion DATE,
    @Activo BIT,
    @Version NVARCHAR(20),
    @CreadoPor NVARCHAR(100),
    @IdsProductos NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Catalogo
    SET NombreCatalogo=@NombreCatalogo, Descripcion=@Descripcion, FechaInicio=@FechaInicio, FechaFin=@FechaFin, FechaCreacion=@FechaCreacion, Activo=@Activo, CreadoPor=@CreadoPor
    WHERE IdCatalogo=@IdCatalogo AND IdTienda=@IdTienda AND Version=@Version;

    DELETE FROM dbo.CatalogoProducto WHERE IdCatalogo=@IdCatalogo AND IdTienda=@IdTienda AND Version=@Version;
    INSERT INTO dbo.CatalogoProducto(IdCatalogo, IdTienda, Version, IdProducto)
    SELECT @IdCatalogo, @IdTienda, @Version, TRY_CAST(value AS INT)
    FROM STRING_SPLIT(ISNULL(@IdsProductos,''), ',')
    WHERE TRY_CAST(value AS INT) IS NOT NULL;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_DeleteCatalogo
    @IdCatalogo INT,
    @IdTienda INT,
    @Version NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.CatalogoProducto WHERE IdCatalogo=@IdCatalogo AND IdTienda=@IdTienda AND Version=@Version;
    DELETE FROM dbo.Catalogo WHERE IdCatalogo=@IdCatalogo AND IdTienda=@IdTienda AND Version=@Version;
END;
GO


/* ---------- INDICES DE APOYO ---------- */
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_PedidoProducto_IdPedido' AND object_id=OBJECT_ID('dbo.PedidoProducto'))
    CREATE INDEX IX_PedidoProducto_IdPedido ON dbo.PedidoProducto(IdPedido);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_ColaPedido_IdPedido' AND object_id=OBJECT_ID('dbo.ColaPedido'))
    CREATE INDEX IX_ColaPedido_IdPedido ON dbo.ColaPedido(IdPedido);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_ReporteDia_Fecha_IdTienda' AND object_id=OBJECT_ID('dbo.ReporteDia'))
    CREATE INDEX IX_ReporteDia_Fecha_IdTienda ON dbo.ReporteDia(FechaReporte, IdTienda);
GO


/* ---------- VERIFICACION FINAL ---------- */
SELECT 'Usuario' AS Tabla, COUNT(*) AS Registros FROM dbo.Usuario
UNION ALL SELECT 'Administrador',COUNT(*) FROM dbo.Administrador
UNION ALL SELECT 'Cliente',COUNT(*) FROM dbo.Cliente
UNION ALL SELECT 'CuentaUsuario',COUNT(*) FROM dbo.CuentaUsuario
UNION ALL SELECT 'Tienda',COUNT(*) FROM dbo.Tienda
UNION ALL SELECT 'EstacionEntrega',COUNT(*) FROM dbo.EstacionEntrega
UNION ALL SELECT 'Casillero',COUNT(*) FROM dbo.Casillero
UNION ALL SELECT 'Categoria',COUNT(*) FROM dbo.Categoria
UNION ALL SELECT 'Productos',COUNT(*) FROM dbo.Productos
UNION ALL SELECT 'Stock',COUNT(*) FROM dbo.Stock
UNION ALL SELECT 'InventarioTienda',COUNT(*) FROM dbo.InventarioTienda
UNION ALL SELECT 'InventarioTiendaStock',COUNT(*) FROM dbo.InventarioTiendaStock
UNION ALL SELECT 'Catalogo',COUNT(*) FROM dbo.Catalogo
UNION ALL SELECT 'CatalogoProducto',COUNT(*) FROM dbo.CatalogoProducto
UNION ALL SELECT 'Descuento',COUNT(*) FROM dbo.Descuento
UNION ALL SELECT 'Promocion',COUNT(*) FROM dbo.Promocion
UNION ALL SELECT 'CarritoCompra',COUNT(*) FROM dbo.CarritoCompra
UNION ALL SELECT 'CarritoProducto',COUNT(*) FROM dbo.CarritoProducto
UNION ALL SELECT 'Pago',COUNT(*) FROM dbo.Pago
UNION ALL SELECT 'Transaccion',COUNT(*) FROM dbo.Transaccion
UNION ALL SELECT 'Favoritos',COUNT(*) FROM dbo.Favoritos
UNION ALL SELECT 'CarteraDigital',COUNT(*) FROM dbo.CarteraDigital
UNION ALL SELECT 'EstacionCarga',COUNT(*) FROM dbo.EstacionCarga
UNION ALL SELECT 'RobotDelivery',COUNT(*) FROM dbo.RobotDelivery
UNION ALL SELECT 'Pedido_SQL_Demo',COUNT(*) FROM dbo.Pedido
UNION ALL SELECT 'Incidencia',COUNT(*) FROM dbo.Incidencia
UNION ALL SELECT 'ReporteDia',COUNT(*) FROM dbo.ReporteDia
ORDER BY Tabla;
GO

SELECT U.dni,U.nombre,U.apellidos,U.tipoUsuario,C.contrasena,A.nivel
FROM dbo.Usuario U
INNER JOIN dbo.CuentaUsuario C ON U.idUsuario=C.idUsuario
LEFT JOIN dbo.Administrador A ON U.idUsuario=A.idUsuario
WHERE U.dni IN ('00000000','22222222','99999999')
ORDER BY U.dni;
GO

EXEC dbo.usp_GetAllCatalogos;
GO

SELECT 'CarritoCompra debe quedar vacio' AS Verificacion, COUNT(*) AS Registros FROM dbo.CarritoCompra;
GO
SELECT 'CarritoProducto debe quedar vacio' AS Verificacion, COUNT(*) AS Registros FROM dbo.CarritoProducto;
GO
SELECT 'Casilleros ocupados iniciales' AS Verificacion, COUNT(*) AS Registros FROM dbo.Casillero WHERE ocupado=1 OR idPedidoAsignado IS NOT NULL;
GO
SELECT 'Robots con pedido inicial' AS Verificacion, COUNT(*) AS Registros FROM dbo.RobotDelivery WHERE PedidoActualId IS NOT NULL;
GO

/* ---------- CONSULTAS DE VERIFICACION OPERATIVA ---------- */
SELECT idTienda,nombre,pisoTienda,pabellonTienda,tiendaAbierta,horaApertura,horaCierre FROM dbo.Tienda ORDER BY idTienda;
GO
SELECT idCasillero,idTienda,idEstacionEntrega,ocupado,habilitado,ISNULL(idPedidoAsignado,0) AS idPedidoAsignado FROM dbo.Casillero ORDER BY idTienda,idCasillero;
GO
SELECT IdRobot,IdTienda,Nombre,Estado,PedidoActualId,NivelBateria FROM dbo.RobotDelivery ORDER BY IdTienda,IdRobot;
GO
SELECT U.dni,CU.contrasena,U.tipoUsuario,A.nivel,C.tarjetaRFID
FROM dbo.Usuario U
INNER JOIN dbo.CuentaUsuario CU ON U.idUsuario=CU.idUsuario
LEFT JOIN dbo.Administrador A ON U.idUsuario=A.idUsuario
LEFT JOIN dbo.Cliente C ON U.idUsuario=C.idUsuario
WHERE U.dni IN ('00000000','22222222','99999999')
ORDER BY U.dni;
GO


/* ---------- VERIFICACION RAPIDA ---------- */
SELECT IdCategoria, NombreCategoria, Activa FROM dbo.Categoria ORDER BY IdCategoria;
GO
SELECT ProductoId, Nombre, Categoria FROM dbo.Productos WHERE Categoria NOT IN (SELECT NombreCategoria FROM dbo.Categoria WHERE Activa = 1) ORDER BY ProductoId;
GO
SELECT R.IdReporteDia, R.FechaReporte, R.IdTienda, T.nombre AS NombreTienda, R.PedidosTotales, R.PedidosEntregados, R.PedidosCancelados, R.IngresosTotales, R.IncidenciasRegistradas
FROM dbo.ReporteDia R LEFT JOIN dbo.Tienda T ON R.IdTienda = T.idTienda
ORDER BY R.FechaReporte DESC, R.IdReporteDia;
GO

SELECT *  FROM Administrador;
Go

SELECT *  FROM Cliente;
Go

SELECT *  FROM Usuario;
Go

SELECT *  FROM CuentaUsuario;
Go