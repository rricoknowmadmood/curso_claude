# Login y registro de usuarios con JWT (1 hora) y fecha de nacimiento

| Campo | Valor |
|---|---|
| **Tipo** | feature (adaptación de funcionalidad existente) |
| **Issue** | sin issue |
| **Fecha** | 2026-11-24 |
| **Paquetes afectados** | api, web-shared (formulario de registro) |
| **Estado** | Aprobado (dudas resueltas con las propuestas por defecto), pendiente de implementar |

## 1. Objetivo

Que el login y el registro de usuarios cumplan lo pedido: autenticación con JWT usando `jsonwebtoken`, **tokens que caducan a la hora**, y un usuario con **nombre, email, contraseña y fecha de nacimiento**. Hoy el login/registro y el JWT ya existen, pero el token dura 8 h y el usuario no tiene fecha de nacimiento.

## 2. Alcance

### Incluido

- Caducidad del token a 1 hora (3600 s), con test que lo verifica.
- Nuevo dato `birthDate` en el usuario: dominio, validación, BD (migración), repositorio, casos de uso de registro y login, controlador.
- Validación en backend de la contraseña (mínimo 6, igual que ya exige el frontend).
- Campo "Fecha de nacimiento" en el formulario de registro (`web-shared`).
- Actualizar `docs/dominio/modelo-datos.md`.

### Fuera de alcance

- Refresh tokens o renovación automática de la sesión (al pasar la hora el usuario vuelve a iniciar sesión).
- Cambiar el modelo nombre/apellidos a un único campo `name` (ver D1).
- Recuperación de contraseña, verificación de email, bloqueo por intentos fallidos.
- Unificar el secreto JWT duplicado en `BcryptAuthService.ts` y `middlewares.ts`.
- Edad mínima para registrarse (ver Q2).
- Tests automáticos en frontend (no hay infraestructura; ver D6).

## 3. Contexto

- **Ya existe** el flujo completo, en estilo **hexagonal** (`packages/api/src/contexts/employee/`):
  - `application/LoginUseCase.ts` y `application/RegisterClientUseCase.ts` (reciben `IEmployeeRepository` e `IAuthService`).
  - `infrastructure/BcryptAuthService.ts`: bcrypt + `jwt.sign(payload, JWT_SECRET, { expiresIn: '8h' })` con `jsonwebtoken` (ya instalado, con `@types/jsonwebtoken`).
  - `infrastructure/http/AuthController.ts`, `auth.routes.ts` (`POST /api/v1/auth/login` y `/register`) y `dependencies.ts`.
  - `contexts/shared/infrastructure/http/middlewares.ts`: `authenticate` verifica el JWT (`jwt.verify` rechaza tokens caducados con 401).
- **Los usuarios son `Employee`**: un cliente es un `Employee` con `role = 'cliente'` y sin restaurante; no hay tabla de clientes. El registro público siempre crea clientes (`RegisterClientUseCase`).
- **Entidad** `domain/Employee.ts` tiene `firstName`, `lastName`, `email` (value object `Email`), `passwordHash`, `role`, `restaurantId`. **No hay fecha de nacimiento** en ninguna capa (se buscó en `src`, `docs` y frontends).
- **BD**: tabla `employees` creada en `runInitialMigrations` (`packages/api/src/config/database.ts`), que ejecuta las sentencias con `CREATE TABLE IF NOT EXISTS` una a una. No existe ningún mecanismo de migración de columnas: hay que añadir `ALTER TABLE` condicional para no romper `resttek.db` ya existente.
- **Quién llama a `Employee.create`**: `CreateEmployeeUseCase.ts`, `RegisterClientUseCase.ts`, `SqliteEmployeeRepository.ts` (mapper), `scripts/seed.ts` y 10 sitios en tests. Por eso `birthDate` será **opcional** en la entidad (D2).
- **Errores**: excepciones de dominio en `packages/api/src/errors/DomainErrors.ts` (base `AppError`); `errorHandler.ts` las traduce a HTTP (400 por defecto, 401 para `InvalidCredentialsError`). Un error nuevo devuelve 400 sin tocar `errorHandler`.
- **Frontend**: `web-shared/src/lib/components/register/register.component.{ts,html}` y `auth/auth.service.ts` (`register(firstName, lastName, email, password)`). `error.interceptor.ts` ya cierra sesión y redirige a `/login` ante un 401, así que un token caducado se gestiona solo.
- **Tests**: vitest, estilo `describe/it` con aliases `@employee/*`, `@errors/*`; use cases con mocks `vi.fn()` (ver `RegisterClientUseCase.test.ts`); repositorio con BD `:memory:` fijando `NODE_ENV=test` en `beforeAll` (ver `SqliteEmployeeRepository.test.ts`).
- **Referencias**: `CLAUDE.md` (sección Autenticación y Clientes = Employee), `docs/dominio/modelo-datos.md`.

