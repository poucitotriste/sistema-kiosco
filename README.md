# KFC Kiosco · Base de datos distribuida con tres sucursales

Proyecto académico de la asignatura **Gestión de Base de Datos** (ESPE, Tecnologías de la Información). Es un kiosco de autoservicio para una cadena de comida rápida donde **cada sucursal tiene su propio frontend, backend y base de datos**, en tres plataformas distintas:

| Sucursal | Plataforma | Base | Puertos (API · web) |
|---|---|---|---|
| **071** | SQL Server en equipo local | `KFC_Local` | 3071 · 5271 |
| **072** | Azure SQL Database | `KFC_Azure` | 3072 · 5272 |
| **073** | AWS RDS para SQL Server | `KFC_AWS` | 3073 · 5273 |

Cada sucursal vende de forma independiente: si una base cae, las demás siguen funcionando. Desde el SQL Server local se hacen **consultas distribuidas** a las otras dos bases mediante servidores vinculados, y una **administración global** permite gestionar precios, inventario y promociones de las tres sucursales a la vez.

> Todos los pagos, facturas y puntos son **simulados**. No se cobra dinero ni se emite ningún documento fiscal.

## Contenido

1. [Funcionalidades](#1-funcionalidades)
2. [Arquitectura](#2-arquitectura)
3. [Requisitos](#3-requisitos)
4. [Instalación paso a paso](#4-instalación-paso-a-paso)
5. [Configuración (.env)](#5-configuración-env)
6. [Ejecutar la aplicación](#6-ejecutar-la-aplicación)
7. [Crear el administrador y empleados](#7-crear-el-administrador-y-empleados)
8. [Servidores vinculados y consultas distribuidas](#8-servidores-vinculados-y-consultas-distribuidas)
9. [Scripts SQL](#9-scripts-sql)
10. [Estructura del repositorio](#10-estructura-del-repositorio)
11. [Pruebas](#11-pruebas)
12. [Seguridad y privacidad](#12-seguridad-y-privacidad)
13. [Limitaciones conocidas](#13-limitaciones-conocidas)
14. [Solución de problemas](#14-solución-de-problemas)

---

## 1. Funcionalidades

### Kiosco del cliente (`/`)
- Elegir **Comer aquí** o **Para llevar**; opcionalmente asociar un **número de socio** (celular) para acumular puntos.
- Menú por categorías con imágenes y precios con IVA; detalle del producto con cantidad y **extras compatibles** (salsa, queso).
- Carrito editable (varias líneas del mismo producto con extras distintos) y **aporte voluntario** opcional.
- **Facturación** para consumidor final, cédula o RUC, con validaciones ecuatorianas (cédula módulo 10, RUC, celular `09xxxxxxxx`).
- **Pago simulado** con tres métodos:
  - **Efectivo**: confirmación en terminal de práctica (aprobado/rechazado).
  - **Tarjeta**: pide los datos del titular y simula acercar la tarjeta al datáfono; el pedido registra solo `PRUEBA ••••0000`.
  - **Deuna**: genera un **código QR** y simula la aprobación desde un teléfono.
- **Ticket** con número de retiro, QR y factura de prueba imprimible; muestra el **saldo de puntos en todas las sucursales**.
- Cancelar pedidos antes del pago y **recuperar** un pedido con su identificador y clave aleatoria.
- Botón de accesibilidad (**Aa**) para ampliar textos y controles.
- Si el stock no alcanza, el pago se revierte; los productos agotados desaparecen del menú.

### Portal del personal (`/personal`)
| Rol | Alcance |
|---|---|
| **Administrador global** (`ADMIN_GLOBAL`) | Una sola cuenta lógica válida en las tres instalaciones. Fija **precios** de una, varias o todas las sucursales, registra **inventario**, crea **promociones** con descuento (1–90 %, por fechas y productos) y consulta la **bitácora** de cambios. |
| **Administrador de sucursal** | Solo su sucursal: resumen de ventas, pedidos, productos y categorías, **inventario**, **socios y puntos**, personal. **No puede cambiar precios.** |
| **Empleado** | Consulta pedidos de su sucursal y marca como entregados los pedidos pagados. |

Otras reglas: contraseña temporal `12345` con cambio obligatorio en el primer acceso (12–128 caracteres), sesiones con cookie `HttpOnly`, bloqueo por intentos fallidos y control de rol y sucursal en cada ruta.

### Inventario y promociones
- Existencias por producto y sucursal, mínimo de alerta, entradas, ajustes y movimientos. Las ventas descuentan al aprobarse el pago, dentro de la misma transacción.
- Promociones con porcentaje, rango de fechas y productos; si hay varias vigentes se aplica la mayor.

### Socios y puntos compartidos entre sucursales
- 10 puntos por dólar de productos. El saldo del socio es la **suma de todos sus movimientos**, de modo que lo ganado en 071 se ve en 072 y 073.
- Cada movimiento tiene un identificador único y su sucursal de origen; el backend los replica entre las bases (`kfc.aplicar_movimientos_puntos`). Si una sucursal no responde, la venta no se bloquea y los puntos quedan **pendientes** hasta sincronizar (botón *Sincronizar* en el portal).

### Consultas distribuidas
Diez consultas de solo lectura desde el SQL Server local sobre las tres bases (`sql/10_Consultas_Distribuidas_Lectura.sql`).

## 2. Arquitectura

```text
        Sucursal 071                 Sucursal 072                 Sucursal 073
   React/Vite  (5271)           React/Vite  (5272)           React/Vite  (5273)
        │                            │                            │
   Express API (3071)           Express API (3072)           Express API (3073)
        │                            │                            │
  SQL Server local           Azure SQL Database            AWS RDS SQL Server
    KFC_Local                    KFC_Azure                      KFC_AWS
        │  servidores vinculados (KFC_AZURE, KFC_AWS) → consultas distribuidas
        └────────────────────────────────────────────────────────────────►
```

- El navegador **nunca** se conecta a la base: lo hace el backend de cada instalación.
- La **administración global** conecta el backend directamente a las tres bases, sin transacción común; cada sucursal informa su resultado por separado.
- Diagramas en [`docs/`](docs/): `diagrama-arquitectura.svg` y `diagrama-ER.svg` (31 tablas; también en PNG: `diagrama-ER.png`).

## 3. Requisitos

| Herramienta | Versión / nota |
|---|---|
| **Node.js** | 24 (lo exige el backend) y npm |
| **SQL Server** | 2019 o superior (probado en 2022) y SQL Server Management Studio (SSMS) |
| **Controlador ODBC** | *ODBC Driver 18 for SQL Server* (necesario con autenticación de Windows) |
| Cuenta de **Azure** (opcional) | Azure SQL Database; la oferta gratuita basta |
| Cuenta de **AWS** (opcional) | RDS para SQL Server (db.t3.micro, capa gratuita) |

Para probar solo una sucursal basta con el SQL Server local (071).

## 4. Instalación paso a paso

### 4.1 Obtener el proyecto e instalar dependencias

```powershell
git clone <URL-del-repositorio> KFC_Kiosco
cd KFC_Kiosco

cd backend
npm ci
cd ..\frontend
npm ci
cd ..
```

### 4.2 Sucursal 071: SQL Server local

1. En SSMS conéctate a tu servidor y **crea una base vacía** llamada `KFC_Local` (intercalación `Modern_Spanish_CI_AS` recomendada).
2. Crea un inicio de sesión SQL con acceso a esa base (o usa autenticación de Windows).
3. Abre y ejecuta **completo**, en este orden y sobre `KFC_Local`:

   | Orden | Archivo | Qué hace |
   |---|---|---|
   | 1 | `sql/00_Esquema_Inicial.sql` | Crea el esquema `kfc` (tablas, vistas, procedimientos) |
   | 2 | `sql/01_Catalogo_Inicial.sql` | Carga sucursal 071, kiosco, categorías, productos, extras y métodos de pago |
   | 3 | `sql/15_Extras_Compatibles.sql` | Compatibilidad de extras |
   | 4 | `sql/16_Inventario_Promociones.sql` | Inventario y promociones |
   | 5 | `sql/17_Admin_Global.sql` | Rol `ADMIN_GLOBAL` y bitácora |
   | 6 | `sql/18_Socios_Puntos.sql` | Socios y movimientos de puntos |
   | 7 | `sql/19_Puntos_Red.sql` | Puntos compartidos entre sucursales |

   Resultado esperado: **31 tablas**, 30 productos, 13 categorías, y **cero** clientes, pedidos o cuentas. No ejecutes estos scripts sobre una base que ya tenga datos.

### 4.3 Sucursal 072: Azure SQL Database (opcional)

1. En Azure crea un servidor y la base `KFC_Azure` (autenticación SQL).
2. En **Redes** del servidor elige *Redes seleccionadas* y **agrega la IP pública de tu equipo** al firewall. Sin esta regla verás el error 40615.
3. En SSMS conéctate **directamente a `KFC_Azure`** (Azure SQL no permite `USE` entre bases) y ejecuta, completos y en orden:
   `sql/azure_072/01_Esquema_Azure.sql` → `02_Catalogo_072.sql` → `03_Verificar.sql` → `sql/16_…` → `17_…` → `18_…` → `19_…`.
4. `03_Verificar.sql` debe mostrar listas de faltantes vacías y la sucursal `072`.

### 4.4 Sucursal 073: AWS RDS (opcional)

1. En RDS crea una instancia **SQL Server** con **acceso público**, un grupo de seguridad que permita **TCP 1433 solo desde tu IP**, y una base `KFC_AWS`. (AWS no admite nombres de grupo de seguridad que empiecen con `sg-`.)
2. Comprueba la red: `Test-NetConnection <endpoint> -Port 1433` debe dar `TcpTestSucceeded : True`.
3. En SSMS conéctate al endpoint, selecciona `KFC_AWS` y ejecuta:
   `sql/aws_073/01_Esquema_AWS.sql` → `02_Catalogo_073.sql` → `03_Verificar.sql` → `sql/16_…` → `17_…` → `18_…` → `19_…`.

> Los scripts de Azure/AWS ya usan intercalación explícita `Modern_Spanish_CI_AS` para evitar el error 468 de conflicto de intercalación.

## 5. Configuración (.env)

```powershell
cd backend
copy .env.example .env
```

Edita `backend\.env` con tus datos reales (el archivo **no se sube** al repositorio). El `.env.example` trae valores de ejemplo para todo:

| Variable | Función |
|---|---|
| `SUCURSAL_INSTALACION` | `071`, `072` o `073` (los perfiles `npm run start:07x` la sobrescriben) |
| `DB_SERVIDOR`, `DB_PUERTO`, `DB_NOMBRE` | SQL Server local (071) |
| `DB_AUTENTICACION` | `windows` o `sql` |
| `DB_USUARIO`, `DB_CLAVE` | Credenciales SQL (si usas autenticación `sql`) |
| `DB_CONFIAR_CERTIFICADO` | `true` solo para el SQL Server local con certificado autofirmado |
| `DB_AZURE_*` | Servidor, puerto, base, usuario y clave de Azure (072) |
| `DB_AWS_*` | Endpoint, puerto, base, usuario y clave de RDS (073) |
| `DB_AWS_CA_CERT` | Certificado CA de RDS (`rds-global-bundle.pem` ya incluido) |
| `KIOSCO_CODIGO`, `KIOSCO_072_CODIGO`, `KIOSCO_073_CODIGO` | Kiosco de cada sucursal (deben existir y estar activos) |

Los perfiles `backend/.env.071|072|073` y `frontend/.env.suc071|072|073` solo definen identidad y puertos; **no contienen credenciales**. Azure y AWS siempre cifran la conexión y validan el certificado.

## 6. Ejecutar la aplicación

Abre **dos terminales por sucursal** (backend y frontend):

| Sucursal | Backend (`backend/`) | Frontend (`frontend/`) | Kiosco | Personal |
|---|---|---|---|---|
| 071 | `npm run start:071` | `npm run dev:071` | http://127.0.0.1:5271/ | http://127.0.0.1:5271/personal |
| 072 | `npm run start:072` | `npm run dev:072` | http://127.0.0.1:5272/ | http://127.0.0.1:5272/personal |
| 073 | `npm run start:073` | `npm run dev:073` | http://127.0.0.1:5273/ | http://127.0.0.1:5273/personal |

Se pueden ejecutar las tres a la vez. Para una sola instalación sin perfil usa `npm start` y `npm run dev` (API 3000, web 5173).

Comprobaciones rápidas:
- Estado del servidor: `http://127.0.0.1:3071/api/salud`
- Menú servido por la API: `http://127.0.0.1:3071/api/menu` (requiere base y catálogo funcionando).

Compilar el frontend: `cd frontend && npm run build`.

## 7. Crear el administrador y empleados

Con la base instalada y el `.env` configurado, en `backend/`:

```powershell
# Administrador de la sucursal de esta instalación
node --env-file=.env --env-file=.env.071 src/primer-administrador.js

# Administrador global (una sola cuenta lógica para las tres sucursales)
node --env-file=.env --env-file=.env.071 src/primer-administrador.js ADMIN_GLOBAL
```

Escribe usuario, nombre inicial y código de sucursal (`071`, con el cero). La cuenta nace con la contraseña temporal **`12345`**: en `/personal` el primer acceso obliga a confirmar el nombre y elegir una contraseña nueva de 12 a 128 caracteres.

Para el administrador global, crea la cuenta en cada base que quieras usar como punto de entrada (071, 072, 073); al cambiar su nombre o contraseña, el backend replica el cambio a las demás bases (si una no responde, avisa y esa base conserva la anterior hasta repetirlo).

Los empleados y administradores adicionales se crean desde el portal: **Personal → Crear cuenta del personal**.

## 8. Servidores vinculados y consultas distribuidas

> Azure SQL Database **no permite crear servidores vinculados de salida**. Por eso las consultas distribuidas se ejecutan **solo desde el SQL Server local**, que sí vincula a Azure y a AWS.

En SSMS, sobre el servidor local: *Objetos de servidor → Servidores vinculados → Nuevo servidor vinculado*.

| Campo | `KFC_AZURE` | `KFC_AWS` |
|---|---|---|
| Servidor vinculado | `KFC_AZURE` | `KFC_AWS` |
| Tipo | Otro origen de datos | Otro origen de datos |
| Proveedor | **Microsoft OLE DB Driver for SQL Server** (MSOLEDBSQL) | MSOLEDBSQL |
| Nombre del producto | `SQL Server` | `AWSRDS` |
| Origen de datos | `servidor.database.windows.net` | `endpoint.rds.amazonaws.com,1433` |
| Catálogo | `KFC_Azure` | `KFC_AWS` |
| Seguridad | Se establecerá con este contexto: usuario y clave remotos | ídem |

Verifica cada vínculo:

```sql
EXEC master.dbo.sp_testlinkedserver N'KFC_AZURE';
EXEC master.dbo.sp_testlinkedserver N'KFC_AWS';
SELECT TOP 5 codigo, nombre FROM [KFC_AZURE].[KFC_Azure].[kfc].[categoria];
```

> Con el proveedor antiguo SQLNCLI el vínculo a Azure falla con el error 64 (*Named Pipes Provider*): usa MSOLEDBSQL.

Después ejecuta `sql/10_Consultas_Distribuidas_Lectura.sql` en `KFC_Local`. Contiene diez consultas con `OPENQUERY` y `COLLATE` explícito:

| # | Consulta |
|---|---|
| 1 | Productos registrados y activos por sucursal |
| 2 | Presencia de cada SKU en las tres bases |
| 3 | Comparación de precio, IVA y disponibilidad por SKU |
| 4 | Productos ofertados en cada categoría |
| 5 | Diferencias en relaciones categoría-producto |
| 6 | Diferencias de extras compatibles y precio adicional |
| 7 | Resumen del menú visible por sucursal |
| 8 | Pedidos por estado y sucursal |
| 9 | Ventas simuladas por día y sucursal |
| 10 | Unidades vendidas por SKU y sucursal |

## 9. Scripts SQL

| Archivo | Función |
|---|---|
| `00_Esquema_Inicial.sql` | Esquema `kfc` en una base **nueva y vacía** |
| `01_Catalogo_Inicial.sql` | Catálogo de demostración (sucursal 071) |
| `06`, `07`, `08`, `ACTUALIZAR_KIOSCO.sql` | Actualizaciones históricas de facturación y flujo (no necesarias en instalaciones nuevas) |
| `09_Productos_Adicionales.sql` | Productos de ejemplo adicionales (opcional) |
| `10`–`13` | Personal, primer acceso, índice de pedidos y clave de recuperación (ya incluidos en `00`; idempotentes para bases antiguas) |
| `14_Corregir_Catalogo.sql` | Corrección de textos con caracteres dañados |
| `15_Extras_Compatibles.sql` | Extras compatibles |
| `16_Inventario_Promociones.sql` | Inventario por producto, movimientos y promociones |
| `17_Admin_Global.sql` | Rol `ADMIN_GLOBAL` y `kfc.registro_global` |
| `18_Socios_Puntos.sql` | `kfc.socio` y `kfc.movimiento_puntos` |
| `19_Puntos_Red.sql` | Puntos compartidos entre sucursales |
| `10_Consultas_Distribuidas_Lectura.sql` | Diez consultas distribuidas (solo lectura) |
| `azure_072/`, `aws_073/` | Instalación de las sucursales en la nube |
| `Verificar_Flujo.sql`, `Consultar_Facturacion.sql` | Consultas de revisión |
| `horario/` | Diagnóstico de zona horaria (las tres sucursales usan `America/Guayaquil`) |

El repositorio **no incluye datos de pruebas**: solo estructura y catálogo.

## 10. Estructura del repositorio

```text
├── backend/                 API Express (Node 24)
│   ├── src/                 servidor, conexión, pedidos, flujo, personal, administración global, puntos en red
│   ├── test/                pruebas automáticas
│   ├── scripts/             diagnóstico de solo lectura y compra simulada
│   ├── public/menu/         imágenes del catálogo
│   ├── .env.example         plantilla de configuración (valores de ejemplo)
│   └── .env.071|072|073     perfiles de identidad y puerto
├── frontend/                React 19 + Vite
│   ├── src/                 kiosco, portal del personal, pago simulado
│   └── .env.suc071|072|073  perfiles de puerto y backend
├── sql/                     scripts de base de datos
├── docs/                    diagramas ER y de arquitectura, notas multisucursal
└── recursos/                trazabilidad de imágenes
```

## 11. Pruebas

```powershell
cd backend ; npm test      # pruebas del backend
cd ..\frontend ; npm test  # pruebas del frontend
npm run build              # compilación de producción
```

Pruebas de solo lectura contra una instalación: `node --env-file=.env scripts/diagnostico-lectura.js`. La compra de integración `scripts/test-compra-simulada.js` **escribe pedidos de prueba** y exige `--confirmar-registros-de-prueba`.

## 12. Seguridad y privacidad

- Las credenciales viven solo en `backend/.env` (ignorado por Git); el repositorio solo trae `.env.example` con valores ficticios.
- Contraseñas del personal con hash **scrypt**; sesiones con token aleatorio guardado como hash.
- Consultas parametrizadas; validación de rol y sucursal en cada ruta.
- Cada pedido del kiosco exige una **clave de recuperación** aleatoria.
- Los firewalls de Azure y AWS deben permitir solo tu IP. El backend escucha en `127.0.0.1`.
- La contraseña temporal `12345` y el modo de desarrollo son solo para el entorno académico.

## 13. Limitaciones conocidas

- Azure SQL Database no admite servidores vinculados de salida (las consultas distribuidas salen del SQL Server local).
- Las ventas no usan transacciones distribuidas: cada sucursal informa su resultado y los puntos se sincronizan con tolerancia a fallos.
- El **canje de puntos** no está implementado (solo acumulación).
- Pagos, QR, datáfono y facturas son simulaciones; el diseño está pensado para ensayo, no para producción.
- Las imágenes del catálogo son ilustrativas generadas con IA (ver `recursos/Imagenes.md`).

## 14. Solución de problemas

| Síntoma | Causa y solución |
|---|---|
| Error 40615 al conectar a Azure | La IP pública no está en el firewall del servidor: agrégala en *Redes* |
| Backend no conecta a AWS | Revisa el grupo de seguridad (TCP 1433 desde tu IP) y `Test-NetConnection` |
| Error 64 en el servidor vinculado | Usa el proveedor MSOLEDBSQL en lugar de SQLNCLI |
| Error 468 (intercalación) | Usa `COLLATE Modern_Spanish_CI_AS` explícito; los scripts del repositorio ya lo hacen |
| `Client unable to establish connection` | Revisa `DB_SERVIDOR`, el cifrado y `DB_CONFIAR_CERTIFICADO=true` en local |
| `/api/menu` responde que no pudo consultar la sucursal | La base de esa instalación no es alcanzable o falta el catálogo |
| Puntos “pendientes” | Otra sucursal estaba caída: pulsa *Sincronizar* en Socios cuando vuelva |
| Puerto ocupado | Ajusta `API_PUERTO` o los puertos del perfil `.env.07x` / `frontend/.env.suc07x` |

---

Integrantes: Aguirre Leonel · Quinga Luis · Villacreces Luis · Zanafria Nicolas. Docente: Ing. David Ismael Sosa Zuñiga.
