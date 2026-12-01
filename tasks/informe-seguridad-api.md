# Informe de auditoría de seguridad — `packages/api`

- **Fecha:** 2026-12-01
- **Alcance:** solo `packages/api` (rutas, controladores, servicios, repositorios, middlewares, `errorHandler`, configuración, `package.json`, script de seed).
- **Marco:** OWASP Top 10 (2021).
- **Método:** revisión manual del código fuente, verificando cada hallazgo en el código. Además, `npm audit -w @resttek/api --omit=dev` en modo solo lectura. No se ha modificado código de la aplicación.

---

## 1. Resumen ejecutivo

La API sigue buenas prácticas en el acceso a datos: **todas las consultas SQL usan parámetros `?`** y no se ha encontrado inyección SQL. Las contraseñas se guardan con bcrypt.

Los fallos graves están en el **control de acceso** y en la **gestión del secreto JWT**:

1. **Pedidos sin autorización ni comprobación de propietario (IDOR).** Cualquier usuario autenticado puede leer cualquier pedido y cambiar el estado de cualquier línea de cualquier restaurante. Eso incluye a un cliente que se acaba de registrar en el endpoint público `/auth/register`.
2. **Secreto JWT por defecto hardcodeado y duplicado.** Además, `dotenv` está declarado pero nunca se carga, así que un `JWT_SECRET` puesto en `.env` se ignora. Si la API arranca con el valor por defecto, cualquiera puede firmar un token de `admin`.
3. **No hay aislamiento entre restaurantes (multi-tenant).** Un `manager` del restaurante A puede crear, modificar y borrar platos del restaurante B. Las operaciones por `:id` ni siquiera tienen en cuenta el `restaurantId` de la URL.
4. **DoS al crear pedidos.** La API no limita `quantity` y genera una fila por unidad. Un único usuario registrado puede agotar la memoria o la CPU del proceso.

También faltan rate limiting, una política de contraseñas, cabeceras de seguridad y logging de eventos de seguridad. Hay credenciales de seed triviales (contraseña = email) y dependencias con vulnerabilidades conocidas.

### Recuento por severidad

| Severidad | Nº     |
| --------- | ------ |
| Crítica   | 2      |
| Alta      | 3      |
| Media     | 6      |
| Baja      | 5      |
| **Total** | **16** |

---

## 2. Tabla de hallazgos (ordenada por severidad)