## 4. Tareas

> Cada tarea: 5-10 minutos como máximo. TDD: primero el test (rojo), luego el código mínimo (verde), luego refactor. Todos los comandos se ejecutan desde `packages/api`.

### Tarea 1: Token con caducidad de 1 hora

**Archivos:** `src/contexts/employee/infrastructure/BcryptAuthService.test.ts` (nuevo), `src/contexts/employee/infrastructure/BcryptAuthService.ts`

**1. Test (rojo)**

```ts
import { describe, it, expect } from 'vitest'
import jwt from 'jsonwebtoken'
import { BcryptAuthService, TOKEN_EXPIRES_IN_SECONDS } from '@employee/infrastructure/BcryptAuthService.js'

describe('BcryptAuthService', () => {
    const service = new BcryptAuthService()

    it('should generate a JWT that expires in one hour', () => {
        const token = service.generateToken({ id: 'e1', role: 'cliente', restaurantId: null })
        const decoded = jwt.decode(token) as { exp: number; iat: number; id: string }

        expect(TOKEN_EXPIRES_IN_SECONDS).toBe(3600)
        expect(decoded.exp - decoded.iat).toBe(3600)
        expect(decoded.id).toBe('e1')
    })

    it('should reject an expired token', () => {
        const expired = jwt.sign({ id: 'e1' }, process.env.JWT_SECRET || 'super-secret-resttek-key', { expiresIn: -1 })
        expect(() => jwt.verify(expired, process.env.JWT_SECRET || 'super-secret-resttek-key')).toThrow('jwt expired')
    })
})
```

Ejecutar: `npx vitest run src/contexts/employee/infrastructure/BcryptAuthService.test.ts` → debe **fallar** (`TOKEN_EXPIRES_IN_SECONDS` no existe / `exp - iat` es 28800).

**2. Código (verde)** en `BcryptAuthService.ts`:

```ts
const SALT_ROUNDS = 10
export const TOKEN_EXPIRES_IN_SECONDS = 60 * 60 // 1 hora
```

y en `generateToken`:

```ts
return jwt.sign(payload, JWT_SECRET, { expiresIn: TOKEN_EXPIRES_IN_SECONDS })
```

Ejecutar el mismo comando → debe **pasar**.

**3. Refactor:** nada.

---

### Tarea 2: Error de dominio `InvalidBirthDateError`

**Archivos:** `src/errors/DomainErrors.ts`, `src/contexts/employee/domain/value-objects/BirthDate.test.ts` (nuevo; el test de la tarea 3 lo cubre)

Se crea junto con la tarea 3 para que el test falle por una razón real. Añadir al final de la sección de empleados en `DomainErrors.ts`:

```ts
export class InvalidBirthDateError extends AppError {
  constructor(message?: string) {
    super(message ?? 'Invalid birth date')
  }
}
```

Ejecutar: `npx tsc --noEmit` → compila. (Sin test propio: es una clase declarativa; se ejercita en la tarea 3.)

---

### Tarea 3: Value object `BirthDate`

**Archivos:** `src/contexts/employee/domain/value-objects/BirthDate.test.ts` (nuevo), `src/contexts/employee/domain/value-objects/BirthDate.ts` (nuevo)

**1. Test (rojo)**

```ts
import { describe, it, expect } from 'vitest'
import { BirthDate } from '@employee/domain/value-objects/BirthDate.js'
import { InvalidBirthDateError } from '@errors/DomainErrors.js'

describe('BirthDate', () => {
    it('should accept a valid YYYY-MM-DD date', () => {
        expect(new BirthDate('1990-05-17').getValue()).toBe('1990-05-17')
    })

    it.each(['17/05/1990', '1990-5-7', 'abc', '', '1990-13-01', '1990-02-30'])(
        'should reject invalid value "%s"',
        (value) => {
            expect(() => new BirthDate(value)).toThrow(InvalidBirthDateError)
        }
    )

    it('should reject a future date', () => {
        const next = new Date()
        next.setFullYear(next.getFullYear() + 1)
        expect(() => new BirthDate(next.toISOString().slice(0, 10))).toThrow(InvalidBirthDateError)
    })
})
```

