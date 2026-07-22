# Cómo usar esta plantilla

Esta guía explica cómo convertir esta plantilla en la documentación real de tu proyecto. Una vez instanciada, **puedes borrar este archivo** (`TEMPLATE-USAGE.md`).

## Checklist de instanciación

Un vistazo rápido a lo que hay que hacer. Cada punto se detalla en las secciones de abajo.

- [ ] Reemplazar todos los `[PLACEHOLDERS]` (§3). El CI lo verifica con `check-placeholders.sh`.
- [ ] Formatear los Markdown al terminar de rellenar: `bash .github/scripts/format-markdown.sh` (§3).
- [ ] Rellenar los `[COMANDO_*]` del `ci.yml` con los comandos reales de tu stack.
- [ ] Proteger `main` (y `develop`) en GitHub (§2). `CONTRIBUTING.md` da la política por
      hecha, pero GitHub no la aplica hasta que la configures.
- [ ] Activar los git hooks: `git config core.hooksPath .githooks` (ver `.githooks/README.md`).
- [ ] Activar la plantilla de commit: `git config commit.template .gitmessage` (ver `CONTRIBUTING.md`).
- [ ] _(Opcional)_ Instalar `pre-commit`: `pip install pre-commit && pre-commit install && pre-commit install --hook-type commit-msg`.
- [ ] Borrar los documentos y secciones que no apliquen a tu proyecto (§5, §7).
- [ ] Borrar este archivo (`TEMPLATE-USAGE.md`).

## 1. Qué es y qué no es

- **Es** una base de documentación lista para iniciar cualquier proyecto: estructura de carpetas, archivos de gobernanza y esqueletos de documentos con placeholders.
- **No es** un boilerplate de código ni está atado a un stack concreto. No incluye dependencias ni configuración de un lenguaje específico — eso lo aporta tu proyecto.
- Esta variante es **sin IA**. Si quieres la versión con tooling de IA/agentes, mira §9.

## 2. Instanciar la plantilla

**Opción A — GitHub (recomendada):** pulsa **"Use this template" → Create a new repository**. GitHub copia el contenido sin el historial de commits.

**Opción B — Clonar y reiniciar el historial:**

```bash
git clone [URL_DE_ESTA_PLANTILLA] mi-proyecto
cd mi-proyecto
rm -rf .git
git init
```

### Proteger las ramas en GitHub

Este es el paso que más se olvida, y el único cuya ausencia no avisa: el CI sigue en
verde mientras la regla no existe.

`CONTRIBUTING.md` afirma que `main` y `develop` no aceptan push directo. Eso es una
**política, no un mecanismo** — un repo recién creado no protege nada. Los hooks de
[`.githooks/`](.githooks/README.md) tampoco alcanzan: son opcionales y locales, así
que solo cubren a quien los activó en su clon.

En **Settings → Branches → Add branch ruleset**, sobre `main` (y `develop` si la usas):

- Requerir un Pull Request antes del merge.
- Requerir que pasen los checks: `Formato Markdown`, `Enlaces internos`,
  `Placeholders`, `Pruebas de scripts` y `Gitleaks`.
- Bloquear los force push.

