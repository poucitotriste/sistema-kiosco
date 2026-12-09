# Instalación por sucursal

Cada proceso del backend tiene una sucursal y un kiosco propios. Menú, pedidos, recuperación, facturación, pago simulado y personal usan la base asignada a esa instalación. Las operaciones de compra escriben datos de prueba en su base. No se ejecutan migraciones automáticamente.

## Configuración privada

En el `.env` privado de cada máquina define `SUCURSAL_INSTALACION=071`, `072` o `073`. Si se omite, se conserva `071` para compatibilidad. `KIOSCO_INSTALACION` es opcional y prevalece sobre el kiosco específico de la sucursal; el kiosco configurado debe existir, estar activo y pertenecer a esa sucursal. Conserva tus variables `DB_*` actuales y `KIOSCO_CODIGO` para 071. Para 072 o 073 añade las variables de la conexión correspondiente indicadas en `.env.example`:

- Azure: `DB_AZURE_SERVIDOR`, `DB_AZURE_PUERTO`, `DB_AZURE_NOMBRE`, `DB_AZURE_USUARIO`, `DB_AZURE_CLAVE`, `KIOSCO_072_CODIGO`.
- AWS: `DB_AWS_SERVIDOR`, `DB_AWS_PUERTO`, `DB_AWS_NOMBRE`, `DB_AWS_USUARIO`, `DB_AWS_CLAVE`, `KIOSCO_073_CODIGO`.

Los servidores son nombres DNS completos sin protocolo ni puerto. Los puertos predeterminados son 1433; los nombres de base predeterminados son `KFC_Azure` y `KFC_AWS`. Los kioscos predeterminados son `K071KIOSK02`, `K072KIOSK01` y `K073KIOSK01`. Las conexiones remotas usan autenticación SQL; el usuario del backend necesita permisos para las consultas, procedimientos y modificaciones del flujo de compra y personal, además de lectura del catálogo. Concede únicamente los permisos necesarios según las funciones que habilites. Las cuentas de personal son independientes en cada base y no se crean ni copian automáticamente. No compartas `.env` ni uses cuentas administrativas SQL en el frontend. Los valores de `.env.example` son marcadores de ejemplo.

La instalación utiliza la conexión correspondiente a su sucursal y no consulta otras bases para vender. Cada intento de conexión tiene un límite de 5 segundos; cada consulta y la espera para obtener una conexión del pool tienen un límite de 8 segundos. Si la base propia falla, la compra no puede completarse. El tiempo total de una solicitud puede incluir varias esperas y consultas consecutivas.

## Cifrado y certificados en Windows