Ejecutar: `npx vitest run src/contexts/employee/domain/value-objects/BirthDate.test.ts` → debe **fallar** (módulo inexistente).

**2. Código (verde)**

```ts
import { InvalidBirthDateError } from '@errors/DomainErrors.js'

export class BirthDate {
    private readonly value: string

    constructor(value: string) {
        if (!BirthDate.isValid(value)) {
            throw new InvalidBirthDateError()
        }
        this.value = value
    }

    private static isValid(value: string): boolean {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false
        const date = new Date(`${value}T00:00:00Z`)
        if (Number.isNaN(date.getTime())) return false
        if (date.toISOString().slice(0, 10) !== value) return false // rechaza 1990-02-30
        return date.getTime() <= Date.now()
    }

    public getValue(): string {
        return this.value
    }
}
```

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** nada.

---

### Tarea 4: `birthDate` opcional en la entidad `Employee`

**Archivos:** `src/contexts/employee/domain/Employee.test.ts`, `src/contexts/employee/domain/Employee.ts`

**1. Test (rojo)** — añadir dentro del `describe` existente:

```ts
it('should store a birth date when provided', () => {
    const employee = Employee.create({
        id: 'c1', firstName: 'Laura', lastName: 'Gómez', email: 'laura@resttek.com',
        passwordHash: 'hash', role: 'cliente', restaurantId: null, birthDate: '1990-05-17'
    })
    expect(employee.birthDate).toBe('1990-05-17')
})

it('should have null birth date when not provided', () => {
    const employee = Employee.create({
        id: 'c2', firstName: 'Pablo', lastName: 'Ruiz', email: 'pablo@resttek.com',
        passwordHash: 'hash', role: 'cliente', restaurantId: null
    })
    expect(employee.birthDate).toBeNull()
})

it('should reject an invalid birth date', () => {
    expect(() => Employee.create({
        id: 'c3', firstName: 'A', lastName: 'B', email: 'a@resttek.com',
        passwordHash: 'hash', role: 'cliente', restaurantId: null, birthDate: '1990-02-30'
    })).toThrow(InvalidBirthDateError)
})
```

(añadir `import { InvalidBirthDateError } from '@errors/DomainErrors.js'` al test.)

Ejecutar: `npx vitest run src/contexts/employee/domain/Employee.test.ts` → los 3 nuevos **fallan**.

**2. Código (verde)** en `Employee.ts`:

- Importar `BirthDate` de `@employee/domain/value-objects/BirthDate.js`.
- `EmployeeProps`: añadir `birthDate?: string | null`.
- Campo privado `private _birthDate: BirthDate | null`, parámetro `birthDate: BirthDate | null` en el constructor privado y `this._birthDate = props.birthDate`.
- En `create`: `birthDate: props.birthDate ? new BirthDate(props.birthDate) : null`.
- Getter: `get birthDate(): string | null { return this._birthDate?.getValue() ?? null }`.

Ejecutar el mismo comando → **pasa** (incluidos los tests anteriores).

**3. Refactor:** nada.

---

### Tarea 5: Migración de la columna `birth_date`

**Archivos:** `src/config/database.test.ts` (nuevo), `src/config/database.ts`

**1. Test (rojo)**

```ts
import { describe, it, expect, beforeAll, afterAll } from 'vitest'
import { Database } from '@config/database.js'

describe('Database migrations', () => {
    let db: Database

    beforeAll(async () => {
        process.env.NODE_ENV = 'test'
        db = new Database()
        await db.initialize()
    })

    afterAll(async () => {
        await db.close()
    })

    it('should create the employees.birth_date column', async () => {
        const columns = await db.all<{ name: string }>('PRAGMA table_info(employees)')
        expect(columns.map(c => c.name)).toContain('birth_date')
    })
})
```

Ejecutar: `npx vitest run src/config/database.test.ts` → debe **fallar**.

