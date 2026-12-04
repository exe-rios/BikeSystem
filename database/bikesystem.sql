-- Habilitar extensión oficial de PostgreSQL para búsqueda por similitud y subcadenas masivas
CREATE EXTENSION IF NOT EXISTS pg_trgm;
-- 1. TABLAS INDEPENDIENTES

CREATE TABLE Usuario (
    id_usuario INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_usuario VARCHAR(50) NOT NULL UNIQUE CONSTRAINT chk_usuario_nombre_min CHECK (length(trim(nombre_usuario)) >= 3),
    contrasena VARCHAR(255) NOT NULL,
    rol VARCHAR(20) NOT NULL CONSTRAINT chk_usuario_rol CHECK (rol IN ('EMPLEADO', 'ADMIN', 'SUPERADMIN')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Cliente (
    id_cliente INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL CONSTRAINT chk_cliente_nombre_min CHECK (length(trim(nombre)) >= 2),
    apellido VARCHAR(100) NOT NULL CONSTRAINT chk_cliente_apellido_min CHECK (length(trim(apellido)) >= 2),
    dni VARCHAR(20) UNIQUE CONSTRAINT chk_cliente_dni_min CHECK (dni IS NULL OR length(trim(dni)) >= 6),
    telefono VARCHAR(20),
    email VARCHAR(100),
    direccion VARCHAR(200),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Proveedor (
    id_proveedor INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_empresa VARCHAR(100) NOT NULL CONSTRAINT chk_prov_nombre_min CHECK (length(trim(nombre_empresa)) >= 2),
    cuit VARCHAR(20) UNIQUE,
    telefono VARCHAR(20),
    email VARCHAR(100),
    direccion VARCHAR(200),
    cotizacion_dolar DECIMAL(10, 2) NULL CONSTRAINT chk_prov_cotizacion CHECK (cotizacion_dolar IS NULL OR cotizacion_dolar > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Productos (
    id_producto INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_proveedor INT NULL,
    codigo VARCHAR(50) NULL,
    nombre VARCHAR(100) NOT NULL CONSTRAINT chk_prod_nombre_min CHECK (length(trim(nombre)) >= 2),
    marca VARCHAR(50),
    modelo VARCHAR(50) NULL,
    tipo_prod VARCHAR(50) NOT NULL CONSTRAINT chk_prod_tipo_valido CHECK (LOWER(tipo_prod) IN ('bicicleta', 'repuesto', 'accesorio')),
    cantidad INT DEFAULT 0 CONSTRAINT chk_productos_cantidad CHECK (cantidad >= 0),
    precio DECIMAL(10, 2) DEFAULT 0 CONSTRAINT chk_productos_precio CHECK (precio >= 0),
    moneda VARCHAR(3) NOT NULL DEFAULT 'ARS' CONSTRAINT chk_prod_moneda CHECK (moneda IN ('ARS', 'USD')),
    precio_usd DECIMAL(10, 2) NULL CONSTRAINT chk_prod_precio_usd CHECK (precio_usd IS NULL OR precio_usd >= 0),
    costo_usd DECIMAL(10, 2) NULL CONSTRAINT chk_prod_costo_usd CHECK (costo_usd IS NULL OR costo_usd >= 0),
    porcentaje_ganancia DECIMAL(8, 4) NULL CONSTRAINT chk_prod_ganancia CHECK (porcentaje_ganancia IS NULL OR porcentaje_ganancia >= 0),
    porcentaje_reventa DECIMAL(8, 4) NULL CONSTRAINT chk_prod_porc_reventa CHECK (porcentaje_reventa IS NULL OR porcentaje_reventa >= 0),
    precio_reventa DECIMAL(10, 2) NULL CONSTRAINT chk_prod_precio_reventa CHECK (precio_reventa IS NULL OR precio_reventa >= 0),
    precio_reventa_usd DECIMAL(10, 2) NULL CONSTRAINT chk_prod_precio_reventa_usd CHECK (precio_reventa_usd IS NULL OR precio_reventa_usd >= 0),
    porcentaje_lista DECIMAL(8, 4) NULL CONSTRAINT chk_prod_porc_lista CHECK (porcentaje_lista IS NULL OR porcentaje_lista >= 0),
    precio_lista DECIMAL(10, 2) NULL CONSTRAINT chk_prod_precio_lista CHECK (precio_lista IS NULL OR precio_lista >= 0),
    precio_lista_usd DECIMAL(10, 2) NULL CONSTRAINT chk_prod_precio_lista_usd CHECK (precio_lista_usd IS NULL OR precio_lista_usd >= 0),
    stock_minimo INT DEFAULT 0 CONSTRAINT chk_productos_stock_minimo CHECK (stock_minimo >= 0),
    activo BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_prod_proveedor FOREIGN KEY (id_proveedor) REFERENCES Proveedor(id_proveedor) ON DELETE SET NULL
);

CREATE TABLE Configuracion_Sistema (
    clave VARCHAR(50) PRIMARY KEY,
    valor VARCHAR(100) NOT NULL,
    updated_by INT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_config_usuario FOREIGN KEY (updated_by) REFERENCES Usuario(id_usuario) ON DELETE SET NULL
);

INSERT INTO Configuracion_Sistema (clave, valor) VALUES ('cotizacion_dolar', '1.00') ON CONFLICT (clave) DO NOTHING;

CREATE TABLE Producto_BiciNueva (
    id_producto INT PRIMARY KEY,
    marca VARCHAR(50) NULL,
    color VARCHAR(30) NULL,
    rodado VARCHAR(20) NULL,
    talle VARCHAR(20) NULL,
    genero VARCHAR(20) NOT NULL CONSTRAINT chk_bicinueva_genero CHECK (LOWER(genero) IN ('hombre', 'mujer', 'unisex', 'niño/a')),
    CONSTRAINT fk_bicinueva_prod FOREIGN KEY (id_producto) REFERENCES Productos(id_producto) ON DELETE CASCADE
);

CREATE TABLE Metodo_Pago (
    id_metodo_pago INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO Metodo_Pago (nombre) VALUES 
('Efectivo'),
('Tarjeta de debito'),
('Tarjeta de credito'),  
('Transferencia Bancaria'), 
('Mercado Pago'),
('Cheque');

-- 2. TABLAS DEPENDIENTES

CREATE TABLE Bicicleta (
    id_bicicleta INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente INT NOT NULL,
    id_venta_origen INT NULL,
    marca VARCHAR(50) NOT NULL CONSTRAINT chk_bici_marca_min CHECK (length(trim(marca)) >= 1),
    modelo VARCHAR(50),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_bici_cliente FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente) ON DELETE RESTRICT,
    CONSTRAINT fk_bici_venta FOREIGN KEY (id_venta_origen) REFERENCES Venta(id_venta) ON DELETE SET NULL
);

-- 3. TABLAS TRANSACCIONALES (Cabeceras)

CREATE TABLE Venta (
    id_venta INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente INT NOT NULL,
    id_usuario INT NOT NULL,
    id_metodo_pago INT NOT NULL DEFAULT 1,
    fecha DATE NOT NULL DEFAULT CURRENT_DATE,
    costo_total DECIMAL(10, 2) NOT NULL DEFAULT 0 CONSTRAINT chk_venta_costo_total CHECK (costo_total >= 0),
    estado VARCHAR(20) NOT NULL DEFAULT 'COMPLETADA' CONSTRAINT chk_venta_estado CHECK (estado IN ('COMPLETADA', 'ANULADA')),
    fecha_anulacion TIMESTAMPTZ NULL,
    motivo_anulacion TEXT NULL,
    cliente_nombre VARCHAR(100) NULL,
    cliente_apellido VARCHAR(100) NULL,
    cliente_dni VARCHAR(20) NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_venta_cliente FOREIGN KEY (id_cliente) REFERENCES Cliente(id_cliente) ON DELETE RESTRICT,
    CONSTRAINT fk_venta_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario) ON DELETE RESTRICT,
    CONSTRAINT fk_venta_metodo FOREIGN KEY (id_metodo_pago) REFERENCES Metodo_Pago(id_metodo_pago) ON DELETE RESTRICT
);

CREATE TABLE Reparacion (
    id_reparacion INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_bicicleta INT NOT NULL,
    id_usuario INT NOT NULL,
    fecha_ingreso DATE NOT NULL DEFAULT CURRENT_DATE,
    fecha_egreso DATE,
    estado VARCHAR(50) NOT NULL CONSTRAINT chk_reparacion_estado_valido CHECK (estado IN ('Recibida', 'En Reparación', 'Lista', 'Entregada')),
    descripcion TEXT,
    costo_mano_obra DECIMAL(10, 2) DEFAULT 0 CONSTRAINT chk_reparacion_mano_obra CHECK (costo_mano_obra >= 0),
    costo_total DECIMAL(10, 2) DEFAULT 0 CONSTRAINT chk_reparacion_costo_total CHECK (costo_total >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_rep_bicicleta FOREIGN KEY (id_bicicleta) REFERENCES Bicicleta(id_bicicleta) ON DELETE RESTRICT,
    CONSTRAINT fk_rep_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario) ON DELETE RESTRICT
);

CREATE TABLE Pago_Proveedor (
    id_pago INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_proveedor INT NOT NULL,
    id_usuario INT NOT NULL,
    id_metodo_pago INT NOT NULL, 
    fecha DATE NOT NULL DEFAULT CURRENT_DATE,
    monto_total DECIMAL(10, 2) NOT NULL CONSTRAINT chk_pago_monto_total CHECK (monto_total > 0),
    moneda VARCHAR(3) NOT NULL DEFAULT 'ARS' CONSTRAINT chk_pago_moneda CHECK (moneda IN ('ARS', 'USD')),
    monto_usd DECIMAL(10, 2) NULL CONSTRAINT chk_pago_monto_usd CHECK (monto_usd IS NULL OR monto_usd >= 0),
    cotizacion_dolar DECIMAL(10, 2) NULL CONSTRAINT chk_pago_cotizacion CHECK (cotizacion_dolar IS NULL OR cotizacion_dolar > 0),
    observaciones TEXT,	
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_pago_prov FOREIGN KEY (id_proveedor) REFERENCES Proveedor(id_proveedor) ON DELETE RESTRICT,
    CONSTRAINT fk_pago_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario) ON DELETE RESTRICT,
    CONSTRAINT fk_pago_metodo FOREIGN KEY (id_metodo_pago) REFERENCES Metodo_Pago(id_metodo_pago) ON DELETE RESTRICT
);

CREATE TABLE Pago_Proveedor_Pendiente (
    id_pendiente INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_proveedor INT NOT NULL,
    id_usuario INT NOT NULL,
    id_pago_inicial INT NULL,
    numero_factura VARCHAR(60) NULL,
    fecha_factura VARCHAR(30) NULL,
    monto_factura_total DECIMAL(12, 2) NOT NULL CONSTRAINT chk_pend_total CHECK (monto_factura_total > 0),
    monto_pagado DECIMAL(12, 2) NOT NULL DEFAULT 0 CONSTRAINT chk_pend_pagado CHECK (monto_pagado >= 0),
    saldo_pendiente DECIMAL(12, 2) NOT NULL CONSTRAINT chk_pend_saldo CHECK (saldo_pendiente >= 0),
    moneda VARCHAR(3) NOT NULL DEFAULT 'ARS' CONSTRAINT chk_pend_moneda CHECK (moneda IN ('ARS', 'USD')),
    fecha_proximo_pago DATE NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE' CONSTRAINT chk_pend_estado CHECK (estado IN ('PENDIENTE', 'PAGADO', 'CANCELADO')),
    observaciones TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_pend_prov FOREIGN KEY (id_proveedor) REFERENCES Proveedor(id_proveedor) ON DELETE RESTRICT,
    CONSTRAINT fk_pend_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario) ON DELETE RESTRICT,
    CONSTRAINT fk_pend_pago_inicial FOREIGN KEY (id_pago_inicial) REFERENCES Pago_Proveedor(id_pago) ON DELETE SET NULL
);

-- 4. TABLAS TRANSACCIONALES (Detalles)

CREATE TABLE Detalle_Venta (
    id_detalle_venta INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_venta INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL CONSTRAINT chk_detventa_cantidad CHECK (cantidad > 0),
    precio_unitario DECIMAL(10, 2) NOT NULL,
    costo_total DECIMAL(10, 2) NOT NULL,
    primer_service_realizado BOOLEAN NOT NULL DEFAULT false,
    fecha_primer_service DATE NULL,
    observaciones_service TEXT NULL,
    id_usuario_service INT NULL,
    service_excepcion BOOLEAN NOT NULL DEFAULT false,
    CONSTRAINT fk_detventa_venta FOREIGN KEY (id_venta) REFERENCES Venta(id_venta) ON DELETE CASCADE,
    CONSTRAINT fk_detventa_prod FOREIGN KEY (id_producto) REFERENCES Productos(id_producto) ON DELETE RESTRICT,
    CONSTRAINT fk_detventa_usuario_service FOREIGN KEY (id_usuario_service) REFERENCES Usuario(id_usuario) ON DELETE SET NULL
);

CREATE TABLE Detalle_Reparacion (
    id_detalle_rep INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_reparacion INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL CONSTRAINT chk_detrep_cantidad CHECK (cantidad > 0),
    precio_unitario DECIMAL(10, 2) NOT NULL,
    costo_total DECIMAL(10, 2) NOT NULL,
    CONSTRAINT fk_detrep_rep FOREIGN KEY (id_reparacion) REFERENCES Reparacion(id_reparacion) ON DELETE CASCADE,
    CONSTRAINT fk_detrep_prod FOREIGN KEY (id_producto) REFERENCES Productos(id_producto) ON DELETE RESTRICT
);

CREATE TABLE Movimiento_Stock (
    id_movimiento INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_producto INT NOT NULL,
    id_usuario INT NOT NULL,
    tipo_movimiento VARCHAR(20) NOT NULL CONSTRAINT chk_mov_tipo CHECK (tipo_movimiento IN ('INGRESO', 'EGRESO')),
    cantidad INT NOT NULL CONSTRAINT chk_mov_cant CHECK (cantidad > 0),
    motivo VARCHAR(100) NOT NULL,
    observaciones TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mov_prod FOREIGN KEY (id_producto) REFERENCES Productos(id_producto) ON DELETE RESTRICT,
    CONSTRAINT fk_mov_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario) ON DELETE RESTRICT
);

CREATE TABLE Bitacora_Actividad (
    id_bitacora INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_usuario INT NULL,
    nombre_usuario VARCHAR(50) NOT NULL,
    modulo VARCHAR(50) NOT NULL,
    accion VARCHAR(100) NOT NULL,
    descripcion TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_bitacora_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario) ON DELETE SET NULL
);