| ID     | Severidad | OWASP     | Título                                                                                                    | Evidencia principal                                                                                                                   |
| ------ | --------- | --------- | --------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| SEC-01 | Crítica   | A01       | IDOR en pedidos: cualquier usuario autenticado lee cualquier pedido y cambia el estado de cualquier línea | `src/routes/order.routes.ts:17-18`                                                                                                    |
| SEC-02 | Crítica   | A02 / A07 | Secreto JWT por defecto hardcodeado y duplicado; `dotenv` nunca se carga                                  | `src/contexts/shared/infrastructure/http/middlewares.ts:4`, `src/contexts/employee/infrastructure/BcryptAuthService.ts:5`             |
| SEC-03 | Alta      | A01       | Pedidos activos de cualquier restaurante visibles para cualquier usuario autenticado (incluidos clientes) | `src/routes/order.routes.ts:15`, `src/controllers/order.controller.ts:30-36`                                                          |
| SEC-04 | Alta      | A01       | Sin aislamiento multi-tenant en platos e ingredientes (cross-restaurant e IDOR por `:id`)                 | `src/routes/dish.routes.ts:14-18`, `src/controllers/dish.controller.ts:37,49,65`, `src/controllers/ingredient.controller.ts:34,46,59` |
| SEC-05 | Alta      | A04       | DoS por `quantity` sin límite al crear pedidos; sin validación de `items` ni transacción                  | `src/services/order.service.ts:27-37`, `src/repositories/order.repository.ts:44-55`                                                   |
| SEC-06 | Media     | A07       | Sin rate limiting ni bloqueo de cuenta en login y registro                                                | `src/contexts/employee/infrastructure/http/auth.routes.ts:6-7`, `src/app.ts:16-17`                                                    |
| SEC-07 | Media     | A07       | Sin política de contraseñas (se aceptan vacías; truncado de bcrypt a 72 bytes)                            | `src/contexts/employee/application/RegisterClientUseCase.ts:38`, `CreateEmployeeUseCase.ts:28`                                        |
| SEC-08 | Media     | A07 / A05 | Credenciales de seed triviales (contraseña = email, también para el admin) sin protección de entorno      | `src/scripts/seed.ts:22,27,51,56`                                                                                                     |
| SEC-09 | Media     | A07 / A01 | JWT sin revocación: rol y restaurante se confían del token durante 8 h                                    | `src/contexts/employee/infrastructure/BcryptAuthService.ts:18`, `middlewares.ts:25-26,35`                                             |
| SEC-10 | Media     | A09       | Sin logging ni monitorización de eventos de seguridad; los errores 500 se tragan sin registrar            | `src/contexts/shared/infrastructure/http/errorHandler.ts:32`                                                                          |
| SEC-11 | Media     | A06       | Dependencias con vulnerabilidades conocidas (12: 2 críticas, 7 altas)                                     | `packages/api/package.json:12-17`                                                                                                     |
| SEC-12 | Baja      | A05       | Errores internos (SQLite) devueltos al cliente en la creación de pedidos                                  | `src/controllers/order.controller.ts:20-21`                                                                                           |
| SEC-13 | Baja      | A05       | CORS abierto a cualquier origen                                                                           | `src/app.ts:16`                                                                                                                       |
| SEC-14 | Baja      | A05       | Sin cabeceras de seguridad; `X-Powered-By: Express` activo                                                | `src/app.ts:14`                                                                                                                       |
| SEC-15 | Baja      | A07       | Enumeración de usuarios (registro y timing del login); emails sin normalizar                              | `RegisterClientUseCase.ts:33-36`, `LoginUseCase.ts:29-38`                                                                             |
| SEC-16 | Baja      | A04 / A03 | `logoUrl` y textos libres sin validar (posible XSS almacenado / `javascript:` en los frontends)           | `src/controllers/restaurant.controller.ts:17,72`, `src/services/restaurant.service.ts:131`                                            |

---

## 3. Detalle de los hallazgos

### SEC-01 — IDOR en pedidos: lectura y modificación de cualquier pedido

- **Severidad:** Crítica
- **OWASP:** A01:2021 Broken Access Control
- **Descripción:** las rutas de pedidos solo aplican `authenticate`. No hay `authorize(roles)` ni comprobación de propietario o restaurante:
  - `src/routes/order.routes.ts:17` — `GET /api/v1/orders/:id` → `OrderController.getById` (`src/controllers/order.controller.ts:57-68`) → `OrderService.getById` (`src/services/order.service.ts:57-63`). Devuelve el pedido sin comparar `order.clientId` con `req.user.id` ni `order.restaurantId` con `req.user.restaurantId`.
  - `src/routes/order.routes.ts:18` — `PATCH /api/v1/orders/:orderId/items/:itemId/status` → `OrderService.updateItemStatus` (`src/services/order.service.ts:69-84`). Cambia el estado sin validar el rol (debería ser cocina o sala) ni el restaurante.
- **Impacto:** cualquiera puede registrarse como cliente en `POST /api/v1/auth/register` (ruta pública, `auth.routes.ts:7`) y con ese token:
  - leer pedidos ajenos de cualquier restaurante (mesa, cliente, platos, precios);
  - marcar platos como `entregado` o devolverlos a `pendiente` en cualquier restaurante, lo que sabotea la operativa de cocina.

  Los IDs son UUID, pero se filtran por otros caminos (por ejemplo SEC-03, que lista los pedidos activos de cualquier restaurante).

