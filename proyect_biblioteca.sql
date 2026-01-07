-- Crear base de datos
create database biblioteca
go

use biblioteca
go

-- Tabla de Autores
create table Autores (
     id_autor int primary key identity(1,1),
    nombre_autor varchar(100) not null
)
go

-- Tabla de Categorías
create table Categorias (
   id_categoria int primary key identity(1,1),
    nombre_categoria varchar(100) not null
)
go

create table cargos (
    idcargo INT IDENTITY(1,1) PRIMARY KEY,
    descripcion VARCHAR(100) NOT NULL
)
go

create table EmpleadosBasicos (
     id_empleado      INT IDENTITY(1,1) PRIMARY KEY,
    nombre_empleado  VARCHAR(100) NOT NULL,
    cargo            VARCHAR(50)  NULL,
    email            VARCHAR(100) NULL
)
go

-- Tabla de Editoriales
create table Editoriales (
    id_editorial int primary key identity(1,1),
    nombre_editorial varchar(100) not null
)
go

-- Tabla de Empleados con login
create table empleados (
    id_empleado int primary key identity(1,1),
    nombre_empleado varchar(100) not null,
    cargo varchar(50),
    email varchar(100) unique not null,
    contraseña varbinary(64) not null,
    idcargo int not null,
    constraint fk_empleados_cargos foreign key (idcargo) references cargos(idcargo)
)
go


-- Tabla de Usuarios
create table Usuarios (
   id_usuario int identity(1,1) primary key,
    nombre varchar(100) not null,
    apellido varchar(100) not null,
    correo varchar(100) null,
    telefono varchar(20),
    direccion varchar(255),
    fecha_registro date not null,
    dni varchar(10) null 
)
go


-- Tabla de Libros
create table Libros (
     id_libro int primary key identity(1,1),
    titulo varchar(150) not null,
    id_autor int not null,
    id_categoria int not null,
    id_editorial int not null,
    stock int not null,
    id_empleado int not null,

    foreign key (id_autor) references Autores(id_autor),
    foreign key (id_categoria) references Categorias(id_categoria),
    foreign key (id_editorial) references Editoriales(id_editorial),
    foreign key (id_empleado) references Empleados(id_empleado)
)
go



-- Tabla de Préstamos
create table Prestamos (
    id_prestamo int primary key identity(1,1),
    id_libro int not null,
    id_usuario int not null,
    fecha_prestamo date not null default getdate(),
    fecha_devolucion date null,
    estado varchar(20) not null,

    foreign key (id_libro) references libros(id_libro),
    foreign key (id_usuario) references usuarios(id_usuario)
)
go

create table reporte_prestamos (
    id_prestamo int primary key,
    titulo varchar(100),
    nombre_usuario varchar(100),
    apellido_usuario varchar(100),
    dni_usuario varchar(20),
    fecha_prestamo date,
    estado varchar(50)
)
go


-- inserts de categorias
insert into categorias(nombre_categoria) 
values ('romance'), ('suspenso'), ('drama juvenil'), ('cuento'),
       ('ciencia ficción'), ('fantasía'), ('aventura'), ('histórica'),
       ('biografía'), ('thriller'), ('poesía'), ('misterio'),
       ('horror'), ('ensayo'), ('filosofía'), ('arte'),
       ('religión'), ('autoayuda'), ('literatura clásica'), ('novela gráfica'),
       ('literatura infantil'), ('humor'), ('política'), ('literatura contemporánea');

-- insert de empleado con hash en varbinary
insert into empleados(nombre_empleado, cargo, email, contraseña)
values ('maite ayala', 'admi', 'maite.ayala@biblioteca.com', hashbytes('SHA2_256', '202315'))
go

-- Insertar un nuevo empleado
insert into Empleados (nombre_empleado, cargo, email, contraseña)
values ('Juan Pérez', 'librero', 'juan.perez@biblioteca.com', hashbytes('SHA2_256', '12345'));
go



-- inserts de prestamos (ejemplo)
insert into prestamos (id_libro, id_usuario, fecha_prestamo, estado)
values (1, 1, getdate(), 'prestado')