CREATE TABLE Log_Sistema (
    id_log INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nivel VARCHAR(10) NOT NULL CONSTRAINT chk_log_sistema_nivel CHECK (nivel IN ('INFO', 'WARN', 'ERROR')),
    origen VARCHAR(40) NOT NULL,
    equipo VARCHAR(100) NOT NULL,
    usuario VARCHAR(60) NULL,
    mensaje TEXT NOT NULL,
    detalle TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 5. FUNCIÓN TRIGGER DE AUDITORÍA 

CREATE OR REPLACE FUNCTION actualizar_timestamp_modificacion()
RETURNS TRIGGER 
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_productos_updated_at BEFORE UPDATE ON Productos FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_cliente_updated_at BEFORE UPDATE ON Cliente FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_venta_updated_at BEFORE UPDATE ON Venta FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_reparacion_updated_at BEFORE UPDATE ON Reparacion FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_pago_updated_at BEFORE UPDATE ON Pago_Proveedor FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_usuario_updated_at BEFORE UPDATE ON Usuario FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_bici_updated_at BEFORE UPDATE ON Bicicleta FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();
CREATE TRIGGER trg_prov_updated_at BEFORE UPDATE ON Proveedor FOR EACH ROW EXECUTE FUNCTION actualizar_timestamp_modificacion();

-- 6. ÍNDICES DE RENDIMIENTO (B-Tree)

-- Índices en Claves Foráneas (Acelera búsquedas relacionadas y JOINs)
CREATE INDEX idx_detalle_venta_id_venta ON Detalle_Venta(id_venta);
CREATE INDEX idx_detalle_venta_id_producto ON Detalle_Venta(id_producto);
CREATE INDEX idx_detalle_rep_id_reparacion ON Detalle_Reparacion(id_reparacion);
CREATE INDEX idx_detalle_rep_id_producto ON Detalle_Reparacion(id_producto);
CREATE INDEX idx_bicicleta_id_cliente ON Bicicleta(id_cliente);
CREATE INDEX idx_venta_id_cliente ON Venta(id_cliente);
CREATE INDEX idx_venta_id_usuario ON Venta(id_usuario);
CREATE INDEX idx_reparacion_id_bicicleta ON Reparacion(id_bicicleta);
CREATE INDEX idx_reparacion_id_usuario ON Reparacion(id_usuario);
CREATE INDEX idx_pago_prov_id_proveedor ON Pago_Proveedor(id_proveedor);
CREATE INDEX idx_pago_prov_id_usuario ON Pago_Proveedor(id_usuario);
CREATE INDEX idx_pago_prov_id_metodo ON Pago_Proveedor(id_metodo_pago);
CREATE INDEX idx_productos_id_proveedor ON Productos(id_proveedor);
CREATE INDEX idx_productos_codigo ON Productos(LOWER(codigo));
CREATE INDEX idx_venta_id_metodo ON Venta(id_metodo_pago);
CREATE INDEX idx_bitacora_id_usuario ON Bitacora_Actividad(id_usuario);

-- Índices en Fechas y Estados (Acelera generación de Dashboard y Reportes)
CREATE INDEX idx_venta_fecha ON Venta(fecha);
CREATE INDEX idx_venta_estado ON Venta(estado);
CREATE INDEX idx_venta_fecha_activas ON Venta(fecha DESC) WHERE estado != 'ANULADA';
CREATE INDEX idx_pago_prov_fecha ON Pago_Proveedor(fecha DESC);
CREATE INDEX idx_mov_producto ON Movimiento_Stock(id_producto);
CREATE INDEX idx_bitacora_fecha ON Bitacora_Actividad(created_at DESC);
CREATE INDEX idx_bitacora_modulo ON Bitacora_Actividad(modulo);
CREATE INDEX idx_log_sistema_created_at ON Log_Sistema(created_at DESC);
CREATE INDEX idx_log_sistema_nivel ON Log_Sistema(nivel);
CREATE INDEX idx_reparacion_estado ON Reparacion(estado);
CREATE INDEX idx_reparacion_fechas ON Reparacion(fecha_ingreso, fecha_egreso);
CREATE INDEX idx_reparacion_entregadas_fecha ON Reparacion(fecha_egreso DESC) WHERE estado = 'Entregada';
CREATE INDEX idx_bicicleta_marca_modelo ON Bicicleta(marca, modelo);

-- Índice Parcial (Acelera catálogo visible en stock/ventas ocupando mínima RAM)
CREATE INDEX idx_productos_activos ON Productos(tipo_prod) WHERE activo = true;

-- 7. ÍNDICES GIN TRIGRAM (Búsqueda Masiva Instantánea con pg_trgm)

CREATE INDEX idx_productos_nombre_trgm ON Productos USING gin (nombre gin_trgm_ops);
CREATE INDEX idx_productos_marca_trgm ON Productos USING gin (marca gin_trgm_ops);
CREATE INDEX idx_productos_modelo_trgm ON Productos USING gin (modelo gin_trgm_ops);
CREATE INDEX idx_cliente_busqueda_trgm ON Cliente USING gin ((nombre || ' ' || apellido) gin_trgm_ops);
CREATE INDEX idx_cliente_dni_trgm ON Cliente USING gin (dni gin_trgm_ops);
CREATE INDEX idx_proveedor_nombre_trgm ON Proveedor USING gin (nombre_empresa gin_trgm_ops);

-- INSTRUCCIONES DE DESPLIEGUE:
-- 1. Clonar el proyecto
-- 2. Levantar la DB
-- docker-compose up -d
-- 3. Crear las tablas (desde la carpeta database)
-- docker exec -i bikesystem-db psql -U admin_bikesystem -d bikesystem_db < bikesystem.sql
-- 4. Backend (necesita el .env que creamos)
-- cd backend && pnpm dev
-- 5. Frontend
-- cd frontend && pnpm dev