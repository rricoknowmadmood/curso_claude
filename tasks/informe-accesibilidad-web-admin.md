# Informe de accesibilidad (WCAG 2.1/2.2 AA) - `packages/web-admin`

Fecha: 2026-12-01. Alcance: solo `packages/web-admin` (plantillas, componentes, estilos, rutas). Auditoría estática de código; no se ha probado con lector de pantalla. No se ha modificado código de la aplicación.

Rutas relativas a `packages/web-admin/src/` salvo que se indique lo contrario.

**Dependencia de `web-shared`:** web-admin importa `LoginComponent`, `AuthStore`, `AuthService`, `authGuard` e interceptores de `@resttek/web-shared` (`app/app.routes.ts:2,7`). Solo `LoginComponent` (`packages/web-shared/src/lib/components/login/login.component.html`) renderiza UI. Sus etiquetas son correctas (`label for`, `autocomplete`), pero su mensaje de error (`login.component.html:10`) sufre W-07 y le aplican W-04, W-05 y W-10. Los estilos globales (`styles.css`) afectan también al login.

## 1. Resumen ejecutivo

- Total: **23 hallazgos** (3 Críticas, 10 Altas, 5 Medias, 5 Bajas).
- Lo correcto: `lang="es"` (`index.html:2`), viewport sin bloqueo de zoom, `<main>` en el shell, formularios de restaurante/ingrediente/empleado con `label for`, `alt=""` decorativo en logos de la lista.
- Lo más grave: el formulario de platos (`dish-form`) no es accesible. Usa `div` como etiquetas, como botones y como título, y no es un `<form>`, así que no se puede completar con teclado ni con lector. Casi todos los botones con solo icono (cerrar sesión, editar, eliminar, volver) no tienen nombre accesible.
- Transversal: se elimina el indicador de foco en botones, el texto `--text-muted` tiene un contraste de 2,45 a 3,23:1, no hay validación ni errores asociados, los errores no se anuncian, el título de página es el mismo en todas las rutas, no hay "saltar al contenido" ni gestión de foco al cambiar de ruta, y no hay ningún `@media` (falla el reflow a 320 px).
- Los ratios de contraste se calcularon con la fórmula WCAG sobre los colores de `styles.css:3-26`.

## 2. Tabla de hallazgos (por severidad)