insert into prestamos (id_libro, id_usuario, fecha_prestamo, fecha_devolucion, estado)
values (1, 1, getdate(), getdate(), 'devuelto')
go


--login 
create or alter procedure sp_login_empleado
    @opcion varchar(20), -- 'login' o 'registrar'
    @email varchar(100),
    @contraseña varchar(100),
    @nombre_empleado varchar(100) = null,
    @cargo varchar(50) = null
as
begin
    set nocount on;

    if @opcion = 'login'
    begin
        if @email is null or @contraseña is null
        begin
            raiserror('El correo y la contraseña no pueden ser nulos.', 16, 1);
            return;
        end

        select id_empleado, nombre_empleado, cargo
        from empleados
        where email = @email
          and contraseña = hashbytes('SHA2_256', @contraseña);
    end

    else if @opcion = 'registrar'
    begin
        if @email is null or @contraseña is null or @nombre_empleado is null or @cargo is null
        begin
            raiserror('Todos los campos son obligatorios para registrar un nuevo empleado.', 16, 1);
            return;
        end

        if exists (select 1 from empleados where email = @email)
        begin
            raiserror('Ya existe un empleado con este correo.', 16, 1);
            return;
        end

        insert into empleados (nombre_empleado, email, contraseña, cargo)
        values (@nombre_empleado, @email, hashbytes('SHA2_256', @contraseña), @cargo);

        print 'Empleado registrado correctamente.';
    end

    else
    begin
        raiserror('Opción no válida. Usa "login" o "registrar".', 16, 1);
    end
end
go

exec sp_login_empleado 
    @email = 'maite.ayala@biblioteca.com', 
    @contraseña = '202315'
go

create or alter procedure sp_crud_libros
    @opcion varchar(20),
    @id_libro int = null,
    @titulo varchar(150) = null,
    @nombre_autor varchar(100) = null,
    @nombre_categoria varchar(100) = null,
    @nombre_editorial varchar(100) = null,
    @stock int = null,
    @id_empleado int = null,
    @searchterm varchar(100) = null
as
begin
    set nocount on;

    declare @id_autor int, @id_categoria int, @id_editorial int;

    -- Insertar o actualizar entidades
    if @opcion in ('insertar', 'actualizar')
    begin
        -- Buscar o insertar autor
        select @id_autor = id_autor from Autores where nombre_autor = @nombre_autor;
        if @id_autor is null
        begin
            insert into Autores(nombre_autor) values (@nombre_autor);
            set @id_autor = scope_identity();
        end

        -- Buscar o insertar categoria
        select @id_categoria = id_categoria from Categorias where nombre_categoria = @nombre_categoria;
        if @id_categoria is null
        begin
            insert into Categorias(nombre_categoria) values (@nombre_categoria);
            set @id_categoria = scope_identity();
        end

        -- Buscar o insertar editorial
        select @id_editorial = id_editorial from Editoriales where nombre_editorial = @nombre_editorial;
        if @id_editorial is null
        begin
            insert into Editoriales(nombre_editorial) values (@nombre_editorial);
            set @id_editorial = scope_identity();
        end
    end

    -- Insertar un nuevo libro
    if @opcion = 'insertar'
    begin
        insert into Libros(titulo, id_autor, id_categoria, id_editorial, stock, id_empleado)
        values (@titulo, @id_autor, @id_categoria, @id_editorial, @stock, @id_empleado);
    end

    -- Actualizar libro existente
    else if @opcion = 'actualizar'
    begin
        update Libros
        set titulo = @titulo,
            id_autor = @id_autor,
            id_categoria = @id_categoria,
            id_editorial = @id_editorial,
            stock = @stock
        where id_libro = @id_libro;
    end

    -- Eliminar libro
    else if @opcion = 'eliminar'
    begin
        delete from Libros where id_libro = @id_libro;
    end

    -- Consultar todos los libros
    else if @opcion = 'consultar'
    begin
        select l.id_libro, l.titulo, a.nombre_autor, c.nombre_categoria, e.nombre_editorial, 
               l.stock, emp.nombre_empleado
        from Libros l
        join Autores a on l.id_autor = a.id_autor
        join Categorias c on l.id_categoria = c.id_categoria
        join Editoriales e on l.id_editorial = e.id_editorial
        join Empleados emp on l.id_empleado = emp.id_empleado;
    end

    -- Consultar libro por ID
    else if @opcion = 'consultar_id'
    begin
        select l.id_libro, l.titulo, a.nombre_autor, c.nombre_categoria, e.nombre_editorial, 
               l.stock, emp.nombre_empleado
        from Libros l
        join Autores a on l.id_autor = a.id_autor
        join Categorias c on l.id_categoria = c.id_categoria
        join Editoriales e on l.id_editorial = e.id_editorial
        join Empleados emp on l.id_empleado = emp.id_empleado
        where l.id_libro = @id_libro;
    end

    -- Consultar libros con término de búsqueda
    else if @opcion = 'consultar_todo'
    begin
        select l.id_libro, l.titulo, a.nombre_autor, c.nombre_categoria, e.nombre_editorial, 
               l.stock, emp.nombre_empleado
        from Libros l
        join Autores a on l.id_autor = a.id_autor
        join Categorias c on l.id_categoria = c.id_categoria
        join Editoriales e on l.id_editorial = e.id_editorial
        join Empleados emp on l.id_empleado = emp.id_empleado
        where 
            (@searchterm is null or
            l.titulo like '%' + @searchterm + '%' or
            a.nombre_autor like '%' + @searchterm + '%' or
            c.nombre_categoria like '%' + @searchterm + '%' or
            e.nombre_editorial like '%' + @searchterm + '%' or
            emp.nombre_empleado like '%' + @searchterm + '%');
    end