- **Evidencia:**
  ```ts
  // src/routes/order.routes.ts:15-18
  router.get('/active', authenticate, orderController.getActiveOrders.bind(orderController))
  router.get('/mine', authenticate, orderController.getMyOrders.bind(orderController))
  router.get('/:id', authenticate, orderController.getById.bind(orderController))
  router.patch(
    '/:orderId/items/:itemId/status',
    authenticate,
    orderController.updateItemStatus.bind(orderController),
  )
  ```
- **Recomendación:**
  - En el `PATCH`, aplicar `authorize(['admin','manager','camarero','cocinero'])` y comprobar en el servicio que `order.restaurantId === user.restaurantId` (salvo `admin`).
  - En `GET /:id`, permitir solo al cliente propietario (`order.clientId === user.id`) o al personal del mismo restaurante. Si no tiene acceso, responder 404 o 403.
  - Pasar el usuario autenticado al servicio y lanzar un error de dominio (por ejemplo `ForbiddenError`) desde ahí, no desde el controlador. Añadir tests.

### SEC-02 — Secreto JWT por defecto hardcodeado, duplicado y `.env` ignorado

- **Severidad:** Crítica
- **OWASP:** A02:2021 Cryptographic Failures / A07:2021 Identification and Authentication Failures
- **Descripción:**
  - `src/contexts/shared/infrastructure/http/middlewares.ts:4`: `process.env.JWT_SECRET || 'super-secret-resttek-key'`.
  - `src/contexts/employee/infrastructure/BcryptAuthService.ts:5`: el mismo valor, duplicado.
  - `dotenv` aparece en `packages/api/package.json:14`, pero ningún archivo de `src/` lo importa (`grep dotenv src` → sin resultados). Un `JWT_SECRET` definido en `.env` no se carga, así que lo más probable es que la API arranque con el secreto por defecto.
  - La API no comprueba al arrancar que el secreto exista ni que sea robusto.
- **Impacto:** el secreto está en el repositorio. Con él, cualquiera puede firmar `{"id":"x","role":"admin","restaurantId":null}` y obtener acceso total de administrador: crear empleados admin, modificar restaurantes, borrar platos, etc. Si se rota solo uno de los dos valores duplicados, el login deja de funcionar o, peor, los tokens se siguen validando con la clave antigua.
- **Recomendación:**
  - Centralizar el secreto en un único módulo de configuración (por ejemplo `config/env.ts`).
  - Cargar `dotenv` en `server.ts` o eliminar la dependencia.
  - **Abortar el arranque** si `JWT_SECRET` no existe o es corto (menos de 32 bytes aleatorios), salvo en `NODE_ENV=test`.
  - Fijar `algorithms: ['HS256']` en `jwt.verify` y añadir `issuer`/`audience`.
  - Rotar el secreto en cualquier entorno donde se haya usado el valor por defecto.

### SEC-03 — Pedidos activos de cualquier restaurante visibles para cualquier usuario

- **Severidad:** Alta
- **OWASP:** A01:2021
- **Descripción:** `GET /api/v1/orders/active?restaurantId=<id>` (`src/routes/order.routes.ts:15`) solo exige estar autenticado. El controlador (`src/controllers/order.controller.ts:30-36`) usa el `restaurantId` del query string tal cual, sin compararlo con `req.user.restaurantId` y sin restringir el rol. Los IDs de restaurante son públicos (`GET /api/v1/public/restaurants`, `src/routes/restaurant.public.routes.ts:13`).
- **Impacto:** un cliente registrado o un empleado de otro restaurante puede ver en tiempo real todos los pedidos activos de cualquier restaurante (mesas, `clientId` de otros clientes, IDs de pedido y de línea). Eso facilita además la explotación de SEC-01.
- **Recomendación:** `authorize(['admin','manager','camarero','cocinero'])`. Para los roles distintos de `admin`, tomar el `restaurantId` del token e ignorar el del query string, o devolver 403 si no coinciden.