| ID | Sev. | WCAG (nivel) | Archivo:línea | Resumen |
|---|---|---|---|---|
| W-01 | Crítica | 1.3.1, 3.3.2, 4.1.2 (A) | features/dishes/pages/dish-form/dish-form.component.html:18,23,28,37,45,67,73 | Etiquetas falsas (`div.fake-label`) y controles sin nombre |
| W-02 | Crítica | 2.1.1, 4.1.2 (A) | dish-form.component.html:58,74,81,82 | `div` con `(click)` no operables por teclado; no es `<form>` |
| W-03 | Crítica | 4.1.2, 2.4.4, 1.1.1 (A) | core/layout/shell.component.html:75; dish-list.component.html:51,54; ingredient-list.component.html:42,45; `back-link` en 4 formularios | Botones y enlaces solo con icono sin nombre accesible |
| W-04 | Alta | 2.4.7 (AA), 1.4.11 (AA) | styles.css:54-60,135-139 | Foco eliminado (`outline:none`) y sustituido por un halo casi invisible |
| W-05 | Alta | 1.4.3 (AA) | styles.css:141-143,175-184; shell.component.css:338-345,402-415,468-472; dashboard.component.css:33-37 | `--text-muted` (#5c6378) con 2,45 a 3,23:1 |
| W-06 | Alta | 3.3.1 (A), 3.3.3 (AA), 3.3.2 (A), 1.3.1 (A) | todos los formularios | Sin validación en cliente ni errores asociados a campo |
| W-07 | Alta | 4.1.3 (AA) | styles.css:222-229 + 8 plantillas; spinners; shell.component.html:52-57 | Errores y estados de carga no anunciados |
| W-08 | Alta | 4.1.2 (A), 1.4.1 (A) | dish-list.component.html:45-47; dish-list.component.css:27-58 | Interruptor "Disponible" sin nombre, rol ni estado |
| W-09 | Alta | 1.4.10 (AA), 1.4.4 (AA) | shell.component.css:265-278,487-491; dish-form.component.css:24-28; ningún `@media` | Sin reflow a 320 px ni diseño responsive |
| W-10 | Alta | 2.4.2 (A) | index.html:8; app/app.routes.ts | Mismo `<title>` en todas las rutas |
| W-11 | Alta | 2.4.1 (A), 2.4.3 (A) | shell.component.html:1-84; shell.component.ts | Sin enlace "saltar al contenido" ni gestión de foco al navegar |
| W-12 | Alta | 4.1.2 (A), 1.3.1 (A) | shell.component.html:20,27-46 | Acordeón de restaurantes sin `aria-expanded` ni `aria-current` |
| W-13 | Alta | 1.3.1 (A), 2.4.6 (AA) | dish-form.component.html:7,51 | Título y subtítulo falsos (`div`), sin `<h1>`/`<h2>` |
| W-14 | Media | 1.4.11 (AA) | styles.css:129-131,145-151; dish-list.component.css:27-58 | Contraste de bordes de controles y del interruptor < 3:1 |
| W-15 | Media | 1.3.1 (A) | dish-list.html:21-29; ingredient-list.html:21-28; restaurant-list.html:21-30; employee-list.html:21-27 | Tablas sin `caption`, `th scope` y cabecera vacía |
| W-16 | Media | 1.4.3 (AA), 1.4.1 (A) | styles.css:100-103,222-229; ingredient-list.component.css:16-19; ingredient-list.component.html:35 | Rojo con < 4,5:1 y estado "sin stock" solo por color |
| W-17 | Media | 1.3.1 (A), 2.4.1 (A) | shell.component.html:2,8,16; not-found.component.ts:9-13 | Landmarks sin nombre; "Mis restaurantes" no es encabezado; 404 sin `<main>` |
| W-18 | Media | 2.5.8 (AA, WCAG 2.2) | dish-form.component.css:71-78; dish-list.component.css:27-30 | Objetivos de 16 px (quitar ingrediente) y 22 px de alto (interruptor) |
| W-19 | Baja | 3.3.4 (AA), 4.1.3 (AA) | dish-list.component.ts:34,38,51; ingredient-list.component.ts:34,38 | `confirm()`/`alert()` nativos |
| W-20 | Baja | 1.3.1 (A) | dashboard.component.html:8; restaurant-dashboard.component.html:2,8 | Salto de encabezado h1 a h3 |
| W-21 | Baja | 1.1.1 (A) | shell.component.html:4-5 | `alt="RestTek"` redundante con el texto contiguo |
| W-22 | Baja | 3.1.2 (AA) | shell.component.html:72; employee-form.component.html:41; employee-list.component.html:34 | Valores internos (`admin`, `cliente`...) mostrados sin traducir |
| W-23 | Baja | 2.3.3 (AAA, buena práctica) | styles.css:231-259; shell.component.css:375,417-426 | Animaciones sin `prefers-reduced-motion` |

## 3. Detalle

### W-01 - Etiquetas falsas y controles sin nombre en el formulario de platos (Crítica, 1.3.1 / 3.3.2 / 4.1.2, A)
- **Evidencia:** `dish-form.component.html:18,23,28,37,45` usan `<div class="fake-label">` en lugar de `<label>`. Los `input`/`select`/`textarea` de las líneas 19,24,29,38,46 no tienen `id`, `aria-label` ni `aria-labelledby`. El `select` de ingrediente (l.67) y la cantidad (l.73, solo `placeholder="Cant."`) tampoco tienen nombre. El resto de formularios (restaurante, ingrediente, empleado) sí usan `label for`.
- **Impacto:** un lector de pantalla anuncia "cuadro de edición" sin nombre; los usuarios de voz no pueden indicar el campo y el clic en el texto no da foco al campo.
- **Recomendación:** usar `<label for="...">` con `id` único en cada control, como en `restaurant-form.component.html:18-19`. Para el selector y la cantidad de ingredientes, añadir `<label>` (puede ser visualmente oculto) o `aria-label`. Eliminar la clase `.fake-label` (dish-form.component.css:122).

### W-02 - Elementos no interactivos usados como botones; el formulario no es un `<form>` (Crítica, 2.1.1 / 4.1.2, A)
- **Evidencia:** `dish-form.component.html:58` (`div.chip-remove (click)`), `:74` (`div.btn (click)="addIngredient()"`), `:81` (`div.btn [routerLink]` "Cancelar"), `:82` (`div.btn (click)="onSubmit()"` "Guardar"). No tienen `tabindex`, `role` ni manejador de teclado. El contenedor (l.15) es un `div`, no un `<form>`, así que Enter no envía. El botón Guardar tampoco se deshabilita mientras `loading()`, lo que permite dobles envíos.
- **Impacto:** un usuario de teclado o de tecnología de apoyo no puede guardar, cancelar ni gestionar ingredientes.
- **Recomendación:** envolver en `<form (ngSubmit)="onSubmit()">`, y usar `<button type="submit" [disabled]="loading()">`, `<button type="button" (click)="addIngredient()" aria-label="Añadir ingrediente">`, `<button type="button" aria-label="Quitar {{nombre}}">` y `<a routerLink class="btn btn-secondary">` para Cancelar (como en `restaurant-form.component.html:54`).

### W-03 - Botones y enlaces solo con icono sin nombre accesible (Crítica, 4.1.2 / 2.4.4 / 1.1.1, A)
- **Evidencia:**
  - Cerrar sesión: `shell.component.html:75-77` (`button.btn-logout` solo con `lucide-icon`).
  - Toggle de disponibilidad: `dish-list.component.html:45` (ver W-08).
  - Editar y eliminar plato: `dish-list.component.html:51-53` y `:54-56`; ingrediente: `ingredient-list.component.html:42-44` y `:45-47`.
  - Volver: `a.back-link` con solo `chevron-left` en `dish-form.component.html:4`, `restaurant-form.component.html:4`, `ingredient-form.component.html:4`, `employee-form.component.html:4`.
  - "Editar" de `restaurant-list.component.html:49-52` tiene texto, pero idéntico en todas las filas (2.4.4/2.5.3: no identifica el restaurante).
- **Impacto:** el lector anuncia solo "botón" o "enlace", sin función. Un usuario no puede distinguir "eliminar" de "editar".
- **Recomendación:** añadir `aria-label` descriptivo e individualizado, p. ej. `aria-label="Eliminar plato {{ d.name }}"`, `aria-label="Cerrar sesión"`, `aria-label="Volver a la lista de platos"`. Marcar los iconos como decorativos con `aria-hidden="true"` (comprobar que `lucide-icon` lo emite; si no, ponerlo explícitamente). Añadir `type="button"` a los `<button>` fuera de formularios.

### W-04 - Indicador de foco eliminado o insuficiente (Alta, 2.4.7 AA; 1.4.11 AA)
- **Evidencia:** `styles.css:54-60` aplica `outline: none` a todo `button`. Ni `.btn`, `.nav-item`, `.btn-logout`, `.toggle-btn` ni `.restaurant-toggle` definen `:focus-visible`. `styles.css:135-139` quita el `outline` de `.form-control:focus` y deja solo `border-color` (#4ade80, 9,07:1 respecto al fondo, que sí sería válido) y un halo `rgba(74,222,128,.15)` que apenas se percibe, sin cambio de grosor.
- **Impacto:** el usuario de teclado no ve dónde está en botones, el menú lateral y el interruptor. En enlaces se mantiene el outline del navegador (sin estilo propio).
- **Recomendación:** eliminar `outline: none` de `button` y definir un `:focus-visible` global, p. ej. `outline: 2px solid var(--green-light); outline-offset: 2px;` (contraste >= 3:1 con los fondos, ver ratios abajo). Mantener un borde/outline de 2 px también en `.form-control:focus-visible`.

### W-05 - Contraste insuficiente de texto muted (Alta, 1.4.3 AA)
Ratios calculados de `--text-muted` #5c6378 (requisito 4,5:1 para texto normal):

| Fondo | Ratio |
|---|---|
| `--bg-primary` #0c0e14 | 3,23 |
| `--bg-secondary` #141720 | 2,99 |
| `--bg-card` #1a1e2b | 2,78 |
| `--bg-input` #1e2231 (placeholder) | 2,64 |
| `--bg-hover` #222839 | 2,45 |

- **Evidencia:** placeholders (`styles.css:141-143`); cabeceras de tabla `th` 12 px (`styles.css:175-184`); `.nav-section-label` 10 px (`shell.component.css:338-345`); `.nav-loading/.nav-empty` 12 px (`:402-407`); `.nav-add` (`:409-415`); `.user-role` 11 px (`:468-472`); `.subtitle` (`dashboard.component.css:33-37`, `restaurant-dashboard.component.css`); `.dish-desc` (`dish-list.component.css:11`); `.empty-state` (`styles.css:212-216`); `.dash-card p`. Además `--text-secondary` #8b92a8 sí cumple (4,74 a 5,36:1).
- **Recomendación:** subir `--text-muted` a >= 4,5:1 sobre `--bg-card` y `--bg-hover` (aprox. #8b92a8 o más claro; verificar con herramienta). No usar placeholder como única instrucción. Evitar 10-11 px.

### W-06 - Sin validación de formularios ni errores asociados (Alta, 3.3.1 A / 3.3.3 AA / 3.3.2 A)
- **Evidencia:** los cuatro formularios usan `required` nativo, pero Angular añade `novalidate` a `<form>`, por lo que no hay mensajes del navegador. Ninguna plantilla muestra errores por campo ni usa `aria-invalid`, `aria-describedby` o `aria-required`. El único error es un banner genérico por API (`restaurant-form.component.html:11-13`, `ingredient-form.component.html:11-13`, `employee-form.component.html:11-13`, `dish-form.component.html:11-13`) que aparece sobre el formulario y no recibe foco. Los campos sin `required` marcado (`logoUrl`, `description`) indican "(opcional)" solo en el texto de la etiqueta (correcto); el resto no indica obligatoriedad al usuario salvo por el atributo. El formato esperado de teléfono/URL no se explica.
- **Impacto:** el usuario no sabe qué campo falló ni cómo corregirlo.
- **Recomendación:** validar con Angular forms; al enviar con errores, impedir el envío, mostrar un mensaje bajo cada campo con `id`, enlazarlo con `aria-describedby`, marcar `aria-invalid="true"` y mover el foco al primer campo inválido o a un resumen de errores (`role="alert"`). Añadir `aria-required="true"` o indicador "(obligatorio)".

### W-07 - Mensajes de estado y error no anunciados (Alta, 4.1.3 AA)
- **Evidencia:** `.alert-error` (`styles.css:222-229`) se usa sin `role="alert"` en `restaurant-list:13`, `dish-list:13`, `ingredient-list:13`, `employee-list:13`, los cuatro formularios (l.11-13) y en el login de web-shared (`login.component.html:10`). `div.spinner` (`dish-list:11`, `restaurant-list:11`, `ingredient-list:11`, `employee-list:11`) no tiene texto ni `role="status"`. `shell.component.html:53` ("Cargando...") y `:56` ("Sin restaurantes") no están en una región `aria-live`. El texto "Guardando..." del botón cambia sin anuncio. Los resultados de eliminar/cambiar disponibilidad solo se notifican por `alert()` (ver W-19) o no se notifican.
- **Recomendación:** `role="alert"` en `.alert-error`; `role="status"` con texto visualmente oculto "Cargando..." en el spinner; región `aria-live="polite"` para estados de la navegación y confirmaciones de acciones; `aria-busy` en el contenedor durante la carga.

### W-08 - Interruptor "Disponible" sin rol, nombre ni estado (Alta, 4.1.2 A; 1.4.1 A)
- **Evidencia:** `dish-list.component.html:45-47`: `<button class="toggle-btn" [class.active]="d.available">` con un `span` interior. El estado solo se refleja con una clase CSS (posición del círculo y color verde, `dish-list.component.css:27-58`).
- **Impacto:** el lector anuncia "botón" sin nombre ni estado; el usuario con daltonismo depende del color y la posición.
- **Recomendación:** `role="switch" [attr.aria-checked]="d.available" [attr.aria-label]="'Disponible: ' + d.name"` (o `aria-pressed`); añadir un texto de estado (Sí/No) visible u oculto, y un borde/contraste suficiente (ver W-14, W-18).

### W-09 - Sin reflow ni diseño responsive (Alta, 1.4.10 AA; 1.4.4 AA)
- **Evidencia:** no existe ningún `@media` en `web-admin/src` ni en `web-shared`. `.shell { display:flex; height:100vh }` y `.sidebar { width:260px; min-width:260px }` (`shell.component.css:265-278`) ocupan 260 px fijos; en un viewport de 320 CSS px (o 1280 px con zoom 400%) queda un `main` de ~60 px menos padding `28px 32px` (`:487-491`). `.form-grid` fija 2 columnas (`dish-form.component.css:24-28`, `restaurant-form.component.css`, etc.); `.add-ingredient-row` es una fila flex (`dish-form.component.css:85-89`). Las tablas tienen `overflow-x:auto` (`styles.css:166-168`, aceptable para datos tabulares). La fuente base es 14 px fijo (`styles.css:39`) y hay textos de 10-12 px.
- **Impacto:** a 400% de zoom hay scroll bidimensional y contenido inaccesible.
- **Recomendación:** `@media (max-width: 768px)` que convierta la barra lateral en menú colapsable/superior, `.form-grid` a una columna, `.shell` con `min-height` en lugar de `height:100vh`, y tamaños en `rem`.

### W-10 - Título de página no cambia entre rutas (Alta, 2.4.2 A)
- **Evidencia:** `index.html:8` fija `<title>RestTek</title>`; ninguna ruta de `app/app.routes.ts` ni de `*.routes.ts` define `title`, ni hay `TitleStrategy`/`Title` en `app.config.ts`.
- **Recomendación:** añadir `title: 'Platos - RestTek'` etc. en cada ruta (o `TitleStrategy`); en rutas con parámetro, `ResolveFn<string>` con el nombre del restaurante. Incluir también `login` y `**` (404).

### W-11 - Sin "saltar al contenido" y sin gestión del foco al navegar (Alta, 2.4.1 A / 2.4.3 A)
- **Evidencia:** `shell.component.html:1-84`: la barra lateral (marca, navegación, pie con botón de logout) precede a `<main>` (l.81) sin un enlace de salto; `<main>` no tiene `id`/`tabindex="-1"`. `shell.component.ts:29-31` solo sincroniza el acordeón en `NavigationEnd`; no mueve el foco ni anuncia la nueva vista. Al borrar un elemento desde la tabla, el foco se pierde.
- **Recomendación:** primer elemento del shell `<a class="skip-link" href="#contenido">Saltar al contenido</a>` y `<main id="contenido" tabindex="-1">`; en `NavigationEnd` enfocar el `h1` de la nueva página (o `main`) y/o anunciar el título en una región `aria-live`. Tras eliminar, enfocar la tabla o el encabezado.

### W-12 - Acordeón de navegación sin estado ni página actual (Alta, 4.1.2 A / 1.3.1 A)
- **Evidencia:** `shell.component.html:20`: `button.restaurant-toggle` controla la subnavegación (l.25-47) sin `aria-expanded` ni `aria-controls`; el chevron (l.23) solo gira por CSS (`shell.component.css:359-367`). Los enlaces con `routerLinkActive="active"` (l.10,27-46) no declaran `aria-current`. `a.nav-item` del botón activo se distingue solo por color.
- **Recomendación:** `[attr.aria-expanded]="expandedRestaurantId() === r.id"` y `aria-controls`; usar `ariaCurrentWhenActive="page"` en `routerLinkActive`; añadir un icono/negrita no basado solo en color (ya hay `font-weight:500` en `.active`, bien).

### W-13 - Títulos de página falsos en el formulario de platos (Alta, 1.3.1 A / 2.4.6 AA)
- **Evidencia:** `dish-form.component.html:7` `<div class="fake-title">{{ pageTitle }}</div>` (los otros formularios usan `<h1>`); `:51` `<div class="fake-subtitle">Ingredientes del plato</div>` en lugar de `<h2>` (el CSS `.ingredients-section h3` de `dish-form.component.css:45` nunca aplica).
- **Recomendación:** `<h1>` para el título y `<h2>` (o `<fieldset><legend>`) para la sección de ingredientes; eliminar `.fake-*`.

### W-14 - Contraste de componentes de interfaz < 3:1 (Media, 1.4.11 AA)
- **Evidencia (ratios calculados):** borde `--border-color` #2a2f42 sobre `--bg-card` = 1,25:1 y sobre `--bg-primary` = 1,45:1; el campo `--bg-input` #1e2231 sobre la tarjeta es ~1,05:1 (`styles.css:126-133`). Por tanto los límites de `input/select/textarea` no se distinguen. Interruptor apagado: fondo `--bg-hover` sobre tarjeta = 1,13:1, borde 1,25:1, punto `--text-muted` sobre su fondo = 2,45:1 (`dish-list.component.css:27-58`). El interruptor encendido (#22c55e sobre tarjeta = 7,29:1) sí cumple, pero el punto blanco sobre verde es 2,28:1 (el verde, no el punto, es lo que lo identifica). Chevron del `select` #8b92a8 sobre input = 5,10:1 (correcto). Chip de ingrediente: borde 1,25:1 (informativo).
- **Recomendación:** borde de controles >= 3:1 respecto al fondo adyacente (p. ej. #6b7390 o superior); interruptor apagado con borde/punto >= 3:1.

### W-15 - Tablas sin caption, scope ni cabecera de acciones (Media, 1.3.1 A)
- **Evidencia:** `th` sin `scope` en las 4 tablas; ninguna `<caption>` ni `aria-label`; columna final con `<th></th>` vacío en `dish-list.component.html:28`, `ingredient-list.component.html:27`, `restaurant-list.component.html:29`. La primera celda de cada fila es `td`, no `th scope="row"`.
- **Recomendación:** `<caption class="sr-only">Listado de platos</caption>`, `scope="col"` en las cabeceras, `<th scope="col"><span class="sr-only">Acciones</span></th>`, y `th scope="row"` para el nombre. Crear la utilidad `.sr-only`.

### W-16 - Rojo con contraste bajo y estado solo por color (Media, 1.4.3 AA / 1.4.1 A)
- **Evidencia:** `--red` #ef4444: 4,41:1 sobre `--bg-card` (texto `.stock-zero`, `ingredient-list.component.css:16-19`) y 4,48:1 sobre el fondo del `.alert-error` (`styles.css:222-229`, 13-14 px, no es texto grande). `.btn-danger` blanco sobre #ef4444 = 3,76:1 (`styles.css:100-103`; hoy solo contiene iconos, que requieren 3:1, pero cualquier texto fallaría). `ingredient-list.component.html:35`: "sin stock" se diferencia solo por color rojo/verde (`stock-zero`/`stock-ok`), sin texto ni icono. El `.alert-error` no tiene icono ni prefijo textual ("Error:").
- **Recomendación:** usar un rojo más claro para texto (p. ej. #f87171, >= 4,5:1) o texto oscuro con icono; añadir "Sin stock" / icono de aviso; prefijo "Error:" o icono en las alertas.

### W-17 - Landmarks y estructura (Media, 1.3.1 A / 2.4.1 A)
- **Evidencia:** `shell.component.html:2` `<aside class="sidebar">` contiene la navegación principal y el pie de usuario; `:8` `<nav>` sin `aria-label`; `:16` "Mis restaurantes" es un `div.nav-section-label`, no un encabezado ni `aria-labelledby`; `:3` la marca es un `div`. La página 404 (`not-found.component.ts:9-13`) y el login (web-shared) quedan fuera del shell, sin `<main>`.
- **Recomendación:** `<nav aria-label="Principal">`, `aria-labelledby` con el texto de sección, `<header>` para la marca (o `role="banner"`), y envolver 404 y login en `<main>`.

### W-18 - Tamaño de objetivo (Media, 2.5.8 AA - WCAG 2.2)
- **Evidencia:** `.chip-remove` = icono 12 px + `padding:2px` = 16x16 px (`dish-form.component.css:71-78`, `dish-form.component.html:59`); `.toggle-btn` 40x22 px (`dish-list.component.css:27-30`), alto < 24 px. `.btn-sm` con icono (14 px + padding 6 px + borde) ~ 28 px y `.btn-logout`/`.back-link` ~ 26-28 px: cumplen el mínimo de 24x24.
- **Recomendación:** al menos 24x24 CSS px (mejor 32+) con `min-width/min-height` o padding.

### W-19 - `confirm()` y `alert()` nativos (Baja, 3.3.4 AA / 4.1.3 AA)
- **Evidencia:** `dish-list.component.ts:34,38,51`, `ingredient-list.component.ts:34,38`. Los diálogos nativos son accesibles en lo básico, pero rompen el flujo visual de la app, no identifican el elemento afectado y no aportan mensajes persistentes. No hay modales propios en web-admin (por tanto no hay trampas de foco que auditar).
- **Recomendación:** si se sustituyen por un modal propio, usar `role="dialog"`/`alertdialog`, `aria-modal`, foco inicial, trampa de foco, Escape y devolución de foco al disparador; y mostrar los errores en una región `aria-live`.

### W-20 - Salto de encabezados (Baja, 1.3.1 A)
- **Evidencia:** `dashboard.component.html:2,8` y `restaurant-dashboard.component.html:2,8`: `<h1>` seguido de `<h3>` dentro de los enlaces-tarjeta, sin `<h2>`. Además el `h1` de `dashboard.component.css:28-31` y de otros componentes tiene tamaños distintos al `h1` global de `styles.css:160`.
- **Recomendación:** usar `<h2>` en las tarjetas (o un `<h2 class="sr-only">`). Cada enlace-tarjeta mezcla icono + `h3` + `p` dentro de `<a>`: es válido, pero debe tener un nombre accesible claro (ya lo tiene por el texto).

### W-21 - Texto alternativo redundante del logo (Baja, 1.1.1 A)
- **Evidencia:** `shell.component.html:4-5`: `<img alt="RestTek">` junto a `<span>RestTek</span>`; se anuncia "RestTek RestTek". Los logos de `restaurant-list.component.html:38` (`alt=""`) son correctos por ser decorativos junto al nombre.
- **Recomendación:** `alt=""` en la imagen del shell.

### W-22 - Valores internos sin traducir (Baja, 3.1.2 AA)
- **Evidencia:** `shell.component.html:72` muestra `authStore.user()?.role` (`admin`, ...); `employee-form.component.html:41` `{{ role }}` y `employee-list.component.html:34` `{{ e.role }}`; `ingredient-form.component.html:26` `{{ u }}` (unidades). Con `lang="es"` se leen con fonética española.
- **Recomendación:** mapear a etiquetas en español (como `getCategoryLabel` en platos) o marcar `lang="en"` si se mantiene el término.

### W-23 - Animaciones sin `prefers-reduced-motion` (Baja, buena práctica; 2.3.3 es AAA)
- **Evidencia:** `styles.css:231-259` (spinner infinito, `fadeIn`), `shell.component.css:375,417-426` (`slideDown`), `dashboard.component.css:55-59` (`translateY` al hover). Ninguna es parpadeante > 3 destellos (2.3.1 cumple).
- **Recomendación:** `@media (prefers-reduced-motion: reduce) { *, *::before, *::after { animation: none !important; transition: none !important; } }`.

## 4. Checklist para dar por conforme WCAG 2.1/2.2 AA

Estructura y semántica
- [ ] Todos los controles de formulario tienen `<label for>`/`id` o nombre accesible (W-01).
- [ ] Ningún `div`/`span` con `(click)`; todo es `<button>`, `<a>` o tiene rol + teclado (W-02).
- [ ] El formulario de platos es un `<form>` con `submit`, y el botón se deshabilita mientras se guarda (W-02).
- [ ] Todo botón/enlace con icono tiene `aria-label` único y los iconos son `aria-hidden` (W-03).
- [ ] Cada página tiene un `<h1>`, jerarquía de encabezados sin saltos, y no hay `.fake-*` (W-13, W-20).
- [ ] Landmarks con nombre (`nav`, `main`, `header`), 404 y login con `<main>` (W-17).
- [ ] Tablas con `caption`, `th scope`, cabecera de acciones oculta visualmente (W-15).
- [ ] Interruptor con `role="switch"`, `aria-checked`, nombre y estado textual (W-08).
- [ ] Acordeón con `aria-expanded`/`aria-controls` y `aria-current` en enlace activo (W-12).

Navegación, foco y teclado
- [ ] Indicador de foco visible (>= 3:1) en todos los elementos interactivos; sin `outline:none` global (W-04).
- [ ] Enlace "Saltar al contenido" y foco gestionado al cambiar de ruta/eliminar (W-11).
- [ ] `<title>` único y descriptivo por ruta (W-10).
- [ ] Todas las funciones se completan solo con teclado y sin trampas de foco.

Formularios y mensajes
- [ ] Validación con mensajes por campo, `aria-invalid`, `aria-describedby`, foco al primer error (W-06).
- [ ] Errores con `role="alert"`; carga/guardado con `role="status"`/`aria-live` (W-07).
- [ ] Confirmaciones y errores de borrado accesibles (W-19).

Visual
- [ ] Texto >= 4,5:1 (muted, placeholders, th, rojos) (W-05, W-16).
- [ ] Componentes de UI (bordes de controles, interruptor) >= 3:1 (W-14).
- [ ] Ninguna información solo por color (stock, interruptor) (W-08, W-16).
- [ ] Reflow sin scroll bidimensional a 320 px; zoom 200-400% usable; tamaños en `rem` (W-09).
- [ ] Objetivos táctiles >= 24x24 px (W-18).
- [ ] Idioma correcto en valores mostrados (W-22); alt sin redundancias (W-21).
- [ ] `prefers-reduced-motion` respetado (W-23).

Verificación final
- [ ] Revisar con axe/Lighthouse, navegación solo teclado, lector de pantalla (NVDA/VoiceOver) y zoom 400%.
- [ ] Repetir la auditoría sobre `LoginComponent` de `web-shared` (afecta a web-admin).