**2. Código (verde)** en `database.ts`, al final de `runInitialMigrations` (después del bucle que ejecuta `queries`):

```ts
await this.addColumnIfMissing('employees', 'birth_date', 'TEXT')
```

y el método privado:

```ts
private async addColumnIfMissing(table: string, column: string, type: string): Promise<void> {
    const columns = await this.all<{ name: string }>(`PRAGMA table_info(${table})`)
    if (!columns.some(c => c.name === column)) {
        await this.run(`ALTER TABLE ${table} ADD COLUMN ${column} ${type}`)
    }
}
```

Ejecutar el mismo comando → **pasa**. Idempotente: en una BD existente añade la columna una sola vez.

**3. Refactor:** nada.

---

### Tarea 6: Persistir `birthDate` en `SqliteEmployeeRepository`

**Archivos:** `src/contexts/employee/infrastructure/SqliteEmployeeRepository.test.ts`, `src/contexts/employee/infrastructure/SqliteEmployeeRepository.ts`

**1. Test (rojo)** — añadir dentro del `describe` existente:

```ts
it('should persist and read the birth date', async () => {
    await repo.save(Employee.create({
        id: 'bd1', firstName: 'Laura', lastName: 'Gómez', email: 'bd1@resttek.com',
        passwordHash: 'hash', role: 'cliente', restaurantId: null, birthDate: '1990-05-17'
    }))
    const found = await repo.findByEmail('bd1@resttek.com')
    expect(found?.birthDate).toBe('1990-05-17')
})

it('should read null birth date for employees saved without it', async () => {
    await repo.save(Employee.create({
        id: 'bd2', firstName: 'Pablo', lastName: 'Ruiz', email: 'bd2@resttek.com',
        passwordHash: 'hash', role: 'cliente', restaurantId: null
    }))
    expect((await repo.findById('bd2'))?.birthDate).toBeNull()
})
```

Ejecutar: `npx vitest run src/contexts/employee/infrastructure/SqliteEmployeeRepository.test.ts` → el primero **falla** (devuelve `null`).

**2. Código (verde)** en `SqliteEmployeeRepository.ts`:

- En **todos** los `SELECT` (`findById`, `findByEmail`, `findAll`, `findByRestaurant`) añadir `birth_date as birthDate` tras `restaurant_id as restaurantId`.
- `UPDATE`: `... restaurant_id = ?, birth_date = ? WHERE id = ?` con params `[..., employee.restaurantId, employee.birthDate, employee.id]`.
- `INSERT`: columnas `(..., restaurant_id, birth_date)`, `VALUES (?, ?, ?, ?, ?, ?, ?, ?)` y params `[..., employee.restaurantId, employee.birthDate]`.
- `mapToDomain`: añadir `birthDate: row.birthDate ?? null`.

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** los 4 `SELECT` repiten la lista de columnas; extraerla a una constante `COLUMNS` del fichero.

---

### Tarea 7: `RegisterClientUseCase` exige y guarda la fecha de nacimiento

**Archivos:** `src/contexts/employee/application/RegisterClientUseCase.test.ts`, `src/contexts/employee/application/RegisterClientUseCase.ts`

**1. Test (rojo)** — en el test existente, añadir `birthDate: '1990-05-17'` a los dos `execute({...})` y estos casos:

```ts
it('should return the birth date and save it', async () => {
    vi.mocked(mockEmployeeRepo.findByEmail!).mockResolvedValue(null)

    const result = await useCase.execute({
        firstName: 'John', lastName: 'Doe', email: 'john@example.com',
        password: 'password123', birthDate: '1990-05-17'
    })

    expect(result.employee.birthDate).toBe('1990-05-17')
    const saved = vi.mocked(mockEmployeeRepo.save!).mock.calls[0]![0]
    expect(saved.birthDate).toBe('1990-05-17')
})

it('should throw InvalidBirthDateError when the birth date is missing or invalid', async () => {
    vi.mocked(mockEmployeeRepo.findByEmail!).mockResolvedValue(null)

    await expect(useCase.execute({
        firstName: 'John', lastName: 'Doe', email: 'john@example.com',
        password: 'password123', birthDate: ''
    })).rejects.toThrow(InvalidBirthDateError)
    expect(mockEmployeeRepo.save).not.toHaveBeenCalled()
})
```

(import de `InvalidBirthDateError`.)