Azure y AWS utilizan `encrypt: true` y `trustServerCertificate: false`; no hay una opción de esta aplicación para desactivar esa validación. Usa el nombre DNS real del servidor para que coincida con su certificado. Azure normalmente funciona con las autoridades certificadoras incluidas en Node; consulta las [recomendaciones de conexión de Microsoft](https://learn.microsoft.com/azure/azure-sql/database/connect-query-content-reference-guide?view=azuresql-db).

Para RDS, si la CA correspondiente no es de confianza para Node, descarga desde AWS el [paquete de certificados de RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/UsingWithRDS.SSL.html) de tu región, comprueba que contiene la CA que usa tu instancia y guarda el archivo PEM en un lugar estable. En `.env` configura `DB_AWS_CA_CERT=./rds-global-bundle.pem` si el archivo está en la carpeta `backend`, o usa su ruta absoluta, y reinicia el backend. La aplicación añade sus certificados a las CA habituales de Node para la conexión AWS; no desactiva la validación. El paquete contiene certificados públicos, no contraseñas. AWS explica el [uso de TLS con SQL Server en RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/SQLServer.Concepts.General.SSL.Using.html).

Como alternativa, con Node 24.6 o superior puedes importar la cadena de confianza correcta en el almacén de certificados de Windows y configurar `NODE_USE_SYSTEM_CA=1` antes de iniciar el proceso; asegúrate de que tu instalación de Node admita esta opción. Consulta las [opciones de CA de Node.js](https://nodejs.org/learn/http/enterprise-network-configuration). Instalar o actualizar CAs es una acción del entorno: este proyecto no lo hace automáticamente. Una conexión validada en SSMS no demuestra que Node use la misma CA. Si hay un error de certificado, revisa DNS, vigencia y cadena; no desactives su validación. `NODE_EXTRA_CA_CERTS` debe establecerse antes de iniciar Node; no basta con ponerla en el archivo cargado por `--env-file`.

La configuración histórica `DB_CONFIAR_CERTIFICADO` afecta únicamente a la conexión local 071 y no se aplica a Azure ni AWS.

## Inicio y comprobación

Desde la carpeta `backend`, con Node 24 y las dependencias instaladas:

```powershell
npm.cmd start
```

En otra terminal consulta estas rutas (ajusta el puerto si configuraste otro):

```powershell
Invoke-RestMethod http://127.0.0.1:3000/api/menu
Invoke-RestMethod http://127.0.0.1:3000/api/sucursales/071/menu # solo en la instalación 071
```

En cada máquina comprueba que `sucursal` en `/api/menu` coincida con su instalación. La ruta `/api/sucursales/<codigo>/menu` responde solo para esa misma sucursal; las demás devuelven 404. Un kiosco inexistente, inactivo o que pertenece a otra sucursal devuelve 503; una base inaccesible o mal configurada también devuelve 503. El navegador no decide la conexión. Las imágenes se sirven desde los archivos locales del backend.

El diagnóstico opcional siguiente realiza únicamente consultas de lectura e informa si encuentra el kiosco, el menú y los objetos; no imprime credenciales:

```powershell
node --env-file=.env scripts/diagnostico-lectura.js
npm.cmd test
```

`KFC_CONFIG` en el diagnóstico indica que faltan variables obligatorias de una conexión remota. Los demás códigos proceden del controlador; la herramienta no imprime sus mensajes para evitar exponer información sensible. Las pruebas automatizadas simulan las conexiones y no demuestran conectividad real a la nube.

Para una compra de integración, con el backend de esa instalación activo, ejecuta el comando siguiente en otra terminal en `backend`. Crea y deja dos pedidos identificados por UUID en la base seleccionada: uno pagado y otro cancelado, con datos de consumidor final y socio ficticio `0000000`. También crea intentos de pago, ticket y factura simulados y avanza contadores. Revisa la base y el entorno antes de ejecutarlo:

```powershell
node --env-file=.env scripts/test-compra-simulada.js --confirmar-registros-de-prueba
```

Para el panel de personal usa cuentas creadas expresamente en la base de la instalación; el comando de primer administrador del proyecto solo acepta la sucursal activa. No se crean cuentas durante estas pruebas.

## Esquemas y siguiente etapa

Las instalaciones 071 (Quito), 072 (Guayaquil) y 073 (provincia de Morona Santiago) usan `America/Guayaquil`, UTC−05:00, definida por código en `src/horario.js`. No se ha establecido una ciudad ni dirección real para 073. El backend entrega esa zona al kiosco y al personal; las fechas `datetimeoffset` llegan como instantes ISO y el frontend las muestra una sola vez en la zona de la sucursal. Las estadísticas y filtros usan límites de día local inclusivos al inicio y exclusivos al final. Los tickets y la consulta distribuida 09 ya calculaban su día con UTC−05:00.

No se necesita aplicar la propuesta de migración de `sql/horario/01_Zona_Sucursal_PROPUESTA_NO_EJECUTAR.sql` para estas tres ubicaciones. Para una sucursal en otra zona no basta con cambiar `horario.js`: es necesario revisar y probar de forma coordinada los límites SQL del panel, los procedimientos y restricciones de tickets, los contadores y las consultas distribuidas. No se han implementado reglas para Galápagos.

Los scripts de instalación de Azure y AWS derivan del esquema inicial local. Sus columnas de catálogo usan `Modern_Spanish_CI_AS`; en Azure se corrigió un conflicto de intercalación en la carga de extras y la adaptación se conservó en AWS. Los scripts usan `OPENJSON`, que requiere compatibilidad 130 o superior. Las bases en ejecución pueden diferir de los archivos y deben verificarse con consultas de metadatos de solo lectura cuando estén accesibles.

El catálogo y la oferta se consultan desde la base elegida y el precio de producto reside en `kfc.oferta` por sucursal. El precio del extra está en `kfc.extra` y no tiene un campo por sucursal dentro de una misma base. La disponibilidad actual usa las banderas existentes; no se ha implementado inventario. Los procedimientos de compra y los posibles conflictos de intercalación requieren pruebas en Azure y AWS. Una base remota requiere conectividad a ella; no se promete funcionamiento sin Internet.