### SEC-04 — Sin aislamiento multi-tenant en platos e ingredientes

- **Severidad:** Alta
- **OWASP:** A01:2021
- **Descripción:**
  - `src/routes/dish.routes.ts:14-18` e `src/routes/ingredient.routes.ts:14-18` solo comprueban el **rol**. Nunca comparan el `:restaurantId` de la URL con `req.user.restaurantId`.
  - Las operaciones por id ignoran por completo el `restaurantId` de la ruta: `dishService.findById/update/delete(req.params.id)` en `src/controllers/dish.controller.ts:37,49,65` e `ingredientService.findById/update/delete(req.params.id)` en `src/controllers/ingredient.controller.ts:34,46,59`. Los repositorios buscan solo por `id` (`src/repositories/dish.repository.ts:33-35`, `src/repositories/ingredient.repository.ts:26-28`).
  - `GET /restaurants/:restaurantId/employees` es solo para admin (correcto). En cambio, `GET /restaurants/:id` (`src/routes/restaurant.routes.ts:16`) no restringe el tenant, aunque la información también es pública.
- **Impacto:** un `manager` del restaurante A puede crear platos en el B (`POST /restaurants/B/dishes`), y modificar o borrar platos del B usando cualquier `restaurantId` en la URL. `camarero` y `cocinero` pueden leer los platos y la receta (ingredientes y cantidades) de otros restaurantes, y el `cocinero` además su inventario (`ingredient.routes.ts:15-16`).
- **Recomendación:** crear un middleware `requireSameRestaurant` que, para roles distintos de `admin`, exija `req.params.restaurantId === req.user.restaurantId`. En los repositorios, filtrar `WHERE id = ? AND restaurant_id = ?` en `findById/update/delete` y devolver 404 si el recurso no pertenece al restaurante.

### SEC-05 — DoS al crear pedidos (`quantity` sin límite) y validación insuficiente

- **Severidad:** Alta
- **OWASP:** A04:2021 Insecure Design
- **Descripción:** `OrderService.create` (`src/services/order.service.ts:27-37`) recorre `for (let i = 0; i < item.quantity; i++)` y crea un objeto con `randomUUID()` por unidad. Después, el repositorio (`src/repositories/order.repository.ts:50-55`) hace un `INSERT` secuencial por unidad, sin transacción. Faltan estas validaciones:
  - `quantity` no tiene máximo, ni tiene que ser entero positivo;
  - no se comprueba que `items` sea un array no vacío ni su longitud;
  - `notes` no tiene longitud máxima;
  - no se comprueba que el `dishId` pertenezca al `restaurantId` ni que esté `available`.

  La ruta solo pide `authenticate` (`src/routes/order.routes.ts:14`), y cualquiera puede registrarse.

- **Impacto:**
  - Un `quantity: 100000000` bloquea el event loop y agota la memoria del proceso, lo que tumba la API para todos los restaurantes.
  - Sin transacción, un fallo a mitad de la inserción (por ejemplo un `dishId` inexistente, que dispara la FK) deja pedidos huérfanos o incompletos.
  - Se pueden pedir platos de otro restaurante o no disponibles.
- **Recomendación:**
  - Validar `items` (array de 1 a N elementos) y `quantity` (entero entre 1 y un máximo razonable, por ejemplo 50).
  - Limitar la longitud de `notes`.
  - Verificar que cada plato existe, pertenece al restaurante y está disponible.
  - Envolver la inserción en `BEGIN/COMMIT`.
  - Restringir quién puede crear pedidos (`cliente`, `camarero`).

### SEC-06 — Sin rate limiting ni bloqueo de cuenta