Ejecutar: `npx vitest run src/contexts/employee/application/RegisterClientUseCase.test.ts` → **fallan** los nuevos.

**2. Código (verde)** en `RegisterClientUseCase.ts`:

- `RegisterClientDTO`: `birthDate: string`.
- `RegisterClientResponse.employee`: `birthDate: string | null`.
- En `Employee.create({...})`: `birthDate: dto.birthDate` (la cadena vacía no es válida: `BirthDate` la rechaza, pero `Employee.create` trata `''` como "no informada"; por eso, **antes** de crear, validar):

```ts
if (!dto.birthDate) {
    throw new InvalidBirthDateError('Birth date is required')
}
```

- En la respuesta: `birthDate: employee.birthDate`.

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** nada.

---

### Tarea 8: Contraseña de mínimo 6 caracteres en backend

**Archivos:** `src/errors/DomainErrors.ts`, `RegisterClientUseCase.test.ts`, `RegisterClientUseCase.ts`

**1. Test (rojo)**

```ts
it('should throw PasswordTooShortError when the password has fewer than 6 characters', async () => {
    vi.mocked(mockEmployeeRepo.findByEmail!).mockResolvedValue(null)

    await expect(useCase.execute({
        firstName: 'John', lastName: 'Doe', email: 'john@example.com',
        password: '12345', birthDate: '1990-05-17'
    })).rejects.toThrow(PasswordTooShortError)
    expect(mockAuthService.hashPassword).not.toHaveBeenCalled()
})
```

Ejecutar: `npx vitest run src/contexts/employee/application/RegisterClientUseCase.test.ts` → **falla** (clase inexistente).

**2. Código (verde)**

En `DomainErrors.ts`:

```ts
export class PasswordTooShortError extends AppError {
  constructor(minLength: number = 6) {
    super(`Password must be at least ${minLength} characters`)
  }
}
```

En `RegisterClientUseCase.execute`, como primera línea:

```ts
if (!dto.password || dto.password.length < 6) {
    throw new PasswordTooShortError()
}
```

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** extraer `6` a una constante `MIN_PASSWORD_LENGTH` en el use case.

---

### Tarea 9: `LoginUseCase` devuelve la fecha de nacimiento

**Archivos:** `src/contexts/employee/application/EmployeeUseCases.test.ts` (donde está el test de login; localizar el `describe('LoginUseCase')`), `src/contexts/employee/application/LoginUseCase.ts`

**1. Test (rojo)** — en el `describe` del login, con `MockEmployeeRepository`/`MockAuthService`:

```ts
it('should include the birth date in the login response', async () => {
    await repo.save(Employee.create({
        id: 'l1', firstName: 'Laura', lastName: 'Gómez', email: 'laura@resttek.com',
        passwordHash: 'hashed_secret1', role: 'cliente', restaurantId: null, birthDate: '1990-05-17'
    }))

    const result = await loginUseCase.execute({ email: 'laura@resttek.com', passwordRaw: 'secret1' })

    expect(result.employee.birthDate).toBe('1990-05-17')
})
```

(Ajustar los nombres `repo` / `loginUseCase` a los que use ese archivo.)

Ejecutar: `npx vitest run src/contexts/employee/application/EmployeeUseCases.test.ts` → **falla** (`undefined`).

**2. Código (verde)** en `LoginUseCase.ts`: añadir `birthDate: string | null` a `LoginResponse.employee` y `birthDate: employee.birthDate` en el objeto devuelto.

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** `LoginResponse` y `RegisterClientResponse` son idénticos; unificar en un tipo `AuthResponse` si no complica los imports.

---

### Tarea 10: `AuthController` pasa `birthDate` al registro

**Archivos:** `src/contexts/employee/infrastructure/http/AuthController.test.ts` (nuevo), `AuthController.ts`

**1. Test (rojo)**