end
go


--✅ Insertar un libro
exec sp_crud_libros 'insertar', null, 'Boulevard', 'Flor M. Salvador', 'Romance', 'ALBA',  30,  1
go
exec sp_crud_libros 'insertar', null,  'Cien años de soledad', 'Gabriel García Márquez', 'Ficción', 'ALBA', 10, 1
go
exec sp_crud_libros 'insertar', null, '1984', 'George Orwell', 'Ficción', 'ALBA', 15, 1
go
exec sp_crud_libros 'insertar', null, 'El amor en los tiempos del cólera','Gabriel García Márquez', 'Romance', 'ALBA', 8, 1
go
exec sp_crud_libros 'insertar', null, 'El alquimista', 'Paulo Coelho',  'Ficción', 'ALBA', 12, 1
go
exec sp_crud_libros 'insertar', null, 'Harry Potter y la piedra filosofal', 'J.K. Rowling', 'Fantasía', 'ALBA', 25, 1
go
exec sp_crud_libros 'insertar', null, 'El principito', 'Antoine de Saint-Exupéry', 'Cuento', 'ALBA', 30, 1
go
exec sp_crud_libros 'insertar', null, 'Orgullo y prejuicio', 'Jane Austen', 'Romance', 'ALBA', 18, 1
go
exec sp_crud_libros 'insertar', null,'Los miserables','Victor Hugo', 'Clásico', 'ALBA', 10, 1
go
exec sp_crud_libros 'insertar', null, 'Don Quijote de la Mancha', 'Miguel de Cervantes', 'Clásico', 'ALBA', 15, 1
go
exec sp_crud_libros 'insertar', null, 'Rayuela', 'Julio Cortázar', 'Ficción', 'ALBA', 12, 1
go
exec sp_crud_libros 'insertar', null, 'Crónica de una muerte anunciada', 'Gabriel García Márquez', 'Ficción', 'ALBA', 10, 1
go
exec sp_crud_libros 'insertar', null, 'Fahrenheit 451', 'Ray Bradbury', 'Ciencia ficción', 'ALBA', 14, 1
go
exec sp_crud_libros 'insertar', null, 'Ensayo sobre la ceguera', 'José Saramago', 'Ficción', 'ALBA', 11, 1
go
exec sp_crud_libros 'insertar', null, 'Los juegos del hambre', 'Suzanne Collins', 'Distopía', 'ALBA', 20, 1
go
exec sp_crud_libros 'insertar', null, 'It', 'Stephen King', 'Terror', 'ALBA', 9, 1
go
exec sp_crud_libros 'insertar', null, 'Carrie', 'Stephen King', 'Terror', 'ALBA', 8, 1
go
exec sp_crud_libros 'insertar', null, 'El código Da Vinci', 'Dan Brown', 'Suspenso', 'ALBA', 16, 1
go
exec sp_crud_libros 'insertar', null, 'Inferno', 'Dan Brown', 'Suspenso', 'ALBA', 13, 1
go
exec sp_crud_libros 'insertar', null, 'El Hobbit', 'J.R.R. Tolkien', 'Fantasía', 'ALBA', 10, 1
go
exec sp_crud_libros 'insertar', null, 'El señor de los anillos', 'J.R.R. Tolkien', 'Fantasía', 'ALBA', 18, 1
go
exec sp_crud_libros 'insertar', null, 'Boulevard', 'Flor M. Salvador', 'drama juvenil', 'ALBA', 20, 1 
go
exec sp_crud_libros 'insertar', null, 'Culpa Mia', 'Mercedes Ron', 'drama juvenil', 'ALBA', 20, 1 
go