- **Severidad:** Media
- **OWASP:** A07:2021
- **Descripción:** `POST /auth/login` y `POST /auth/register` (`src/contexts/employee/infrastructure/http/auth.routes.ts:6-7`) no tienen limitación de intentos. `src/app.ts` no registra ningún middleware de rate limit, y no hay contador de fallos ni bloqueo temporal.
- **Impacto:** permite fuerza bruta y credential stuffing sin límite, sobre todo combinado con SEC-07 y SEC-08. También permite crear cuentas de cliente de forma masiva para explotar SEC-01, SEC-03 y SEC-05.
- **Recomendación:** usar `express-rate-limit` (o equivalente) en `/auth/*`, por IP y por email, con backoff progresivo o bloqueo temporal tras N fallos. Valorar un CAPTCHA en el registro y un rate limit global más laxo para el resto de la API.

### SEC-07 — Sin política de contraseñas

- **Severidad:** Media
- **OWASP:** A07:2021
- **Descripción:** `RegisterClientUseCase.ts:38` y `CreateEmployeeUseCase.ts:28` hashean la contraseña recibida sin validarla. `Employee.create` solo valida el _hash_ (`Employee.ts:50-52`). Se acepta `""` o `"1"`. Si `password` no viene, `bcrypt.hash(undefined)` lanza un `Error` genérico y se responde 500. bcrypt trunca en silencio a 72 bytes.
- **Impacto:** cuentas con contraseñas triviales, fáciles de adivinar por fuerza bruta (SEC-06).
- **Recomendación:** validar en el dominio (un value object `Password`): longitud mínima de 8 a 12 caracteres, máxima de 72 bytes, y rechazar contraseñas comunes o iguales al email. Lanzar un error de dominio (400) en lugar de 500.

### SEC-08 — Credenciales de seed triviales

- **Severidad:** Media
- **OWASP:** A07:2021 / A05:2021 Security Misconfiguration
- **Descripción:** `src/scripts/seed.ts:22` crea el admin `admin@resttek.com` con contraseña `admin@resttek.com`, y el resto de usuarios con contraseña = email (`seed.ts:51`). Las credenciales se imprimen por consola (`seed.ts:27,56`). El script no comprueba el entorno: si `NODE_ENV` no es `test`, escribe en `packages/api/resttek.db`, la misma BD que usa la API.
- **Impacto:** si se ejecuta el seed en un entorno accesible, cualquiera puede entrar como admin con credenciales conocidas y publicadas en el repositorio.
- **Recomendación:** impedir el seed cuando `NODE_ENV=production`. Leer la contraseña del admin de una variable de entorno o generarla aleatoria, y forzar su cambio en el primer login. No imprimir contraseñas.

### SEC-09 — JWT sin revocación; se confía en rol y restaurante del token

- **Severidad:** Media
- **OWASP:** A07:2021 / A01:2021
- **Descripción:** `generateToken` firma `{id, role, restaurantId}` con una validez de 8 h (`BcryptAuthService.ts:17-19`). `authenticate` acepta el payload decodificado tal cual (`middlewares.ts:25-26`) y `authorize` decide solo por `req.user.role` (`middlewares.ts:35`). No hay lista de revocación, versión de token ni logout en el servidor.
- **Impacto:** un empleado despedido o al que se le baja el rol (o se le cambia de restaurante) conserva sus privilegios hasta 8 h. Un token robado no se puede invalidar.
- **Recomendación:** reducir la vida del access token (15-30 min) y usar refresh tokens revocables, o incluir un `tokenVersion` que se compruebe en BD. Como mínimo, comprobar en `authenticate` que el empleado sigue existiendo y que su rol coincide.

### SEC-10 — Sin logging ni monitorización de seguridad

- **Severidad:** Media
- **OWASP:** A09:2021 Security Logging and Monitoring Failures
- **Descripción:**
  - El `errorHandler` responde 500 sin registrar el error (`src/contexts/shared/infrastructure/http/errorHandler.ts:32`).
  - `OrderController` también traga las excepciones (`src/controllers/order.controller.ts:38-40,52-54`).
  - No se registran logins fallidos o correctos, respuestas 401/403 (`middlewares.ts:13,20,29,36`) ni acciones administrativas (alta de empleados, cambios de restaurante).
  - Los únicos `console.*` están en `src/server.ts:9,12,15`.