```ts
import { describe, it, expect, vi } from 'vitest'
import { AuthController } from '@employee/infrastructure/http/AuthController.js'

describe('AuthController.register', () => {
    it('should pass birthDate from the body to the use case and answer 201', async () => {
        const result = { token: 't', employee: { id: '1' } }
        const registerUseCase = { execute: vi.fn().mockResolvedValue(result) }
        const controller = new AuthController({ execute: vi.fn() } as any, registerUseCase as any)

        const req = { body: { firstName: 'A', lastName: 'B', email: 'a@b.com', password: 'secret1', birthDate: '1990-05-17' } }
        const res = { status: vi.fn().mockReturnThis(), json: vi.fn() }

        await controller.register(req as any, res as any, vi.fn())

        expect(registerUseCase.execute).toHaveBeenCalledWith(expect.objectContaining({ birthDate: '1990-05-17' }))
        expect(res.status).toHaveBeenCalledWith(201)
        expect(res.json).toHaveBeenCalledWith(result)
    })
})
```

Ejecutar: `npx vitest run src/contexts/employee/infrastructure/http/AuthController.test.ts` → **falla** (no recibe `birthDate`).

**2. Código (verde)** en `AuthController.register`: añadir `birthDate: req.body.birthDate` al objeto pasado a `execute`.

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** nada.

---

### Tarea 11: Formulario de registro con fecha de nacimiento (frontend)

**Archivos:** `packages/web-shared/src/lib/auth/auth.service.ts`, `packages/web-shared/src/lib/components/register/register.component.ts`, `register.component.html`

Sin test automático (no hay infraestructura en `web-shared`; ver D6). Verificación manual al final.

**1. Verificación previa (rojo, manual):** abrir el registro de `web-clientes` → no hay campo de fecha de nacimiento y, tras la tarea 7, el registro devuelve 400 (`Birth date is required`).

**2. Código (verde)**

`auth.service.ts` — firma y cuerpo:

```ts
async register(firstName: string, lastName: string, email: string, password: string, birthDate: string): Promise<void> {
  const response = await firstValueFrom(
    this.http.post<LoginResponse>(`${this.apiUrl}/auth/register`, { firstName, lastName, email, password, birthDate })
  )
  this.store.setSession(response.token, response.employee)
}
```

y `birthDate: string | null` en `LoginResponse.employee`.

`register.component.ts`: añadir `birthDate = ''`, validar `if (!this.birthDate) { this.error.set('La fecha de nacimiento es obligatoria'); return }` antes del chequeo de contraseñas, y llamar a `register(this.firstName, this.lastName, this.email, this.password, this.birthDate)`.

`register.component.html`, entre el email y la contraseña:

```html
<div class="form-group">
  <label for="birthDate">Fecha de nacimiento</label>
  <input
    id="birthDate"
    type="date"
    class="form-control"
    [(ngModel)]="birthDate"
    name="birthDate"
    [max]="today"
    required
    autocomplete="bday"
  />
</div>
```

y en el componente `today = new Date().toISOString().slice(0, 10)`.

**3. Verificación (verde, manual):** `npm run dev:api` + `npm run dev:clientes`; registrar un usuario con fecha → sesión iniciada, sin errores en consola.

---

### Tarea 12: Documentación y comprobación final

**Archivos:** `docs/dominio/modelo-datos.md`

- En el diagrama y en la tabla `employees` añadir la columna `birth_date` (`TEXT`, nullable, formato `YYYY-MM-DD`, obligatoria solo en el registro público de clientes).
- Ejecutar `npm test` desde la raíz → todos los tests pasan.
- Comprobación manual de la caducidad: hacer login y decodificar el token (`exp - iat = 3600`):

```bash
curl -s -X POST localhost:3000/api/v1/auth/login -H 'content-type: application/json' \
  -d '{"email":"cliente1@resttek.com","password":"cliente1@resttek.com"}' \
  | node -e "const t=JSON.parse(require('fs').readFileSync(0)).token;const p=JSON.parse(Buffer.from(t.split('.')[1],'base64url'));console.log(p.exp-p.iat)"
```

Debe imprimir `3600`.

## 5. Criterios de aceptación

- [ ] `generateToken` produce un JWT con `exp - iat = 3600` (test de la tarea 1) y `jwt.verify` rechaza tokens caducados con 401 en `authenticate`.
- [ ] `POST /api/v1/auth/register` con `firstName`, `lastName`, `email`, `password` y `birthDate` válidos responde 201 con `token` y `employee.birthDate`.
- [ ] El registro responde 400 si falta `birthDate`, tiene formato inválido, es inexistente (p. ej. `1990-02-30`) o es futura.
- [ ] El registro responde 400 si la contraseña tiene menos de 6 caracteres y 400 (`DuplicatedEmailError`) si el email ya existe.
- [ ] `POST /api/v1/auth/login` con credenciales válidas devuelve `token` y `employee` con `birthDate`; con credenciales inválidas, 401.
- [ ] Una BD `resttek.db` previa arranca sin errores y gana la columna `birth_date` (usuarios antiguos con `birthDate: null`, sin romper su login).
- [ ] El formulario de registro muestra el campo "Fecha de nacimiento" y deja la sesión iniciada tras registrarse.
- [ ] `npm test` pasa completo y `npx tsc --noEmit` (en `packages/api`) no da errores.
- [ ] `docs/dominio/modelo-datos.md` refleja la nueva columna.