DELETE FROM Prestamos;
DELETE FROM Libros;
DBCC CHECKIDENT ('Libros', RESEED, 0);


--📋 Consultar todos los libros
exec sp_crud_libros 'consultar' 
go

--🔍 Consultar un libro por ID (ejemplo: ID = 5)

exec sp_crud_libros 
    'consultar_id', 
    1
go
--🔄 Actualizar un libro
exec sp_crud_libros 
    'actualizar', 
    1, 
    'El principito', 
    'Antoine de Saint-Exupéry', 
    'Cuento',  
    'Emecé', 
    30,  
    1  
go

--🗑️ Eliminar un libro por ID
exec sp_crud_libros 
    'eliminar', 
    21
go


--PROCEDIMIENTO PARA PRÉSTAMOS-
CREATE OR ALTER PROCEDURE usp_registrar_prestamo
    @opcion NVARCHAR(50),
    @nombre_usuario NVARCHAR(100) = NULL,
    @nombre_libro NVARCHAR(100) = NULL,
    @estado NVARCHAR(20) = NULL,
    @fecha_prestamo DATETIME = NULL,
    @id_prestamo INT = NULL
AS
BEGIN
    -- Opción para insertar préstamo
    IF @opcion = 'insertar'
    BEGIN
        DECLARE @id_usuario INT, @id_libro INT;

        -- Intentar obtener el ID del usuario por su nombre completo
        SELECT @id_usuario = id_usuario
        FROM usuarios
        WHERE nombre + ' ' + apellido = @nombre_usuario;

        -- Si el usuario no existe, crear uno nuevo
IF @id_usuario IS NULL
BEGIN
    DECLARE @nombre NVARCHAR(50), @apellido NVARCHAR(50);

    -- Manejar nombres sin espacio (solo nombre o solo apellido)
    IF CHARINDEX(' ', @nombre_usuario) > 0
    BEGIN
        SET @nombre = LEFT(@nombre_usuario, CHARINDEX(' ', @nombre_usuario) - 1);
        SET @apellido = LTRIM(RIGHT(@nombre_usuario, LEN(@nombre_usuario) - CHARINDEX(' ', @nombre_usuario)));
    END
    ELSE
    BEGIN
        SET @nombre = @nombre_usuario;
        SET @apellido = '-'; -- Coloca un guion o texto por defecto
    END

    INSERT INTO usuarios (nombre, apellido, fecha_registro)
    VALUES (@nombre, @apellido, GETDATE());

    -- Obtener el ID del nuevo usuario recién insertado
    SET @id_usuario = SCOPE_IDENTITY();