- **Impacto:** imposible detectar fuerza bruta, abuso de IDOR o compromiso de cuentas, y sin trazabilidad para el análisis forense.
- **Recomendación:** usar un logger estructurado (pino o winston) con request id. Registrar los eventos de autenticación y autorización y los errores 500 (con stack, sin datos sensibles ni tokens). Generar alertas ante picos de 401/403.

### SEC-11 — Dependencias con vulnerabilidades conocidas

- **Severidad:** Media
- **OWASP:** A06:2021 Vulnerable and Outdated Components
- **Descripción:** `npm audit -w @resttek/api --omit=dev` (solo lectura) informa de **12 vulnerabilidades: 2 críticas, 7 altas, 1 moderada y 2 bajas**. Las relevantes:
  - `sqlite3@5.1.7` (directa, `package.json:17`) arrastra `tar` (crítica, path traversal y DoS), `node-gyp`, `make-fetch-happen` y `cacache`. Afectan sobre todo a la instalación y compilación. Se corrigen con `sqlite3@6.0.1` (cambio _major_).
  - Transitivas de `express@5.2.1`:
    - `proxy-addr` (crítica: IP spoofing). **No explotable ahora**, porque la app no configura `trust proxy`.
    - `body-parser` (alta, DoS).
    - `qs` (moderada, DoS).

    Todas tienen arreglo sin cambio _major_ (`npm audit fix`).

  - `dotenv` está declarado pero no se usa (`package.json:14`; ver SEC-02).

- **Impacto:** posibles DoS en el parseo de peticiones, y riesgo en la cadena de suministro durante la instalación.
- **Recomendación:** ejecutar `npm audit fix` y actualizar `express` y sus dependencias. Planificar la migración a `sqlite3@6`. Añadir `npm audit` (o Dependabot o Renovate) al CI.

### SEC-12 — Errores internos devueltos al cliente al crear pedidos

- **Severidad:** Baja
- **OWASP:** A05:2021
- **Descripción:** `OrderController.createOrder` devuelve `error.message` de **cualquier** `Error` con un 400 (`src/controllers/order.controller.ts:20-21`), incluidos los de SQLite (por ejemplo `SQLITE_CONSTRAINT: FOREIGN KEY constraint failed`) y los `TypeError` de JavaScript (por ejemplo, cuando `items` no es iterable). Este controlador no pasa por el `errorHandler` centralizado.
- **Impacto:** revela detalles internos (motor de BD, restricciones), lo que ayuda a un atacante a afinar sus peticiones.
- **Recomendación:** delegar en `next(error)` como el resto de controladores. Responder con mensaje detallado solo para `AppError` y con uno genérico para lo demás. Añadir `OrderNotFoundError` a la lista de 404 en `errorHandler.ts:4-9`.

### SEC-13 — CORS abierto a cualquier origen

- **Severidad:** Baja
- **OWASP:** A05:2021
- **Descripción:** `app.use(cors())` en `src/app.ts:16` responde `Access-Control-Allow-Origin: *`.
- **Impacto:** limitado, porque la autenticación usa un Bearer en cabecera y no cookies (no hay CSRF clásico). Aun así, cualquier web puede consumir la API pública y, si roba un token (por ejemplo vía XSS, ver SEC-16), usarlo desde cualquier origen. Los frontends usan proxy en desarrollo, así que no necesitan CORS abierto.
- **Recomendación:** configurar `cors({ origin: [lista blanca por entorno] })`.

### SEC-14 — Sin cabeceras de seguridad y `X-Powered-By` activo

- **Severidad:** Baja
- **OWASP:** A05:2021
- **Descripción:** `src/app.ts:14-17` no usa `helmet` ni desactiva `x-powered-by`. Faltan `Strict-Transport-Security`, `X-Content-Type-Options`, `Content-Security-Policy`, etc.
- **Impacto:** facilita la identificación de la tecnología (fingerprinting) y elimina defensas en profundidad.
- **Recomendación:** `app.disable('x-powered-by')` y `app.use(helmet())`.