## 6. Decisiones tomadas y dudas abiertas

### Decisiones tomadas por el modelo

| # | Decisión | Motivo | Alternativa descartada |
|---|---|---|---|
| D1 | Mantener `firstName` + `lastName` en lugar de un único campo "nombre". | Ya existe en entidad, BD, API y formulario; cambiarlo rompe datos y los 3 frontends. | Un campo `name` único. |
| D2 | `birthDate` es **opcional** en `Employee` (nullable en BD), pero **obligatorio** en el registro público. | Hay empleados existentes, `seed.ts`, `CreateEmployeeUseCase` y 10 tests que no la tienen; hacerla obligatoria obliga a tocarlos todos y a inventar fechas. | Obligatoria en toda la entidad con migración de datos. |
| D3 | Formato `YYYY-MM-DD` (texto ISO) en API y SQLite. | Es lo que envía `<input type="date">`, ordena bien como texto y evita problemas de zona horaria. | Timestamp ISO completo o epoch. |
| D4 | Añadir `ALTER TABLE` condicional (`PRAGMA table_info`) en `runInitialMigrations`. | El proyecto no tiene sistema de migraciones y `CREATE TABLE IF NOT EXISTS` no modifica tablas existentes. | Borrar `resttek.db` y recrearla; introducir una librería de migraciones. |
| D5 | Validar la contraseña (≥ 6) también en backend. | Hoy solo valida el frontend; cualquier cliente HTTP puede registrar contraseñas de 1 carácter. | Dejarlo solo en frontend. |
| D6 | Sin tests automáticos para el frontend; verificación manual (tarea 11). | `web-shared` y los frontends no tienen infraestructura de tests y montarla excede el alcance. | Añadir vitest/Karma a `web-shared`. |
| D7 | No se añade refresh token: pasada la hora, el interceptor existente cierra sesión y redirige a `/login`. | No se pidió y duplica la complejidad de la autenticación. | Refresh token o sesión deslizante. |
| D8 | El registro público sigue creando solo usuarios con rol `cliente`. | Es el comportamiento actual de `RegisterClientUseCase`; los demás roles los crea un admin vía `CreateEmployeeUseCase`. | Permitir elegir rol en el registro (riesgo de escalada de privilegios). |

### Dudas abiertas (para el usuario)

> **Resolución (2026-11-30):** el usuario indica asumir todas las propuestas por defecto. Las dudas quedan cerradas con la respuesta de la columna "Propuesta por defecto".

| # | Pregunta | Propuesta por defecto | Tareas afectadas |
|---|---|---|---|
| Q1 | ¿"Nombre" es un solo campo o se mantienen nombre y apellidos? | Mantener `firstName` + `lastName` (D1). | 4, 6, 7, 10, 11 (si cambia, hay que rehacerlas) |
| Q2 | ¿Hay edad mínima para registrarse (p. ej. 18)? | Sin mínimo: solo se rechazan fechas futuras o inexistentes. | 3, 7, 11 |
| Q3 | ¿La fecha de nacimiento también debe pedirse al crear empleados desde web-admin (`CreateEmployeeUseCase`)? | No: queda opcional y fuera de alcance (D2). | 4, 6 (y una tarea nueva en `CreateEmployeeUseCase` y `web-admin`) |
| Q4 | ¿Se quiere que el token caducado se gestione con un refresco silencioso en lugar de volver al login? | No, volver al login (D7). | Ninguna ahora; tarea nueva si se aprueba |
| Q5 | ¿Fijamos ahora un `JWT_SECRET` obligatorio por variable de entorno (sin valor por defecto)? | No, queda fuera de alcance (el secreto por defecto sigue duplicado en dos archivos). | Ninguna ahora |