END


        -- Obtener el ID del libro por su título
        SELECT @id_libro = id_libro
        FROM libros
        WHERE titulo = @nombre_libro;

        -- Verificar si se encontró el libro
        IF @id_libro IS NULL
        BEGIN
            PRINT 'Libro no encontrado.';
            RETURN;
        END

        -- Insertar el préstamo con los valores obtenidos
        INSERT INTO prestamos (id_usuario, id_libro, estado, fecha_prestamo)
        VALUES (@id_usuario, @id_libro, @estado, @fecha_prestamo);

        PRINT 'Préstamo registrado correctamente.';
    END

    -- Opción para consultar todos los préstamos
    ELSE IF @opcion = 'consultar_todos'
    BEGIN
        SELECT
            p.id_prestamo,
            u.nombre + ' ' + u.apellido AS nombre_completo,
            l.titulo AS libro_prestado,
            p.estado,
            p.fecha_prestamo
        FROM prestamos p
        JOIN usuarios u ON p.id_usuario = u.id_usuario
        JOIN libros l ON p.id_libro = l.id_libro;
    END

    -- Opción para consultar préstamo por ID
    ELSE IF @opcion = 'consultarxid'
    BEGIN
        -- Verificar si se proporcionó un ID válido
        IF @id_prestamo IS NULL
        BEGIN
            PRINT 'ID de préstamo no proporcionado.';
            RETURN;
        END

        SELECT
            p.id_prestamo,
            u.nombre + ' ' + u.apellido AS nombre_completo,
            l.titulo AS libro_prestado,
            p.estado,
            p.fecha_prestamo
        FROM prestamos p
        JOIN usuarios u ON p.id_usuario = u.id_usuario
        JOIN libros l ON p.id_libro = l.id_libro
        WHERE p.id_prestamo = @id_prestamo;
    END

    -- Opción para eliminar préstamo por ID
    ELSE IF @opcion = 'eliminar'
    BEGIN
        -- Verificar si se proporcionó un ID válido
        IF @id_prestamo IS NULL
        BEGIN
            PRINT 'ID de préstamo no proporcionado.';
            RETURN;
        END

        -- Eliminar préstamo por ID
        DELETE FROM prestamos
        WHERE id_prestamo = @id_prestamo;

        PRINT 'Préstamo eliminado correctamente.';
    END

    -- Opción para actualizar préstamo
    ELSE IF @opcion = 'actualizar'
    BEGIN
        -- Verificar si se proporcionó un ID válido
        IF @id_prestamo IS NULL
        BEGIN
            PRINT 'ID de préstamo no proporcionado.';
            RETURN;
        END

        -- Verificar si los campos necesarios fueron proporcionados para actualizar
        IF @estado IS NULL AND @fecha_prestamo IS NULL
        BEGIN
            PRINT 'No se proporcionaron valores para actualizar.';
            RETURN;
        END

        -- Actualizar préstamo
        UPDATE prestamos
        SET 
            estado = COALESCE(@estado, estado), 
            fecha_prestamo = COALESCE(@fecha_prestamo, fecha_prestamo)
        WHERE id_prestamo = @id_prestamo;

        PRINT 'Préstamo actualizado correctamente.';
    END

    -- Opción para obtener reporte por usuario
    ELSE IF @opcion = 'reporte_por_usuario'
    BEGIN
        SELECT
            u.nombre + ' ' + u.apellido AS nombre_completo,
            u.dni,
            l.titulo AS libro_prestado,
            p.estado,
            COUNT(p.id_prestamo) AS libros_prestados
        FROM prestamos p
        JOIN usuarios u ON p.id_usuario = u.id_usuario
        JOIN libros l ON p.id_libro = l.id_libro
        GROUP BY u.id_usuario, u.nombre, u.apellido, u.dni, l.titulo, p.estado
        ORDER BY libros_prestados DESC;
    END
END
GO


EXEC usp_registrar_prestamo @opcion = 'reporte_por_usuario';


