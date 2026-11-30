# <Título del plan>

| Campo | Valor |
|---|---|
| **Tipo** | feature / bug |
| **Issue** | #<num> (o "sin issue") |
| **Fecha** | YYYY-MM-DD |
| **Paquetes afectados** | api / web-admin / web-empleados / web-clientes / web-shared |
| **Estado** | Borrador |

## 1. Objetivo

<Una o dos frases: qué se quiere conseguir y por qué. Para un bug: qué falla y cuál debe ser el comportamiento correcto.>

## 2. Alcance

### Incluido

- <Qué entra en este plan>

### Fuera de alcance

- <Qué NO se hace en este plan>

## 3. Contexto

<Lo necesario para entender el cambio sin releer todo el código:>

- **Estado actual:** <cómo funciona hoy, con rutas de archivo reales>
- **Causa raíz** (solo bugs): <por qué ocurre>
- **Módulos y estilo implicados:** <hexagonal / por capas / features de Angular, y archivos clave>
- **Referencias:** <docs, issues, tests existentes parecidos>

## 4. Tareas

> Cada tarea: 5-10 minutos como máximo. TDD: primero el test (rojo), luego el código mínimo (verde), luego refactor. Al terminar cada tarea el proyecto compila y los tests pasan.

### Tarea 1: <Título corto>

**Estado:** ⬜ Pendiente

**Archivos:** `ruta/al/archivo.ts`, `ruta/al/archivo.test.ts`

**1. Test (rojo)**

```ts
// código del test
```

Ejecutar: `<comando>` → debe **fallar** con `<motivo esperado>`.

**2. Código (verde)**

```ts
// código mínimo para que el test pase
```

Ejecutar: `<comando>` → debe **pasar**.

**3. Refactor:** <qué limpiar, o "nada">

---

### Tarea 2: <Título corto>

<Misma estructura que la Tarea 1>

<!-- Añade tantas tareas como hagan falta -->

## 5. Criterios de aceptación

- [ ] <Criterio verificable 1>
- [ ] <Criterio verificable 2>
- [ ] Todos los tests pasan (`npm test`)
- [ ] <Verificación manual o comando, si aplica>

## 6. Decisiones tomadas y dudas abiertas

### Decisiones tomadas por el modelo

| # | Decisión | Motivo | Alternativa descartada |
|---|---|---|---|
| D1 | <qué se decidió> | <por qué> | <qué otra opción había> |

### Dudas abiertas (para el usuario)

| # | Pregunta | Propuesta por defecto | Tareas afectadas |
|---|---|---|---|
| Q1 | <pregunta concreta> | <qué haré si no se responde> | <Tarea N> |