### SEC-15 — Enumeración de usuarios y emails sin normalizar

- **Severidad:** Baja
- **OWASP:** A07:2021
- **Descripción:**
  - `POST /auth/register` responde `DuplicatedEmailError: Email is already in use` (`RegisterClientUseCase.ts:33-36`), lo que permite saber qué emails (incluidos los de empleados) están registrados.
  - En el login, si el email no existe se responde sin ejecutar bcrypt (`LoginUseCase.ts:29-33`). Si existe, se ejecuta `bcrypt.compare` (`LoginUseCase.ts:35`). La diferencia de tiempo permite enumerar cuentas.
  - El email no se normaliza (`Email.ts:10`, sin `trim`/`toLowerCase`), así que `A@x.com` y `a@x.com` son cuentas distintas.
- **Impacto:** facilita ataques dirigidos de fuerza bruta y phishing contra empleados.
- **Recomendación:** ejecutar siempre un `bcrypt.compare` con un hash ficticio cuando el usuario no existe. Usar un mensaje genérico o un flujo de verificación por email en el registro. Normalizar el email (`trim().toLowerCase()`) en el value object.

### SEC-16 — `logoUrl` y textos libres sin validar

- **Severidad:** Baja
- **OWASP:** A04:2021 / A03:2021 (inyección en cliente)
- **Descripción:** `logoUrl` se guarda tal cual llega (`src/controllers/restaurant.controller.ts:17,72` → `src/services/restaurant.service.ts:131`), sin validar esquema (`http(s)`) ni formato. Tampoco se limita la longitud de nombres, descripciones o `notes`. La API nunca descarga esa URL, así que **no hay SSRF** en el servidor. El riesgo está en los frontends si renderizan el valor en `href` o `src`, o con `innerHTML`. Solo `admin` puede escribir restaurantes; `manager` puede escribir platos.
- **Impacto:** posible XSS almacenado o URLs `javascript:` en los clientes, que se agrava con el token guardado en `localStorage`. También permite guardar cargas grandes.
- **Recomendación:** validar `logoUrl` con `new URL()` y admitir solo `https:`. Imponer longitudes máximas en los campos de texto.

---

## 4. Áreas revisadas sin hallazgos relevantes

- **Inyección SQL (A03):** todas las consultas de `SqliteEmployeeRepository.ts`, `dish.repository.ts`, `ingredient.repository.ts`, `order.repository.ts` y `restaurant.repository.ts` usan placeholders `?`. La única concatenación (`SqliteEmployeeRepository.ts:30-35`) une fragmentos estáticos; los valores van como parámetros.
- **Hash de contraseñas:** bcrypt con coste 10 (`BcryptAuthService.ts:6`), aceptable, aunque se puede subir a 12. El `passwordHash` no se devuelve en ninguna respuesta (los controladores mapean campos explícitamente).
- **Escalada de rol en el registro público:** `RegisterClientUseCase.ts:46-47` fija `role: 'cliente'` y `restaurantId: null` e ignora cualquier `role` del body. El alta de empleados con rol arbitrario solo está disponible para `admin` (`employee.routes.ts:7`), y el value object `Role` valida la lista blanca.
- **Algoritmo JWT:** `jsonwebtoken@9.0.3` rechaza `alg: none` por defecto y, con un secreto de tipo string, solo admite HMAC. Aun así, se recomienda fijar `algorithms` (SEC-02).
- **SSRF (A10):** el servidor no hace peticiones salientes.
- **Integridad (A08):** no hay deserialización insegura ni carga dinámica de código. `resttek.db` y `.env` están en `.gitignore` y no se versionan.
- **Tamaño del body:** `express.json()` usa el límite por defecto de 100 KB.