-- registrar préstamos 
exec usp_registrar_prestamo 'insertar', 'maria Pérez', 'Culpa Mia', 'prestado', '2025-05-10';
go

exec usp_registrar_prestamo 'insertar', 'Juan Pérez', 'Cien años de soledad', 'prestado', '2025-05-10';
go

exec usp_registrar_prestamo 'insertar', 'Sandra Herrera', '1984', 'prestado', '2025-05-10';
go

exec usp_registrar_prestamo 'insertar', 'José Luis Vargas', 'El amor en los tiempos del cólera', 'prestado', '2025-05-10';
go

exec usp_registrar_prestamo 'insertar', 'Andrés Gómez', 'El alquimista', 'prestado', '2025-05-10';
go

exec usp_registrar_prestamo 'insertar', 'Verónica Díaz', 'Harry Potter y la piedra filosofal', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'David Martínez', 'El principito', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'Patricia León', 'Orgullo y prejuicio', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'Carlos Sánchez', 'Los miserables', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'Margarita Salazar', 'Don Quijote de la Mancha', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'Martín Paredes', 'Rayuela', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'Laura Gómez', 'Crónica de una muerte anunciada', 'prestado', '2025-05-10';
go
exec usp_registrar_prestamo 'insertar', 'José Hernández', 'Fahrenheit 451', 'prestado', '2025-05-10';
go

--Consultar todos los préstamos:
exec usp_registrar_prestamo 'consultar_todos'
go

--Consultar un préstamo por ID:
exec usp_registrar_prestamo 'consultarxid', NULL, NULL, NULL, NULL, 1
go

--Actualizar un préstamo:
exec usp_registrar_prestamo 'actualizar', NULL, NULL, 'devuelto', NULL, 1;

--Eliminar un préstamo:
exec usp_registrar_prestamo 'eliminar', NULL, NULL, NULL, NULL, 1
go

--reportes
exec usp_registrar_prestamo 'reporte_por_usuario'
go

delete from Prestamos;

DBCC CHECKIDENT ('Prestamos', RESEED, 0);
SELECT * FROM Prestamos
go



create or alter procedure sp_crud_empleadosbasicos
    @opcion varchar(20),
    @id_empleado int = null,
    @nombre_empleado varchar(100) = null,
    @email varchar(100) = null,
    @cargo varchar(50) = null,
    @searchterm varchar(100) = null
as
begin
    set nocount on;

    -- insertar
    if @opcion = 'insertar'
    begin
        insert into empleadosbasicos (nombre_empleado, email, cargo)
        values (@nombre_empleado, @email, @cargo);
    end

    -- actualizar
    else if @opcion = 'actualizar'
    begin
        update empleadosbasicos
        set nombre_empleado = @nombre_empleado,
            email = @email,
            cargo = @cargo
        where id_empleado = @id_empleado;
    end

    -- eliminar
    else if @opcion = 'eliminar'
    begin
        delete from empleadosbasicos
        where id_empleado = @id_empleado;
    end

    -- consultar todos (con o sin término de búsqueda)
    else if @opcion = 'consultar_todo'
    begin
        select * from empleadosbasicos
        where 
            (@searchterm is null or
            nombre_empleado like '%' + @searchterm + '%' or
            email like '%' + @searchterm + '%' or
            cargo like '%' + @searchterm + '%');
    end

    -- consultar por id
    else if @opcion = 'consultar_id'
    begin
        select * from empleadosbasicos
        where id_empleado = @id_empleado;
    end
end
go

-- insertar
exec sp_crud_empleadosbasicos 'insertar', null, 'Lucía Gómez', 'lucia@biblioteca.com', 'Atención al cliente';

-- consultar todos
exec sp_crud_empleadosbasicos 'consultar_todo';

-- consultar por id
exec sp_crud_empleadosbasicos 'consultar_id', 1;

-- actualizar
exec sp_crud_empleadosbasicos 'actualizar', 1, 'Lucía Gómez', 'lucia@biblioteca.com', 'Supervisora';

-- eliminar
exec sp_crud_empleadosbasicos 'eliminar', 1;