O desde la terminal con [`gh`](https://cli.github.com/) (requiere permiso de admin):

```bash
gh api -X PUT "repos/OWNER/REPO/branches/main/protection" --input - <<'JSON'
{
  "required_status_checks": {
    "strict": true,
    "contexts": ["Formato Markdown", "Enlaces internos", "Placeholders", "Pruebas de scripts", "Gitleaks"]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": { "required_approving_review_count": 0 },
  "restrictions": null
}
JSON
```

> `required_approving_review_count: 0` exige el PR pero no una aprobación externa —
> lo correcto si mantienes el proyecto en solitario, porque GitHub no te deja aprobar
> tus propios PRs y te bloquearías. Súbelo a `1` en cuanto seas más de uno.

### Adoptarla en un proyecto existente

"Use this template" solo funciona para repositorios nuevos. Para llevar esta estructura
a un proyecto que ya iniciaste, copia solo lo que necesites — sin tocar tu código ni tu
historial:

```bash
# Desde la raíz de tu proyecto, en una rama nueva
git checkout -b chore/adopt-doc-template

# Descargar la plantilla sin su historial
npx degit juanpablocabezas/plantilla_proyectos .tpl

# Traer la documentación y las plantillas de GitHub (copia selectiva)
cp -R .tpl/docs .
cp -R .tpl/.github .
cp .tpl/TEMPLATE-USAGE.md .
rm -rf .tpl
```

- **No sobrescribas** tu `README.md`, `LICENSE` ni `.gitignore` — fusiónalos a mano.
- Rellena los `docs/` con lo que ya sabes de tu proyecto en vez de dejar placeholders.
- Commitea en la rama, abre un PR y luego borra `TEMPLATE-USAGE.md`.

## 3. Reemplazar los placeholders

Todos los placeholders usan el formato `[CORCHETES_EN_MAYÚSCULAS]`. Encuéntralos con:

```bash
grep -rno '\[[A-ZÁÉÍÓÚÑ0-9_/]\+\]' --include='*.md' --include='*.yml' --include='*.yaml' --include='.env.example' --include='LICENSE' .
```

> Dos sitios fáciles de pasar por alto, ambos cubiertos por el comando de arriba:
> el `LICENSE` — su línea de copyright (`[AÑO]`, `[AUTOR]`) es el único placeholder
> con consecuencias legales y el archivo no tiene extensión — y los `.yml` de
> `.github/`, que GitHub lee de verdad y no son solo documentación.

**No apliques un reemplazo global sobre `.github/scripts/`.** Las pruebas de esa
carpeta usan placeholders de mentira como datos de prueba; reescribirlos las deja
sin nada que detectar. Rellena documentación y configuración, no los verificadores.

### Formatea al terminar

Rellenar los placeholders cambia el ancho de las celdas y **desalinea las tablas
Markdown**. Prettier lo considera un error de formato, así que el job `Formato
Markdown` del CI falla en la primera corrida del proyecto recién instanciado. En un
ensayo real de instanciación fueron 13 de 42 archivos.

Se arregla con el formateador que ya viene incluido:

```bash
bash .github/scripts/format-markdown.sh
```

Córrelo **después** de rellenar y antes del primer commit.

> **Requiere Node.js.** El script no instala Prettier: lo invoca con `npx`. Es la
> única dependencia externa de la plantilla, y es solo para formatear documentación
> — no ata tu proyecto a Node ni aparece en tu stack. Si trabajas en Python, Go o
> Ruby, igual necesitas Node instalado para este paso y para el hook equivalente de
> `.pre-commit-config.yaml`. Sin él, el script aborta con un mensaje claro y sale
> con código 1; el job `Formato Markdown` del CI no se ve afectado, porque el runner
> de GitHub ya trae Node.

### Catálogo de placeholders

| Placeholder                                                                                                            | Significado                                             |
| ---------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| `[NOMBRE_DEL_PROYECTO]`                                                                                                | Nombre del proyecto                                     |
| `[NOMBRE_EMPRESA]`                                                                                                     | Nombre de la empresa u organización                     |
| `[AUTOR]`                                                                                                              | Nombre del autor o mantenedor principal                 |
| `[USUARIO_GITHUB]`                                                                                                     | Usuario u organización de GitHub                        |
| `[URL_REPOSITORIO]`                                                                                                    | URL del repositorio                                     |
| `[AÑO]`                                                                                                                | Año del copyright en la licencia                        |
| `[VERSION]`                                                                                                            | Versión (de una dependencia o del proyecto)             |
| `[FECHA]`                                                                                                              | Fecha (formato `YYYY-MM-DD`)                            |
| `[EMAIL_SOPORTE]`                                                                                                      | Correo de contacto/soporte                              |
| `[EMAIL_SEGURIDAD]`                                                                                                    | Correo para reportar vulnerabilidades                   |
| `[RUNTIME]`                                                                                                            | Lenguaje/runtime (Node.js, Python, Ruby…)               |
| `[GESTOR_DE_PAQUETES]`                                                                                                 | npm, pnpm, bundler, pip…                                |
| `[BASE_DE_DATOS]`                                                                                                      | PostgreSQL, MySQL, MongoDB…                             |
| `[PUERTO]`                                                                                                             | Puerto local de desarrollo                              |
| `[COMANDO_*]`                                                                                                          | Comandos del proyecto (instalar, test, build, deploy…)  |
| `[URL_*]` (`[URL_DEV]`, `[URL_BASE_API]`…)                                                                             | URLs por ambiente y recursos web                        |
| `[SERVICIO/API]`, `[LINK_*]`, `[OTROS_*]`                                                                              | Recursos específicos de tu proyecto                     |
| `[HERRAMIENTA]`, `[HERRAMIENTA_*]`, `[OTRA_HERRAMIENTA]`                                                               | Herramientas del stack (build, test, e2e, migraciones…) |
| `[FRAMEWORK_*]`, `[ORM]`, `[LINTER]`, `[FORMATEADOR]`                                                                  | Piezas del stack por rol                                |
| `[TECNOLOGÍA]`, `[LIBRERÍA]`, `[LIBRERÍA_*]`, `[SOLUCIÓN]`, `[SOLUCIÓN_*]`, `[ORQUESTACIÓN]`                           | Más piezas del stack (estado, validación, estilos)      |
| `[MÓDULO_*]`, `[DECISIÓN_*]`, `[TÉRMINO_*]`                                                                            | Elementos numerados de los esqueletos de documentos     |
| `[CACHE]`, `[COLA]`, `[CONTENEDORES]`, `[CI_CD]`, `[MONITOREO]`, `[TTL]`, `[IMAGEN_BASE_DE_DATOS]`                     | Infraestructura y operaciones                           |
| `[RUTA_*]`                                                                                                             | Rutas de carpetas/archivos del proyecto                 |
| `[LAYOUT_*]`, `[LOCALE_*]`, `[AA/AAA]`                                                                                 | UI, i18n y nivel de accesibilidad objetivo              |
| `[ENTIDAD_*]`, `[COMPONENTE_*]`, `[SERVICIO_*]`, `[ROL_*]`                                                             | Modelo de dominio y arquitectura                        |
| `[SEGMENTO_*]`, `[PLAN_*]`, `[PRECIO]`, `[PORCENTAJE]`                                                                 | Modelo de negocio                                       |
| `[ELEGIDA]`, `[DESCARTADA]`, `[ALTERNATIVA]`                                                                           | Comparativas en decisiones (stack, diseño)              |
| `[TIPO]`, `[OTRO]`, `[EJEMPLO]`, `[COMANDO]`, `[NOMBRES]`, `[PROVEEDOR]`, `[RECURSO]`, `[RIESGO]`, `[OTRAS_VARIABLES]` | Descriptivos locales de cada documento                  |
| `[CÓDIGO]`, `[MENSAJE_DE_ERROR_COMÚN]`, `[LONGITUD_LÍNEA]`, `[DEFINIR_POLÍTICA_DE_SOPORTE]`                            | Más descriptivos locales                                |

> Mantén este catálogo actualizado: cualquier `[PLACEHOLDER]` nuevo que introduzcas debería
> aparecer aquí — el CI lo verifica con `.github/scripts/check-placeholders.sh`.

## 4. Orden recomendado de llenado

1. `README.md` — la portada del proyecto.
2. `docs/architecture/stack.md` — define el stack.
3. `docs/architecture/architecture.md` — vista de alto nivel.
4. `docs/architecture/database.md` — modelo de datos.
5. `docs/architecture/auth.md` — autenticación y autorización.
6. `docs/architecture/api.md` — contrato de API.
7. `docs/architecture/design.md` — diseño técnico / UI-UX.
8. `docs/product/business-model.md` — modelo de negocio.
9. `docs/product/roadmap.md` — roadmap.
10. `docs/decisions/` — crea un ADR cada vez que tomes una decisión relevante.

## 5. Inventario de archivos

| Archivo                       | Propósito                                 | ¿Obligatorio?        |
| ----------------------------- | ----------------------------------------- | -------------------- |
| `README.md`                   | Portada del proyecto                      | Sí                   |
| `CONTRIBUTING.md`             | Cómo contribuir y flujo Git               | Recomendado          |
| `CODE_OF_CONDUCT.md`          | Código de conducta                        | Recomendado          |
| `SECURITY.md`                 | Política de seguridad                     | Recomendado          |
| `CHANGELOG.md`                | Historial de cambios                      | Recomendado          |
| `LICENSE`                     | Licencia                                  | Sí                   |
| `.env.example`                | Contrato de variables de entorno          | Si hay configuración |
| `.gitignore`, `.editorconfig` | Higiene del repo                          | Recomendado          |
| `.gitattributes`              | Normaliza finales de línea (LF) entre SO  | Recomendado          |
| `.gitmessage`                 | Plantilla de mensaje de commit (Conv.)    | Opcional             |
| `.pre-commit-config.yaml`     | Hooks de calidad vía framework pre-commit | Opcional             |
| `.github/`                    | Plantillas de issues/PR, automatizaciones | Opcional             |
| `.github/workflows/`          | CI activo (calidad de docs, secretos)     | Recomendado          |
| `.github/scripts/`            | Scripts de verificación y sus pruebas     | Recomendado          |
| `docs/architecture/*`         | Documentación técnica                     | Según necesidad      |
| `docs/product/*`              | Negocio y roadmap                         | Según necesidad      |
| `docs/decisions/*`            | Registro de decisiones (ADR)              | Recomendado          |
| `docs/conventions/*`          | Convenciones de trabajo                   | Según necesidad      |

### Qué borrar si no aplica

- Convenciones de `docs/conventions/` que no uses (p. ej. `i18n.md` si no internacionalizas).
- Secciones del `README.md` que no apliquen (p. ej. la tabla de Deployment).
- Documentos de `docs/architecture/` que no correspondan (p. ej. `api.md` si no expones API).
- Los workflows de ejemplo en `.github/workflows/` si no usas GitHub Actions. Los
  workflows **activos** (`quality.yml`, `secret-scan.yml`, `labeler.yml`) funcionan en
  cualquier stack — consérvalos si usas GitHub Actions.

## 6. `architecture/X.md` vs `conventions/X.md`

Hay dos documentos sobre "base de datos" y dos sobre "autenticación", **a propósito**:

- `docs/architecture/database.md` describe **el modelo de datos de tu proyecto** (entidades, relaciones, ERD). Cambia con cada proyecto.
- `docs/conventions/database.md` describe **las reglas reusables** de cómo modelas datos (nomenclatura, índices, tipos). Es transversal.

La misma distinción aplica a `architecture/auth.md` (cómo funciona aquí) vs `conventions/authentication.md` (reglas de autenticación).

## 7. Adaptar por tipo de proyecto

Esta plantilla es **multiplataforma**: el núcleo (gobernanza, arquitectura, decisiones, producto y la mayoría de las convenciones) aplica igual a proyectos web, móviles y de escritorio. Lo que cambia es un puñado de documentos con sesgo web. Ajusta según tu caso:

### Web

- Funciona tal cual. Aprovecha `conventions/seo.md`, `conventions/views-and-layouts.md`, `conventions/transactional-emails.md` y `architecture/api.md`.

### Móvil (iOS / Android / multiplataforma)

- **Borra**: `conventions/seo.md`.
- **Reenfoca**: `conventions/views-and-layouts.md` → navegación y pantallas; `architecture/api.md` → consumo de API (tu app suele ser cliente); `conventions/deploy.md` → publicación en App Store / Play Store; la tabla de _Deployment_ del `README` → canales/tracks (beta, producción).
- **Crea** (con [`_template.md`](docs/conventions/_template.md)): release a stores (versionado, firma/code-signing, capturas y ASO), permisos del dispositivo, notificaciones push, modo offline.

### Escritorio (Electron / Tauri / nativo)

- **Borra**: `conventions/seo.md`.
- **Reenfoca**: `conventions/views-and-layouts.md` → ventanas y vistas; `conventions/deploy.md` → empaquetado e instaladores; la tabla de _Deployment_ del `README` → releases firmados.
- **Crea**: empaquetado por SO, _code signing_ y notarización, auto-update, telemetría / reporte de crashes.

> En todos los casos vale la regla general: **borra lo que no aplique** y crea convenciones nuevas con `docs/conventions/_template.md`. Hay una lista de convenciones opcionales sugeridas en [`docs/conventions/README.md`](docs/conventions/README.md).

## 8. Mantener la documentación viva

- Actualiza la línea **"Última actualización: [FECHA]"** al editar un documento.
- Cada decisión arquitectónica relevante se registra como un **ADR** en `docs/decisions/` (ver su [README](docs/decisions/README.md)).
- Mantén `CHANGELOG.md` al día siguiendo [Keep a Changelog](https://keepachangelog.com/es-ES/).
- Convenciones adicionales (pagos, webhooks, multi-tenancy, PWA, etc.) pueden añadirse usando [`docs/conventions/_template.md`](docs/conventions/_template.md).
- El CI vigila la salud de los docs (workflow [`quality.yml`](.github/workflows/quality.yml)):
  formato Markdown, enlaces internos y placeholders pendientes.

### Recibir mejoras de la plantilla

La plantilla sigue evolucionando después de que la instancias. Para poder traer esas
mejoras (nuevos scripts, hooks o workflows) a tu proyecto:

- Al instanciar, anota de qué commit de la plantilla partiste — p. ej. en un archivo
  `.template-origin` en la raíz con el repo, el commit y la fecha:

  ```text
  repo: https://github.com/juanpablocabezas/plantilla_proyectos
  commit: <hash de `git rev-parse HEAD` al instanciar>
  fecha: YYYY-MM-DD
  ```

- Cuando quieras sincronizar, descarga la plantilla actual sin su historial
  (`npx degit juanpablocabezas/plantilla_proyectos .tpl`), compara el tooling
  (`.github/scripts/`, `.github/workflows/`, `.githooks/`) con el tuyo y aplica a mano
  lo que convenga — sin tocar tu documentación ya rellenada. Borra `.tpl` al terminar.
- Sigue los releases/tags del repositorio de la plantilla para saber qué cambió.

## 9. Variantes de la plantilla

Esta plantilla es **deliberadamente sin IA**: se centra en documentación tangible y no incluye estructura ni archivos para flujos de trabajo con agentes.

Si tu proyecto necesita tooling de IA/agentes (especificaciones, instrucciones para agentes, etc.), existe una **variante con IA** en la familia original de la que deriva esta plantilla:

- 🇪🇸 Español con IA: <https://github.com/brayandiazc/project-starter-template-es-ai>
- 🇬🇧 Inglés con IA: <https://github.com/brayandiazc/project-starter-template-en-ai>

### Origen y variantes hermanas

Esta plantilla deriva de la familia original de [brayandiazc](https://github.com/brayandiazc):

- 🇪🇸 Español sin IA: este repositorio (`plantilla_proyectos`).
- 🇬🇧 Inglés sin IA: <https://github.com/brayandiazc/project-starter-template-en>
