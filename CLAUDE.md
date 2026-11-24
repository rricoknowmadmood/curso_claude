# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Comandos

Todos los comandos se ejecutan desde la raíz (npm workspaces en `packages/*`), salvo que se indique lo contrario.

```bash
npm install                  # instala todos los workspaces (una sola vez)
npm run seed                 # puebla SQLite con datos de prueba (INSERT OR IGNORE, repetible)

npm run dev:api              # API en :3000 (tsx watch)
npm run dev:admin            # web-admin en :4200
npm run dev:empleados        # web-empleados en :4201
npm run dev:clientes         # web-clientes en :4202

npm test                     # tests de la API (vitest run)
cd packages/api && npm run test:watch

# Un solo test (desde packages/api):
npx vitest run src/services/order.service.test.ts
npx vitest run -t "nombre del test"

# Build de los frontends (desde cada paquete o con -w):
npm run build -w @resttek/web-admin
```

- No hay script de lint en el monorepo. Solo `web-clientes` tiene Prettier (`.prettierrc`); no lo uses como lint global.
- Los tests de la API se ejecutan con `NODE_ENV=test` (BD `:memory:`). Los tests de repositorio lo fijan a mano en su `beforeAll`; si añades tests de BD, sigue ese patrón.
- No hay tests en los frontends ni en `web-shared`.

## Arquitectura

### Monorepo y cómo se comparten paquetes

- `web-shared` no se compila por separado: los frontends la importan como `@resttek/web-shared` mediante `paths` de `tsconfig.json` apuntando a `../web-shared/src/index.ts`. Por eso el código de `web-shared` se recompila dentro de cada app. Si un cambio no aparece, reinicia el `ng serve` (ver README).
- Los tres frontends hacen proxy de `/api` a `localhost:3000` con su `proxy.conf.json`. Las URLs del frontend siempre son relativas a `/api/v1/...`.

### API (`packages/api`)

Entrada: `src/server.ts` → `src/app.ts` (monta todas las rutas) → inicialización de SQLite en `config/database.ts`.

Hay **dos estilos coexistiendo**; identifica cuál aplica antes de tocar un módulo:

1. **Hexagonal / DDD** en `src/contexts/employee/` (domain → application → infrastructure). Es el módulo de auth y empleados/clientes. Los casos de uso reciben interfaces (`IEmployeeRepository`, `IAuthService`) y la implementación SQLite/bcrypt se inyecta en `infrastructure/http/dependencies.ts`. Los aliases `@employee/*`, `@shared/*`, `@errors/*`, `@config/*`, `@routes/*`, `@controllers/*`, `@services/*`, `@repositories/*` están definidos en `tsconfig.json` (y `vitest.config.ts` los resuelve vía `vite-tsconfig-paths`).
2. **Por capas** en `restaurant`, `dish`, `ingredient` y `order`: `routes/` → `controllers/` → `services/` → `repositories/` (con mocks en `repositories/mocks/` para tests). Aquí el wiring de dependencias se hace en cada archivo de rutas (`new SqliteXRepository(dbConfig)` → `new XService` → `new XController`).

Otras piezas que conviene conocer:

- **Acceso a datos**: un único singleton `dbConfig` (`config/database.ts`) envuelve `sqlite3` con `run/all/get` promisificados. Las tablas se crean/migran al arrancar (`runInitialMigrations`). En `NODE_ENV=test` usa `:memory:`; en otro caso el fichero es `packages/api/resttek.db`.
- **Autenticación**: JWT (8h) firmado en `contexts/employee/infrastructure/BcryptAuthService.ts`. El middleware `authenticate` / `authorize(roles)` vive en `contexts/shared/infrastructure/http/middlewares.ts` y se aplica por ruta. Las rutas públicas están separadas en `*.public.routes.ts`.
- **Errores**: las excepciones de dominio (`errors/DomainErrors.ts`, base `AppError`) se traducen a HTTP en `contexts/shared/infrastructure/http/errorHandler.ts`. Lanza errores de dominio desde servicios/casos de uso, no respuestas HTTP.
- **Clientes = Employee** con `role = 'cliente'` y sin restaurante. No existe tabla de clientes. El login y el registro comparten entidad.
- **Pedidos**: cada unidad pedida es una fila `OrderItem` con `quantity: 1`, para que cocina cambie su estado por separado (`pendiente → preparando → listo → entregado`).

Secreto JWT: `JWT_SECRET` o un valor por defecto hardcodeado. El valor por defecto está duplicado en `BcryptAuthService.ts` y `middlewares.ts`; si cambias uno, cambia el otro.

### Frontends (Angular 21)

- Componentes standalone, signals y **zoneless** (`provideZonelessChangeDetection`) en todos los paquetes.
- Los tres siguen el patrón `features/<feature>/` con `models/`, `services/`, `store/` y `pages/` (en `web-admin` y `web-empleados`); `web-clientes` centraliza modelos y servicios en `core/`.
- **Estado**: stores con `signal` privados y `asReadonly()` expuestos (p. ej. `features/orders/store/order.store.ts` en web-empleados). `web-empleados` refresca pedidos por polling (`setInterval`).
- **Sesión**: `AuthStore` (web-shared) guarda token y usuario en `localStorage`. `authInterceptor` añade el Bearer; `errorInterceptor` gestiona los errores HTTP. Ambos se registran en el `app.config.ts` de cada app. El `auth.guard` de web-shared protege rutas.
- **Control de acceso**: el filtrado por rol de `web-empleados` es solo de navegación. La autorización real está en el middleware `authorize()` de la API. No confíes en el frontend para restringir acceso.

## Documentación de referencia

Para detalle de dominio y arquitectura, leer antes de cambiar modelos o flujos:
- `docs/dominio/glosario.md` (entidades, roles, estados de pedido)
- `docs/dominio/modelo-datos.md` (esquema)
- `docs/arquitectura/` (general, API y frontend)

`scripts/seed-issues.sh` crea issues en GitHub desde `scripts/issues.json` (requiere `gh` y `jq`); no es parte de la aplicación.
