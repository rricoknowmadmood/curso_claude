# Accesibilizar el formulario de creación/edición de platos (WCAG 2.2 AA)

| Campo | Valor |
|---|---|
| **Tipo** | feature (accesibilidad) |
| **Issue** | "Accesibilizar el formulario de platos" en `scripts/issues.json` (número de GitHub desconocido → `sin-issue`, ver Q1) |
| **Fecha** | 2026-11-24 |
| **Paquetes afectados** | web-admin (formulario de platos, rutas de platos, `styles.css`) |
| **Estado** | Aprobado (dudas resueltas con las propuestas por defecto), pendiente de implementar |

## 1. Objetivo

Que el formulario de creación/edición de platos de web-admin cumpla **WCAG 2.2 nivel AA**. En concreto, que se pueda **completar y enviar solo con el teclado**, con un **orden de tabulación lógico** y un **foco visible**, y que lo entiendan los lectores de pantalla (etiquetas, errores y estados anunciados).

## 2. Alcance

### Incluido

Solo la pantalla `dish-form` (`/restaurants/:restaurantId/dishes/new` y `/:id/edit`) y lo que necesita:

- Semántica: `<form>`, `<label>`, `<button>`, encabezados, lista de ingredientes (1.3.1, 4.1.2).
- Teclado: todo operable con Tab/Shift+Tab/Enter/Espacio, orden lógico (2.1.1, 2.4.3), envío con Enter (3.2.2).
- Foco visible en todos los controles (2.4.7) y no tapado (2.4.11).
- Nombre accesible en controles solo-icono (volver, añadir, quitar ingrediente) (1.1.1, 2.4.4, 4.1.2).
- Validación con errores identificados, asociados al campo y con sugerencia de corrección; foco al primer error (3.3.1, 3.3.3).
- Mensajes de estado anunciados: error de guardado, guardando, ingrediente añadido/quitado (4.1.3).
- Contraste de texto/placeholder y de bordes de controles (1.4.3, 1.4.11) y tamaño de objetivo mínimo 24×24 px (2.5.8, nuevo en 2.2).
- Título de página por ruta (2.4.2).
- Infraestructura mínima de tests en web-admin (ver D1) con test de axe-core.
- Un **vídeo generado con Playwright** que muestra el uso del formulario solo con teclado (con pausas entre acciones): guardar con datos incorrectos, añadir y quitar un ingrediente, y guardar con datos correctos (tarea 16).

### Fuera de alcance

- Los demás formularios (ingredientes, empleados, restaurantes, login) y listados, aunque comparten patrones y estilos (ver Q2, Q5).
- Revisión de WCAG de todo web-admin (sidebar, dashboard, tablas) y de los otros frontends.
- Criterios AAA (p. ej. 2.4.13 Focus Appearance, contraste 7:1).
- Cambios en la API.
- Soporte de i18n / cambio de idioma.

## 3. Contexto

- **Archivos:** `packages/web-admin/src/app/features/dishes/pages/dish-form/dish-form.component.{html,ts,css}`, `dishes.routes.ts`, y `packages/web-admin/src/styles.css` (estilos globales).
- **Problemas detectados en `dish-form.component.html`:**
  - No hay `<form>`: se guarda con `(click)` en un `div`, así que **Enter no envía** y el botón **no es enfocable** (2.1.1).
  - "Guardar", "Cancelar", "añadir ingrediente" y "quitar ingrediente" son `div` con `(click)` o `routerLink`: sin rol, sin foco por teclado (2.1.1, 4.1.2).
  - Las etiquetas son `div.fake-label`: ningún control tiene nombre accesible (1.3.1, 3.3.2, 4.1.2). El título es `div.fake-title` y el subtítulo `div.fake-subtitle` (sin encabezados).
  - Controles solo-icono sin nombre: enlace de volver (`chevron-left`), añadir (`plus`), quitar (`trash-2`). El select y el input de cantidad de ingredientes no tienen etiqueta.
  - El error del servidor (`div.alert-error`) no se anuncia (4.1.3) y no hay validación de campos (nombre vacío, precio ≤ 0 se envían tal cual).
  - Los ingredientes añadidos son `div`, no una lista.
