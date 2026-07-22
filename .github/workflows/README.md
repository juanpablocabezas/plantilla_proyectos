# Workflows de CI/CD

Esta carpeta contiene los workflows de [GitHub Actions](https://docs.github.com/actions)
del proyecto.

## Workflows activos (agnósticos del stack)

Funcionan tal cual, sin importar el lenguaje del proyecto — no los borres al instanciar:

- [`quality.yml`](quality.yml) — calidad de la documentación: formato Markdown
  (Prettier), enlaces internos, placeholders y la suite de pruebas de los scripts del
  repo (ver [`../scripts/`](../scripts)).
- [`secret-scan.yml`](secret-scan.yml) — escaneo de secretos con
  [gitleaks](https://github.com/gitleaks/gitleaks) sobre el historial.
- [`labeler.yml`](labeler.yml) — auto-etiquetado de PRs según los archivos
  modificados, usando las reglas de [`../labeler.yml`](../labeler.yml).

## Exclusivo del repo-plantilla

- [`template-parity.yml`](template-parity.yml) — compara la estructura con la variante
  hermana en el otro idioma. Tiene un guard por nombre de repositorio para no ejecutarse
  en proyectos instanciados; aun así, bórralo al instanciar la plantilla.

## Pipeline de CI

- [`ci.yml`](ci.yml) — pipeline de CI neutro (lint → test → build), ya **activo**.
  Sus pasos son `echo` de marcador: reemplázalos por tus comandos reales
  (`[COMANDO_LINT]`, `[COMANDO_TEST]`, `[COMANDO_BUILD]`) al adaptarlo a tu stack.

## Workflows recomendados

| Workflow                    | Propósito                                   |
| --------------------------- | ------------------------------------------- |
| `dependabot-auto-merge.yml` | Auto-merge de PRs de Dependabot (parches).  |
| `deploy.yml`                | Despliegue (depende de tu infraestructura). |

## Secrets

Define en **Settings → Secrets and variables → Actions** los secretos que
necesiten tus workflows (claves de deploy, tokens, etc.). Ver
[`../../docs/conventions/secrets.md`](../../docs/conventions/secrets.md).