- **Problemas en estilos (`styles.css`):**
  - `button { outline: none }` y `.btn` sin estilo de foco → **sin foco visible** en botones y enlaces; `.form-control:focus` solo cambia el borde y un `box-shadow` al 15 %.
  - Contraste calculado: `--text-muted` (#5c6378) sobre el fondo del input = **2,64:1** (falla 4,5:1 del placeholder y 3:1 de iconos); borde de input `--border-color` (#2a2f42) sobre la tarjeta = **1,25:1** (falla 3:1 de 1.4.11). `--text-secondary` (#8b92a8) da 5,1:1 y pasa. El texto rojo de `.alert-error` queda en torno a 4,4:1 (a medir).
  - `.chip-remove` mide ~16 px (12 px de icono + 2 px de padding): falla 2.5.8 (24 px).
- **Orden de tabulación actual:** el orden del DOM ya es lógico (volver → nombre → precio → categoría → disponible → descripción → ingredientes → cancelar → guardar), pero hoy se salta todos los `div`. Al convertirlos en elementos nativos, el orden se mantiene; no se usará `tabindex` positivo.
- **Estado de tests:** web-admin **no tiene tests ni target `test`** en `angular.json`, pero ya existe `tsconfig.spec.json` con `types: ["vitest/globals"]` y `@angular/build` (21.2.6) incluye el builder `unit-test`. `vitest` 3.2.4 está en el `node_modules` raíz; **no** hay `jsdom` ni `axe-core`.
- **Playwright:** no está instalado en el proyecto. Sí hay un Chrome del sistema (`/bin/google-chrome`), que Playwright puede usar con `channel: 'chrome'` sin descargar navegadores. Para ver el formulario hay que tener la API (`:3000`), web-admin (`:4200`) y datos de prueba (`npm run seed`: admin `admin@resttek.com` / `admin@resttek.com`, restaurante `rest-1` con ingredientes como "Tomate"). Las rutas están protegidas por `authGuard`, que lee `auth_token` y `auth_user` de `localStorage` (`web-shared/src/lib/auth/auth.store.ts`).
- **Stores/servicios usados por el componente:** `DishStore` (`create`/`update`), `DishService.getById`, `IngredientStore` (`ingredients()` signal, `loadByRestaurant`), `ActivatedRoute` (lee `restaurantId` del padre y `id`).
- **Referencias:** WCAG 2.2 (1.1.1, 1.3.1, 1.4.3, 1.4.11, 2.1.1, 2.4.2, 2.4.3, 2.4.7, 2.4.11, 2.5.8, 3.2.2, 3.3.1, 3.3.2, 3.3.3, 4.1.2, 4.1.3); `CLAUDE.md` (componentes standalone, signals, zoneless).

## 4. Tareas

> Cada tarea: 5-10 minutos como máximo. TDD: primero el test (rojo), luego el código mínimo (verde), luego refactor. Comandos desde `packages/web-admin` salvo que se indique. Un test concreto: `npx ng test --watch=false --include='**/dish-form.component.spec.ts'`. Al terminar cada tarea el proyecto compila (`npx ng build --configuration development`) y los tests pasan.

### Tarea 1: Infraestructura mínima de tests en web-admin

**Estado:** ⬜ Pendiente

**Archivos:** `angular.json`, `package.json`, `src/app/features/dishes/pages/dish-form/dish-form.component.spec.ts` (nuevo)

**1. Test (rojo)** — crear el spec con el helper `render()` que reutilizarán todas las tareas:

```ts
import { ComponentFixture, TestBed } from '@angular/core/testing'
import { importProvidersFrom, provideZonelessChangeDetection, signal } from '@angular/core'
import { ActivatedRoute, Router, convertToParamMap, provideRouter } from '@angular/router'
import { provideHttpClient } from '@angular/common/http'
import { provideHttpClientTesting } from '@angular/common/http/testing'
import { LucideAngularModule, ChevronLeft, Plus, Trash2 } from 'lucide-angular'
import { of } from 'rxjs'
import { DishFormComponent } from './dish-form.component'
import { DishStore } from '../../store/dish.store'
import { DishService } from '../../services/dish.service'
import { IngredientStore } from '../../../ingredients/store/ingredient.store'

export const INGREDIENTS = [
  { id: 'i1', name: 'Tomate', unit: 'kg' },
  { id: 'i2', name: 'Queso', unit: 'kg' }
]

export async function render(opts: { dishId?: string } = {}) {
  const dishStore = { create: vi.fn().mockResolvedValue(undefined), update: vi.fn().mockResolvedValue(undefined) }
  const dishService = {
    getById: vi.fn().mockReturnValue(of({
      id: 'd1', name: 'Pizza', description: null, price: 12, category: 'principal',
      available: true, restaurantId: 'rest-1', ingredients: [], createdAt: '', updatedAt: ''
    }))
  }
  const ingredientStore = { ingredients: signal(INGREDIENTS), loadByRestaurant: vi.fn() }

  TestBed.configureTestingModule({
    imports: [DishFormComponent],
    providers: [
      provideZonelessChangeDetection(),
      provideRouter([]),
      provideHttpClient(),
      provideHttpClientTesting(),
      importProvidersFrom(LucideAngularModule.pick({ ChevronLeft, Plus, Trash2 })),
      { provide: DishStore, useValue: dishStore },
      { provide: DishService, useValue: dishService },
      { provide: IngredientStore, useValue: ingredientStore },
      {
        provide: ActivatedRoute,
        useValue: {
          parent: { snapshot: { params: { restaurantId: 'rest-1' } } },
          snapshot: { paramMap: convertToParamMap(opts.dishId ? { id: opts.dishId } : {}) }
        }
      }
    ]
  })
  vi.spyOn(TestBed.inject(Router), 'navigate').mockResolvedValue(true)

  const fixture: ComponentFixture<DishFormComponent> = TestBed.createComponent(DishFormComponent)
  fixture.detectChanges()
  await fixture.whenStable()
  const el = fixture.nativeElement as HTMLElement
  return { fixture, el, component: fixture.componentInstance, dishStore, dishService, ingredientStore }
}

describe('DishFormComponent (accesibilidad)', () => {
  it('should render the form', async () => {
    const { el } = await render()
    expect(el.querySelector('input[name="name"]')).not.toBeNull()
  })
})
```

Ejecutar: `npx ng test --watch=false` → debe **fallar** (no existe el target `test`; "Cannot find target 'test'").

**2. Código (verde)**

`angular.json`, dentro de `architect` (junto a `serve`):

```json
"test": {
  "builder": "@angular/build:unit-test",
  "options": {
    "tsConfig": "tsconfig.spec.json",
    "runner": "vitest",
    "buildTarget": "::development"
  }
}
```

`package.json` de web-admin: añadir el script `"test": "ng test"` y las devDependencies con `npm install -D jsdom axe-core -w @resttek/web-admin` (desde la raíz). Si el builder exige otra versión de `vitest`, instalar la que indique el aviso de peer dependency y anotarlo como desviación.

Ejecutar `npx ng test --watch=false` → **pasa** (1 test).

**3. Refactor:** extraer `render()` e `INGREDIENTS` a `dish-form.testing.ts` si el spec crece demasiado (opcional).

---

### Tarea 2: `<form>` con botón Guardar nativo (Enter envía)

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.html`, `dish-form.component.ts`

**1. Test (rojo)**

```ts
describe('envío con teclado', () => {
  it('should submit through a native form and a submit button', async () => {
    const { el, fixture, component, dishStore } = await render()
    component.form.name = 'Ensalada'
    component.form.price = 8

    const submit = el.querySelector('form button[type="submit"]')
    expect(submit).not.toBeNull()

    el.querySelector('form')!.dispatchEvent(new Event('submit'))
    await fixture.whenStable()
    expect(dishStore.create).toHaveBeenCalledOnce()
  })
})
```

Ejecutar: `npx ng test --watch=false --include='**/dish-form.component.spec.ts'` → **falla** (no hay `form` ni botón submit).

**2. Código (verde)** en `dish-form.component.html`:

- Envolver `.form-grid`, `.ingredients-section` y `.form-actions` dentro de `<form (ngSubmit)="onSubmit()" novalidate>…</form>` (dentro de `.card`).
- Sustituir el `div.btn.btn-primary` de Guardar por:

```html
<button type="submit" class="btn btn-primary">
  @if (loading()) { Guardando... } @else { Guardar }
</button>
```

- En `dish-form.component.ts`, importar `FormsModule` ya existe; no hace falta más.

Ejecutar el mismo comando → **pasa**.

**3. Refactor:** nada.

---

### Tarea 3: Cancelar como enlace nativo y ejecutar controles con teclado

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.html`

**1. Test (rojo)**

```ts
it('should render Cancelar as a link and no interactive div', async () => {
  const { el } = await render()
  const cancel = [...el.querySelectorAll('a')].find(a => a.textContent?.trim() === 'Cancelar')
  expect(cancel).toBeDefined()
  expect(cancel!.getAttribute('href')).toBe('/restaurants/rest-1/dishes')
  expect(el.querySelectorAll('div[class*="btn"], div[class*="chip-remove"]').length).toBe(0)
})
```

Ejecutar: mismo comando → **falla** (`Cancelar` es un `div`).

**2. Código (verde)** en el HTML: reemplazar `<div class="btn btn-secondary" [routerLink]="listUrl">Cancelar</div>` por `<a class="btn btn-secondary" [routerLink]="listUrl">Cancelar</a>`. (Los otros `div` interactivos se convierten en las tareas 6 y 7; si quedan `div.btn` ahora, el test seguirá en rojo hasta entonces: **escribir aquí solo la parte del enlace y dejar la última aserción para la tarea 7**.)

Ejecutar → **pasa** (sin la última aserción; se añade en la tarea 7).

**3. Refactor:** nada.

---

### Tarea 4: Etiquetas asociadas a cada control

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.html`

**1. Test (rojo)**

```ts
const labelOf = (el: HTMLElement, control: Element) =>
  el.querySelector(`label[for="${control.id}"]`)?.textContent?.trim()

it('should give every field a programmatic label', async () => {
  const { el } = await render()
  const expected: Record<string, string> = {
    name: 'Nombre del plato',
    price: 'Precio (€)',
    category: 'Categoría',
    available: 'Disponible',
    description: 'Descripción (opcional)'
  }
  for (const [name, text] of Object.entries(expected)) {
    const control = el.querySelector(`[name="${name}"]`)!
    expect(control.id, `${name} needs an id`).not.toBe('')
    expect(labelOf(el, control)).toBe(text)
  }
})

it('should mark name and price as required', async () => {
  const { el } = await render()
  expect(el.querySelector('#dish-name')!.getAttribute('aria-required')).toBe('true')
  expect(el.querySelector('#dish-price')!.getAttribute('aria-required')).toBe('true')
})
```

Ejecutar → **falla** (sin `id`/`label`).

**2. Código (verde)** en el HTML: para cada campo, sustituir `<div class="fake-label">X</div>` por `<label class="field-label" for="dish-<campo>">X</label>` y añadir `id="dish-name"`, `dish-price`, `dish-category`, `dish-available`, `dish-description` al control. Añadir `aria-required="true"` a nombre y precio, `min="0" step="0.01"` al precio. En el CSS renombrar `.fake-label` → `.field-label` (mismas reglas).

Ejecutar → **pasa**.

**3. Refactor:** nada.

---

### Tarea 5: Encabezados y nombre accesible del enlace de volver

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.html`, `dish-form.component.css`

**1. Test (rojo)**

```ts
it('should expose the page title as h1 and the ingredients block as h2', async () => {
  const { el } = await render()
  expect(el.querySelector('h1')?.textContent?.trim()).toBe('Nuevo plato')
  expect(el.querySelector('h2')?.textContent?.trim()).toBe('Ingredientes del plato')
})

it('should name the back link', async () => {
  const { el } = await render()
  const back = el.querySelector('.back-link')!
  expect(back.getAttribute('aria-label')).toBe('Volver al listado de platos')
  expect(back.querySelector('lucide-icon')!.getAttribute('aria-hidden')).toBe('true')
})

it('should title the edit page "Editar plato"', async () => {
  const { el } = await render({ dishId: 'd1' })
  expect(el.querySelector('h1')?.textContent?.trim()).toBe('Editar plato')
})
```

Ejecutar → **falla**.

**2. Código (verde)**

- `<div class="fake-title">{{ pageTitle }}</div>` → `<h1 class="page-title">{{ pageTitle }}</h1>`.
- `<div class="fake-subtitle">Ingredientes del plato</div>` → `<h2 class="section-title" id="ingredients-title">Ingredientes del plato</h2>`.
- Enlace de volver: `<a … class="back-link" aria-label="Volver al listado de platos">` y `aria-hidden="true"` en su `<lucide-icon>`.
- CSS: renombrar `.fake-title` → `.page-title` y `.fake-subtitle` → `.section-title` (mismas reglas; `margin: 0` ya lo da el reset global).

Ejecutar → **pasa**.

**3. Refactor:** eliminar del CSS la regla `.ingredients-section h3` (ya no se usa).

---

### Tarea 6: Lista de ingredientes con botón "Quitar" nativo

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.html`, `dish-form.component.css`

**1. Test (rojo)**

```ts
it('should list ingredients as a list with a named remove button', async () => {
  const { el, fixture, component } = await render()
  component.form.ingredients = [{ ingredientId: 'i1', quantity: 2 }]
  fixture.detectChanges()
  await fixture.whenStable()

  const items = el.querySelectorAll('ul.ingredient-chips > li')
  expect(items.length).toBe(1)
  const remove = items[0]!.querySelector('button')!
  expect(remove.getAttribute('type')).toBe('button')
  expect(remove.getAttribute('aria-label')).toBe('Quitar Tomate (kg)')
  expect(remove.querySelector('lucide-icon')!.getAttribute('aria-hidden')).toBe('true')
})
```

Ejecutar → **falla**.

**2. Código (verde)** — sustituir el bloque `@if (form.ingredients.length > 0)` por:

```html
@if (form.ingredients.length > 0) {
  <ul class="ingredient-chips" aria-labelledby="ingredients-title">
    @for (ing of form.ingredients; track ing.ingredientId) {
      <li class="ingredient-chip">
        <span>{{ getIngredientName(ing.ingredientId) }} — {{ ing.quantity }}</span>
        <button type="button" class="chip-remove"
                [attr.aria-label]="'Quitar ' + getIngredientName(ing.ingredientId)"
                (click)="removeIngredient(ing.ingredientId)">
          <lucide-icon name="trash-2" [size]="14" aria-hidden="true"></lucide-icon>
        </button>
      </li>
    }
  </ul>
}
```

CSS: en `.ingredient-chips` añadir `list-style: none` (el reset global ya quita márgenes y paddings).

Ejecutar → **pasa**.

**3. Refactor:** nada.

---

### Tarea 7: Fila "Añadir ingrediente" con etiquetas y botón nativo

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.html`, `dish-form.component.css`

**1. Test (rojo)**

```ts
it('should label the add-ingredient controls and use a real button', async () => {
  const { el } = await render()
  expect(labelOf(el, el.querySelector('#new-ingredient')!)).toBe('Ingrediente')
  expect(labelOf(el, el.querySelector('#new-ingredient-qty')!)).toBe('Cantidad')

  const add = el.querySelector('button.add-ingredient-btn')!
  expect(add.getAttribute('type')).toBe('button')
  expect(add.getAttribute('aria-label')).toBe('Añadir ingrediente')
})

it('should not leave interactive divs in the form', async () => {
  const { el } = await render()
  expect(el.querySelectorAll('div[class*="btn"], div[class*="chip-remove"]').length).toBe(0)
})
```

Ejecutar → **falla**.

**2. Código (verde)** — sustituir `.add-ingredient-row` por:

```html
<div class="add-ingredient-row">
  <div class="form-group add-ingredient-field">
    <label class="field-label" for="new-ingredient">Ingrediente</label>
    <select id="new-ingredient" class="form-control" [(ngModel)]="newIngredientId" name="newIngredientId">
      <option value="">Seleccionar ingrediente</option>
      @for (i of ingredientStore.ingredients(); track i.id) {
        <option [value]="i.id">{{ i.name }} ({{ i.unit }})</option>
      }
    </select>
  </div>
  <div class="form-group">
    <label class="field-label" for="new-ingredient-qty">Cantidad</label>
    <input id="new-ingredient-qty" type="number" min="0" step="any" class="form-control qty-input"
           [(ngModel)]="newIngredientQty" name="newIngredientQty" />
  </div>
  <button type="button" class="btn btn-secondary btn-sm add-ingredient-btn"
          aria-label="Añadir ingrediente" (click)="addIngredient()">
    <lucide-icon name="plus" [size]="14" aria-hidden="true"></lucide-icon>
  </button>
</div>
```

CSS: `.add-ingredient-field { flex: 1 }` (sustituye a `.add-ingredient-row select { flex: 1 }`).

Ejecutar → **pasa**.

**3. Refactor:** eliminar `.btn, .chip-remove { cursor: pointer }` duplicado si ya lo cubre el CSS global.

---

### Tarea 8: Validación con errores asociados a cada campo (3.3.1, 3.3.3)

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.ts`, `dish-form.component.html`, `dish-form.component.css`

**1. Test (rojo)**

```ts
it('should not submit and should show linked errors when required fields are invalid', async () => {
  const { el, fixture, component, dishStore } = await render()
  component.form.name = '  '
  component.form.price = 0

  el.querySelector('form')!.dispatchEvent(new Event('submit'))
  await fixture.whenStable()
  fixture.detectChanges()

  expect(dishStore.create).not.toHaveBeenCalled()

  const name = el.querySelector('#dish-name')!
  expect(name.getAttribute('aria-invalid')).toBe('true')
  const nameError = el.querySelector(`#${name.getAttribute('aria-describedby')}`)!
  expect(nameError.textContent).toContain('Escribe el nombre del plato')

  const price = el.querySelector('#dish-price')!
  expect(price.getAttribute('aria-invalid')).toBe('true')
  expect(el.querySelector(`#${price.getAttribute('aria-describedby')}`)!.textContent)
    .toContain('El precio debe ser mayor que 0')
})

it('should clear the error once the field is valid', async () => {
  const { el, fixture, component } = await render()
  component.form.name = ''
  el.querySelector('form')!.dispatchEvent(new Event('submit'))
  await fixture.whenStable(); fixture.detectChanges()
  component.form.name = 'Sopa'; component.form.price = 5
  el.querySelector('form')!.dispatchEvent(new Event('submit'))
  await fixture.whenStable(); fixture.detectChanges()
  expect(el.querySelector('#dish-name')!.getAttribute('aria-invalid')).not.toBe('true')
})
```

Ejecutar → **falla**.

**2. Código (verde)**

`dish-form.component.ts`:

```ts
fieldErrors = signal<{ name?: string; price?: string }>({})

private validate(): boolean {
  const errors: { name?: string; price?: string } = {}
  if (!this.form.name || this.form.name.trim() === '') {
    errors.name = 'Escribe el nombre del plato.'
  }
  if (!(Number(this.form.price) > 0)) {
    errors.price = 'El precio debe ser mayor que 0 (por ejemplo, 9,50).'
  }
  this.fieldErrors.set(errors)
  return Object.keys(errors).length === 0
}
```

y al inicio de `onSubmit()`: `if (!this.validate()) return`.

HTML (nombre; análogo para precio con `dish-price-error`):

```html
<input id="dish-name" … aria-required="true"
       [attr.aria-invalid]="fieldErrors().name ? 'true' : null"
       [attr.aria-describedby]="fieldErrors().name ? 'dish-name-error' : null" />
@if (fieldErrors().name) {
  <p class="field-error" id="dish-name-error">{{ fieldErrors().name }}</p>
}
```

CSS: `.field-error { color: #fca5a5; font-size: 13px; }` (color claro sobre fondo oscuro; el contraste se mide en la tarea 13).

Ejecutar → **pasa**. El texto del error no depende solo del color (incluye el mensaje).

**3. Refactor:** actualizar los tests de las tareas anteriores que envían el formulario para que rellenen nombre y precio válidos (la tarea 2 ya lo hace).

---

### Tarea 9: Foco al primer campo con error y resumen anunciado

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.ts`, `dish-form.component.html`

**1. Test (rojo)**

```ts
it('should move focus to the first invalid field on a failed submit', async () => {
  const { el, fixture, component } = await render()
  document.body.appendChild(el) // necesario para que el foco funcione en jsdom
  component.form.name = ''
  component.form.price = 0

  el.querySelector('form')!.dispatchEvent(new Event('submit'))
  await fixture.whenStable(); fixture.detectChanges()

  expect(document.activeElement).toBe(el.querySelector('#dish-name'))
})

it('should announce how many fields need fixing', async () => {
  const { el, fixture, component } = await render()
  component.form.name = ''
  component.form.price = 0
  el.querySelector('form')!.dispatchEvent(new Event('submit'))
  await fixture.whenStable(); fixture.detectChanges()

  const summary = el.querySelector('[role="alert"].error-summary')!
  expect(summary.textContent).toContain('2 campos')
})
```

Ejecutar → **falla**.

**2. Código (verde)**

`dish-form.component.ts`: inyectar `ElementRef` (`private readonly host = inject(ElementRef<HTMLElement>)`) y, tras `validate()` fallido en `onSubmit()`:

```ts
if (!this.validate()) {
  queueMicrotask(() => {
    this.host.nativeElement.querySelector('[aria-invalid="true"]')?.focus()
  })
  return
}
```

HTML, justo encima del primer campo, dentro del `<form>`:

```html
@if (errorCount() > 0) {
  <div class="alert-error error-summary" role="alert">
    Hay {{ errorCount() }} {{ errorCount() === 1 ? 'campo' : 'campos' }} por corregir.
  </div>
}
```

con `errorCount = computed(() => Object.keys(this.fieldErrors()).length)` en el componente (importar `computed`).

Ejecutar → **pasa**.

**3. Refactor:** nada.

---

### Tarea 10: Mensajes de estado anunciados y envío no duplicable (4.1.3)

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.ts`, `dish-form.component.html`

**1. Test (rojo)**

```ts
it('should announce server errors with role="alert"', async () => {
  const { el, fixture, component, dishStore } = await render()
  dishStore.create.mockRejectedValue({ error: { message: 'El plato ya existe' } })
  component.form.name = 'Sopa'; component.form.price = 5

  el.querySelector('form')!.dispatchEvent(new Event('submit'))
  await fixture.whenStable(); fixture.detectChanges()

  const alert = el.querySelector('.alert-error[role="alert"]')!
  expect(alert.textContent).toContain('El plato ya existe')
})

it('should announce added and removed ingredients in a polite live region', async () => {
  const { el, fixture, component } = await render()
  component.newIngredientId = 'i1'
  component.newIngredientQty = 2
  component.addIngredient()
  fixture.detectChanges(); await fixture.whenStable()

  const status = el.querySelector('[role="status"]')!
  expect(status.getAttribute('aria-live')).toBe('polite')
  expect(status.textContent).toContain('Tomate (kg) añadido')

  component.removeIngredient('i1')
  fixture.detectChanges(); await fixture.whenStable()
  expect(status.textContent).toContain('Tomate (kg) quitado')
})

it('should ignore a second submit while saving and expose aria-busy', async () => {
  const { el, fixture, component, dishStore } = await render()
  let finish!: () => void
  dishStore.create.mockReturnValue(new Promise<void>(r => (finish = r)))
  component.form.name = 'Sopa'; component.form.price = 5

  const form = el.querySelector('form')!
  form.dispatchEvent(new Event('submit'))
  form.dispatchEvent(new Event('submit'))
  fixture.detectChanges()

  expect(dishStore.create).toHaveBeenCalledOnce()
  expect(el.querySelector('button[type="submit"]')!.getAttribute('aria-disabled')).toBe('true')
  finish()
})
```

Ejecutar → **falla**.

**2. Código (verde)**

- HTML: `<div class="alert-error" role="alert">{{ error() }}</div>`; región viva siempre presente: `<p class="sr-only" role="status" aria-live="polite">{{ liveMessage() }}</p>`; botón Guardar con `[attr.aria-disabled]="loading() ? 'true' : null"` (se mantiene enfocable; no usar `disabled`).
- TS: `liveMessage = signal('')`; en `addIngredient()` tras añadir → `this.liveMessage.set(`${this.getIngredientName(id)} añadido`)`; en `removeIngredient()` → `` `${nombre} quitado` `` (calcular el nombre antes de filtrar); al inicio de `onSubmit()`: `if (this.loading()) return`.
- `src/styles.css`: clase utilitaria visualmente oculta:

```css
.sr-only {
  position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px;
  overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; border: 0;
}
```

Ejecutar → **pasa**.

**3. Refactor:** nada.

---

### Tarea 11: Gestión del foco al quitar un ingrediente (2.4.3)

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`, `dish-form.component.ts`

**1. Test (rojo)**

```ts
it('should keep focus inside the list after removing an ingredient', async () => {
  const { el, fixture, component } = await render()
  document.body.appendChild(el)
  component.form.ingredients = [
    { ingredientId: 'i1', quantity: 1 },
    { ingredientId: 'i2', quantity: 1 }
  ]
  fixture.detectChanges(); await fixture.whenStable()

  const first = el.querySelector<HTMLButtonElement>('ul.ingredient-chips li button')!
  first.focus()
  first.click()
  fixture.detectChanges(); await fixture.whenStable()
  await new Promise(r => setTimeout(r))

  const remaining = el.querySelector('ul.ingredient-chips li button')
  expect(document.activeElement).toBe(remaining)
})

it('should move focus to the ingredient select when the list becomes empty', async () => {
  const { el, fixture, component } = await render()
  document.body.appendChild(el)
  component.form.ingredients = [{ ingredientId: 'i1', quantity: 1 }]
  fixture.detectChanges(); await fixture.whenStable()

  el.querySelector<HTMLButtonElement>('ul.ingredient-chips li button')!.click()
  fixture.detectChanges(); await fixture.whenStable()
  await new Promise(r => setTimeout(r))

  expect(document.activeElement).toBe(el.querySelector('#new-ingredient'))
})
```

Ejecutar → **falla** (el foco se pierde en `body`).

**2. Código (verde)** en `removeIngredient()`: tras filtrar,

```ts
setTimeout(() => {
  const host: HTMLElement = this.host.nativeElement
  const next = host.querySelector<HTMLElement>('ul.ingredient-chips li button')
  ;(next ?? host.querySelector<HTMLElement>('#new-ingredient'))?.focus()
})
```

Ejecutar → **pasa**.

**3. Refactor:** extraer `focusAfterRemove()` como método privado.

---

### Tarea 12: Foco visible en todos los controles (2.4.7, 2.4.11)

**Estado:** ⬜ Pendiente

**Archivos:** `src/styles.css`

Sin test automático: jsdom no calcula `:focus-visible` ni pintado (ver D1).

**1. Verificación previa (rojo, manual):** en `npm run dev:admin`, con el formulario abierto y solo Tab, comprobar que **no se ve el foco** en "Cancelar", "Guardar", el botón de añadir y los botones "Quitar" (causa: `button { outline: none }` y ningún `:focus-visible`).

**2. Código (verde)** en `src/styles.css`:

- Borrar `outline: none;` de la regla `button { … }`.
- Añadir:

```css
:focus-visible {
  outline: 2px solid var(--green-light);
  outline-offset: 2px;
}

.form-control:focus-visible {
  outline: 2px solid var(--green-light);
  outline-offset: 1px;
}
```

- Mantener el cambio de borde/`box-shadow` de `.form-control:focus` (se suma al contorno). Quitar su `outline: none`.
- Comprobar que ningún contenedor con `overflow: hidden` recorta el contorno (`.card`, `.form-card`) y que no hay elementos `position: sticky/fixed` que tapen el campo enfocado (2.4.11).

**3. Verificación (verde, manual):** recorrer con Tab los 13 puntos de foco (volver, nombre, precio, categoría, disponible, descripción, ingrediente, cantidad, añadir, [quitar…], cancelar, guardar) y confirmar contorno verde de 2 px visible y no recortado sobre `--bg-card` (#1a1e2b); contraste del contorno `--green-light` (#4ade80) sobre la tarjeta = 9,5:1 (≥ 3:1).

---

### Tarea 13: Contraste de texto y bordes, y tamaño de objetivo (1.4.3, 1.4.11, 2.5.8)

**Estado:** ⬜ Pendiente

**Archivos:** `src/styles.css`, `dish-form.component.css`

Sin test automático (jsdom no resuelve contraste ni tamaños; ver D1). Se verifica con cálculo y medición.

**1. Verificación previa (rojo):** medir y comprobar que falla:

| Elemento | Medición actual | Mínimo |
|---|---|---|
| Placeholder (`--text-muted` #5c6378 sobre #1e2231) | 2,64:1 | 4,5:1 |
| Borde de input (#2a2f42 sobre tarjeta #1a1e2b) | 1,25:1 | 3:1 |
| Botón "Quitar" (≈ 16×16 px) | ≈ 16 px | 24 px |

**2. Código (verde)**

`src/styles.css`:

```css
:root {
  --border-input: #707894; /* 3,8:1 sobre --bg-card; 3,6:1 sobre --bg-input */
}

.form-control { border: 1px solid var(--border-input); }
.form-control::placeholder { color: var(--text-secondary); } /* 5,1:1 */
```

`dish-form.component.css`:

```css
.chip-remove {
  min-width: 24px;
  min-height: 24px;
  align-items: center;
  justify-content: center;
  color: var(--text-secondary); /* icono ≥ 3:1 */
}
```

También: comprobar el texto de `.field-error`/`.alert-error` (#fca5a5 / `--red` sobre el fondo real) y, si alguno queda < 4,5:1, aclarar el color.

**3. Verificación (verde):** recalcular los ratios con el script de contraste (misma fórmula WCAG usada para este plan) y medir con DevTools que `.chip-remove`, `.back-link`, `.btn-sm` y `.add-ingredient-btn` miden ≥ 24×24 px; todos los ratios ≥ mínimo.

---

### Tarea 14: Título de página por ruta (2.4.2)

**Estado:** ⬜ Pendiente

**Archivos:** `src/app/features/dishes/dishes.routes.spec.ts` (nuevo), `src/app/features/dishes/dishes.routes.ts`

**1. Test (rojo)**

```ts
import { DISH_ROUTES } from './dishes.routes'

describe('DISH_ROUTES', () => {
  it('should set a distinct document title for the dish form routes', () => {
    expect(DISH_ROUTES.find(r => r.path === 'new')?.title).toBe('Nuevo plato · RestTek')
    expect(DISH_ROUTES.find(r => r.path === ':id/edit')?.title).toBe('Editar plato · RestTek')
  })
})
```

Ejecutar: `npx ng test --watch=false --include='**/dishes.routes.spec.ts'` → **falla**.

**2. Código (verde)** en `dishes.routes.ts`: añadir `title: 'Nuevo plato · RestTek'` a la ruta `new` y `title: 'Editar plato · RestTek'` a `:id/edit`.

Ejecutar → **pasa**.

**3. Refactor:** nada.

---

### Tarea 15: Red de seguridad con axe-core y recorrido final con teclado

**Estado:** ⬜ Pendiente

**Archivos:** `dish-form.component.spec.ts`

**1. Test (debe pasar si las tareas 2-11 están bien):**

```ts
import axe from 'axe-core'

describe('axe-core', () => {
  for (const [name, opts] of [['creación', {}], ['edición', { dishId: 'd1' }]] as const) {
    it(`should have no violations in ${name}`, async () => {
      const { el, fixture, component } = await render(opts)
      component.form.ingredients = [{ ingredientId: 'i1', quantity: 1 }]
      fixture.detectChanges(); await fixture.whenStable()
      document.body.appendChild(el)

      const results = await axe.run(el, {
        rules: { 'color-contrast': { enabled: false } } // jsdom no calcula contraste: ver tarea 13
      })
      expect(results.violations.map(v => `${v.id}: ${v.help}`)).toEqual([])
    })
  }
})
```

Ejecutar: `npx ng test --watch=false` → si hay violaciones, **corregirlas** (volver a la tarea correspondiente) hasta que pase.

**2. Recorrido manual completo con solo teclado** (`npm run dev:api` y `npm run dev:admin`, sin tocar el ratón):

1. Entrar a `/restaurants/rest-1/dishes/new`; el primer Tab llega al enlace de volver (foco visible).
2. Tab recorre, en este orden: volver → nombre → precio → categoría → disponible → descripción → ingrediente → cantidad → añadir → cancelar → guardar.
3. Rellenar con teclado (flechas en los selects), añadir un ingrediente con Enter/Espacio; quitarlo con Enter y comprobar que el foco no se pierde.
4. Enviar con Enter desde un campo de texto y con Espacio/Enter sobre "Guardar"; el plato se crea y se vuelve al listado.
5. Repetir en `/restaurants/rest-1/dishes/:id/edit`.
6. Provocar errores (nombre vacío): el foco salta al campo, el mensaje se lee junto a él.

**3. Refactor:** nada. Ejecutar `npx ng build --configuration development` y `npm test` (API) desde la raíz para confirmar que no hay regresiones.

### Tarea 16: Vídeo con Playwright del uso del formulario solo con teclado

**Estado:** ⬜ Pendiente

**Archivos:** `packages/web-admin/playwright.config.ts` (nuevo), `packages/web-admin/e2e/dish-form-keyboard.spec.ts` (nuevo), `packages/web-admin/package.json`, `.gitignore`

Se hace **después** de las tareas 1-15: es el test de aceptación de extremo a extremo y necesita el formulario ya accesible.

**1. Test (rojo)** — `e2e/dish-form-keyboard.spec.ts`. Usa **solo** `page.keyboard` (nunca `click`, `fill` ni ratón) con pausas entre acciones; si se ejecuta antes de las tareas 2-11, falla en la primera aserción (no existe el resumen de errores).

```ts
import { test, expect, type Page } from '@playwright/test'
import { mkdirSync } from 'node:fs'

const API = 'http://localhost:3000/api/v1'
const PAUSE = 700 // ms entre acciones, para que el vídeo se pueda seguir
const dishName = `Plato accesible ${Date.now()}`

const pause = (page: Page, ms = PAUSE) => page.waitForTimeout(ms)
const press = async (page: Page, key: string) => { await page.keyboard.press(key); await pause(page) }
const type = async (page: Page, text: string) => { await page.keyboard.type(text, { delay: 90 }); await pause(page) }

/** Avanza con Tab (o Shift+Tab) hasta que el elemento indicado tiene el foco. */
async function tabTo(page: Page, selector: string, key: 'Tab' | 'Shift+Tab' = 'Tab') {
  for (let i = 0; i < 20; i++) {
    await press(page, key)
    if (await page.locator(selector).first().evaluate(el => el === document.activeElement)) return
  }
  throw new Error(`No se llegó a ${selector} con ${key}`)
}

test('formulario de platos operable solo con teclado', async ({ page, request }) => {
  // Sesión: token por API (el login no es objeto de este vídeo)
  const login = await request.post(`${API}/auth/login`, {
    data: { email: 'admin@resttek.com', password: 'admin@resttek.com' }
  })
  const { token, employee } = await login.json()
  await page.addInitScript(([t, u]) => {
    localStorage.setItem('auth_token', t)
    localStorage.setItem('auth_user', u)
  }, [token, JSON.stringify(employee)])

  await page.goto('/restaurants/rest-1/dishes/new')
  await expect(page.getByRole('heading', { level: 1, name: 'Nuevo plato' })).toBeVisible()
  // Garantía de "solo teclado": cuenta cualquier evento de ratón/puntero
  await page.evaluate(() => {
    ;(window as any).__pointerEvents = 0
    for (const t of ['mousedown', 'pointerdown']) {
      addEventListener(t, () => ((window as any).__pointerEvents)++, true)
    }
  })
  await pause(page, 1500)

  try {
    // 1) Guardar con datos incorrectos (nombre vacío y precio 0) → errores
    await tabTo(page, 'button[type="submit"]')
    await press(page, 'Enter')
    await expect(page.locator('.error-summary')).toContainText('2 campos')
    await expect(page.locator('#dish-name')).toBeFocused()
    await expect(page.locator('#dish-name-error')).toBeVisible()
    await pause(page, 1500)

    // 2) Añadir un ingrediente y quitarlo
    await tabTo(page, '#new-ingredient')
    await press(page, 'ArrowDown') // primera opción real: "Tomate"
    await tabTo(page, '#new-ingredient-qty')
    await press(page, 'Control+A')
    await type(page, '2')
    await tabTo(page, '.add-ingredient-btn')
    await press(page, 'Enter')
    await expect(page.locator('ul.ingredient-chips li')).toHaveCount(1)
    await pause(page, 1200)

    await tabTo(page, 'ul.ingredient-chips li button', 'Shift+Tab')
    await press(page, 'Enter')
    await expect(page.locator('ul.ingredient-chips li')).toHaveCount(0)
    await expect(page.locator('#new-ingredient')).toBeFocused()
    await pause(page, 1200)

    // 3) Datos correctos y guardar
    await tabTo(page, '#dish-name', 'Shift+Tab')
    await press(page, 'Control+A')
    await type(page, dishName)
    await press(page, 'Tab') // precio
    await press(page, 'Control+A')
    await type(page, '9.5')
    await press(page, 'Tab') // categoría
    await type(page, 'Postre')
    await press(page, 'Tab') // disponible
    await press(page, 'Tab') // descripción
    await type(page, 'Creado solo con el teclado')
    await tabTo(page, 'button[type="submit"]')
    await press(page, 'Enter')

    await page.waitForURL('**/restaurants/rest-1/dishes')
    await expect(page.getByText(dishName)).toBeVisible()
    await pause(page, 2000)

    expect(await page.evaluate(() => (window as any).__pointerEvents)).toBe(0)
  } finally {
    // Limpieza: borrar el plato creado en la BD de desarrollo
    const headers = { Authorization: `Bearer ${token}` }
    const dishes = await (await request.get(`${API}/restaurants/rest-1/dishes`, { headers })).json()
    const created = dishes.find((d: { name: string }) => d.name === dishName)
    if (created) await request.delete(`${API}/restaurants/rest-1/dishes/${created.id}`, { headers })

    // Guardar el vídeo con nombre fijo
    mkdirSync('e2e/videos', { recursive: true })
    await page.close()
    await page.video()?.saveAs('e2e/videos/dish-form-keyboard.webm')
  }
})
```

Ejecutar: `npx playwright test` → debe **fallar** antes de las tareas 2-11 (y antes de instalar Playwright: "playwright: not found").

**2. Código (verde)**

- Instalar: `npm install -D @playwright/test -w @resttek/web-admin` (desde la raíz). No hace falta `npx playwright install`: se usa el Chrome del sistema.
- `packages/web-admin/playwright.config.ts`:

```ts
import { defineConfig } from '@playwright/test'

export default defineConfig({
  testDir: './e2e',
  timeout: 120_000,
  reporter: 'list',
  outputDir: './e2e/.output',
  use: {
    baseURL: 'http://localhost:4200',
    channel: 'chrome',
    headless: true,
    viewport: { width: 1280, height: 720 },
    video: { mode: 'on', size: { width: 1280, height: 720 } }
  },
  webServer: [
    { command: 'npm run dev:api', cwd: '../..', port: 3000, reuseExistingServer: true },
    { command: 'npm run dev:admin', cwd: '../..', port: 4200, reuseExistingServer: true }
  ]
})
```

- `packages/web-admin/package.json`: script `"e2e": "playwright test"`.
- `.gitignore` (raíz): añadir `packages/web-admin/e2e/.output/`, `packages/web-admin/e2e/videos/` y `playwright-report/` (ver Q7).
- Antes de ejecutar, poblar datos: `npm run seed` (desde la raíz).

Ejecutar: `npm run e2e -w @resttek/web-admin` → **pasa** y genera `packages/web-admin/e2e/videos/dish-form-keyboard.webm`.

**3. Refactor:** si el vídeo va demasiado rápido o lento, ajustar `PAUSE` (700 ms). Si hay inestabilidad, sustituir pausas por `expect(...)` donde proceda, manteniendo las pausas visibles.

**4. Comprobación del vídeo:** abrirlo (o extraer fotogramas con `ffmpeg -i e2e/videos/dish-form-keyboard.webm -vf fps=1 /tmp/frames-%02d.png`, si hay `ffmpeg`) y confirmar que se ven, en orden: errores de validación, ingrediente añadido y eliminado, y plato guardado en el listado; que el foco visible se aprecia en cada paso y que no aparece cursor ni clics.

## 5. Criterios de aceptación

- [ ] El formulario se completa y se envía solo con teclado (recorrido manual de la tarea 15, creación y edición).
- [ ] El orden de tabulación es lógico: volver → nombre → precio → categoría → disponible → descripción → ingrediente → cantidad → añadir → [quitar…] → cancelar → guardar; sin `tabindex` positivo (`grep -rn 'tabindex' dish-form.component.html` no devuelve resultados mayores que 0).
- [ ] Todos los controles enfocables muestran un foco visible de ≥ 2 px y ≥ 3:1 de contraste, no recortado ni tapado (verificación manual de la tarea 12).
- [ ] Todo campo tiene un `<label>` asociado y los controles solo-icono tienen nombre accesible (tests de las tareas 4-7).
- [ ] Enter envía el formulario; "Guardar" es un `button[type=submit]` y "Cancelar" un enlace (tareas 2-3).
- [ ] Los errores de validación se identifican por campo con `aria-invalid` y `aria-describedby`, se resume cuántos hay y el foco va al primero (tareas 8-9).
- [ ] El error del servidor y los cambios en ingredientes se anuncian (`role="alert"` / `role="status"`) y no se puede enviar dos veces mientras se guarda (tarea 10).
- [ ] El texto, el placeholder y los bordes de controles cumplen 4,5:1 / 3:1 y los objetivos táctiles miden ≥ 24×24 px (tarea 13, con las mediciones anotadas).
- [ ] Cada ruta del formulario tiene un título de documento distinto (tarea 14).
- [ ] `npx ng test --watch=false` en `packages/web-admin` pasa, incluido axe-core sin violaciones (tarea 15).
- [ ] Existe un **vídeo generado con Playwright** (`packages/web-admin/e2e/videos/dish-form-keyboard.webm`, producido por `npm run e2e -w @resttek/web-admin`) donde, **solo con teclado y con una pausa entre acciones**, se ve: (1) guardar el formulario con datos incorrectos y aparecer los errores, (2) añadir un ingrediente y eliminarlo, (3) rellenar datos correctos y guardar el plato, que aparece en el listado. El test confirma que no se produjo ningún evento de ratón/puntero y borra el plato creado (tarea 16).
- [ ] `npx ng build --configuration development` en web-admin compila y `npm test` (API) sigue pasando.

## 6. Decisiones tomadas y dudas abiertas

### Decisiones tomadas por el modelo

| # | Decisión | Motivo | Alternativa descartada |
|---|---|---|---|
| D1 | Añadir infraestructura mínima de tests a web-admin (builder `unit-test` + vitest + jsdom + axe-core) solo para este formulario, y tareas manuales para lo que jsdom no puede medir (foco visible, contraste, tamaños). | Permite TDD real sobre semántica, etiquetas, roles y teclado, que es lo que se rompe con más facilidad; `tsconfig.spec.json` ya estaba preparado. | Solo verificación manual; un e2e con Playwright (más pesado). |
| D2 | Mantener `ngModel` (formularios dirigidos por plantilla) en vez de migrar a signal forms / reactive forms. | Fuera de alcance; el cambio de accesibilidad no lo necesita. | Reescribir el formulario. |
| D3 | Validación mínima: nombre obligatorio y precio > 0. Descripción e ingredientes siguen opcionales. | Es lo que la API y el modelo ya implican; evita inventar reglas de negocio. | Exigir al menos un ingrediente. |
| D4 | El botón Guardar usa `aria-disabled` y no `disabled` mientras guarda. | `disabled` lo saca del orden de tabulación y puede perder el foco. | Atributo `disabled`. |
| D5 | Cambios de color/foco en `styles.css` (globales). | Las variables y la regla `button { outline: none }` son globales; un parche solo para este componente dejaría el sistema incoherente. | Estilos locales con `::ng-deep`. |
| D6 | Etiquetas visibles también para "Ingrediente" y "Cantidad". | Los placeholders no sustituyen a una etiqueta (3.3.2) y dejan de verse al escribir. | Etiquetas ocultas con `.sr-only`. |
| D7 | Los criterios de WCAG 2.2 AA se aplican completos a esta pantalla (no solo el teclado del enunciado). | El issue pide "siguiendo WCAG 2.2 AA" y enumera el teclado como mínimo. | Limitarse a los tres puntos de teclado/foco. |
| D8 | El vídeo se graba con `@playwright/test` (opción `video`) usando el Chrome del sistema (`channel: 'chrome'`) y el test arranca la API y web-admin con `webServer` (reutiliza los que ya estén corriendo). | Evita descargar navegadores y deja un único comando (`npm run e2e`). | Script suelto con la librería `playwright`; levantar los servidores a mano. |
| D9 | La sesión se inicia inyectando el token por API en `localStorage`, y el vídeo empieza ya en el formulario. | El vídeo pedido trata del formulario; el login por teclado alargaría el vídeo sin aportar a este criterio. | Iniciar sesión también con teclado dentro del vídeo. |
| D10 | El test crea un plato real en la BD de desarrollo con nombre único y lo borra al terminar (`finally`); el vídeo no se versiona (`.gitignore`). | No deja basura en `resttek.db` y evita meter binarios en el repositorio. | Usar una BD aparte; subir el `.webm` al repositorio. |

### Dudas abiertas (para el usuario)

> **Resolución (2026-11-30):** el usuario indica asumir todas las propuestas por defecto. Las dudas quedan cerradas con la respuesta de la columna "Propuesta por defecto".

| # | Pregunta | Propuesta por defecto | Tareas afectadas |
|---|---|---|---|
| Q1 | ¿Qué número tiene el issue en GitHub? El nombre del plan y de la rama usan `sin-issue`. | Dejar `sin-issue` (rama `sin-issue-accesibilidad-formulario-platos`). | Nombre del plan y de la rama |
| Q2 | ¿Se acepta que los cambios de foco y de borde de inputs (`--border-input`) sean **globales** y afecten a todos los formularios de web-admin? | Sí (D5); es una mejora coherente y el aspecto cambia poco. | 12, 13 |
| Q3 | ¿Se acepta añadir `jsdom` y `axe-core` como devDependencies y un target `test` en web-admin? | Sí (D1). Si no, las tareas 1-11 y 14-15 pasarían a verificación manual. | 1-11, 14, 15 |
| Q4 | ¿Debe exigirse al menos un ingrediente o permitir precio 0 (platos gratis/promos)? | Precio > 0 y ingredientes opcionales (D3). | 8 |
| Q5 | ¿Se hará después el mismo trabajo en los formularios de ingredientes, empleados y restaurantes (comparten patrón `fake-label`/`div.btn`)? | Fuera de este plan; se planificaría aparte reutilizando estas piezas. | Ninguna ahora |
| Q6 | ¿Se espera conformidad con lectores de pantalla concretos (NVDA, VoiceOver)? | Verificación con axe-core y estructura semántica; sin pruebas con lectores reales. | 15 |
| Q7 | ¿El vídeo debe quedar commiteado en el repositorio (p. ej. para adjuntarlo a la PR) o solo generarse bajo demanda? | Solo bajo demanda y fuera de git (D10); la ruta se indica al terminar. | 16 |
| Q8 | ¿Está bien añadir `@playwright/test` como devDependency y usar el Chrome instalado en el sistema? | Sí (D8). Si no hay Chrome en otro equipo, habría que ejecutar `npx playwright install chromium`. | 16 |
