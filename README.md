# fly-wordpress-template

Plantilla para desplegar **WordPress en Fly.io** con MySQL local (desarrollo), Aiven MySQL (producción opcional) y Cloudflare R2 para medios. Scripts en **Bash** y **PowerShell**, y CI/CD con **GitHub Actions**.

> Todas las variables usan **prefijo `_`** en `.env`. Los scripts leen `.env` y **actualizan** ese `.env` con resultados (host, claves, etc.).

---
## 0. Requisitos previos
0.1 Instala: Flyctl, Docker Desktop, Git, GitHub CLI (`gh`), Bash/WSL y/o PowerShell.  
0.2 Copia `.env.example` a `.env` y rellena:  
- Cloudflare: `_CF_ACCOUNT_ID`, `_CF_API_TOKEN` (permiso R2 Edit)  
- Aiven (si usas MySQL gestionado): `_AIVEN_API_TOKEN`, `_AIVEN_PROJECT`, `_AIVEN_CLOUD`  
- Fly.io (para CI): `_FLY_API_TOKEN`

---
## 1. Desarrollo local (MySQL local)
1.1 Arranca:
```bash
docker compose up -d
```
**Resultado:** WP en `http://localhost:8080` con DB local.

1.2 Para:
```bash
docker compose down
```

---
## 2. Cloudflare R2 (bucket + credenciales)
Requiere `_CF_ACCOUNT_ID`, `_CF_API_TOKEN`, `_R2_BUCKET`.

2.1 (bash)
```bash
scripts/bash/create_r2_bucket.sh
```
2.2 (ps1)
```powershell
./scripts/pshell/create_r2_bucket.ps1
```
**Resultado:** `.env` con `_R2_ACCESS_KEY_ID`, `_R2_SECRET_ACCESS_KEY`, `_R2_URL_BASE`.

---
## 3. Aiven MySQL (servicio + DB + usuario WP) [opcional]
Requiere `_AIVEN_API_TOKEN`, `_AIVEN_PROJECT`, `_AIVEN_CLOUD`.

3.1 (bash) crear/reciclar servicio y DB → `.env`:
```bash
scripts/bash/create_aiven_mysql.sh
```
3.2 (ps1)
```powershell
./scripts/pshell/create_aiven_mysql.ps1
```
3.3 (bash) inicializar DB (usuario restrictivo WP) → `.env`:
```bash
scripts/bash/init_aiven_mysql.sh
```
3.4 (ps1)
```powershell
./scripts/pshell/init_aiven_mysql.ps1
```
**Resultado:** `.env` con `_DB_HOST`, `_DB_PORT`, `_DB_NAME`, `_DB_USER`, `_DB_PASSWORD` (usuario WP).

---
## 4. Fly.io (app + volumen + despliegue)
4.1 (bash) crear app/volumen región `_FLY_REGION` (por defecto `cdg`):
```bash
scripts/bash/create_fly_app.sh
```
4.2 (ps1)
```powershell
./scripts/pshell/create_fly_app.ps1
```
4.3 (bash) subir secrets (desde `.env`) y desplegar:
```bash
scripts/bash/deploy_fly.sh
```
4.4 (ps1)
```powershell
./scripts/pshell/deploy_fly.ps1
```
**Resultado:** `https://_FLY_APP_NAME_.fly.dev` activo.

---
## 5. GitHub Actions (opcional)
5.1 Subir secretos de `.env` a GitHub con prefijo de app:
```bash
scripts/bash/push_github_secrets.sh
# o
./scripts/pshell/push_github_secrets.ps1
```
**Resultado:** Secrets como `MIASOCIACION_WP_DB_HOST`, etc.

5.2 CI/CD despliegue (`.github/workflows/deploy.yml`).  
5.3 Backup DB a R2 diario 03:00 UTC (`.github/workflows/backup-db.yml`).

---
## 6. Post-instalación en WP
- Instala **WP Offload Media Lite** → “Other (S3 Compatible)”  
- Endpoint base: `https://<ACCOUNT_ID>.r2.cloudflarestorage.com`  
- Bucket: `_R2_BUCKET`  
- Path-style: ON  
- Access/Secret: de `.env`

---
## 7. Troubleshooting
- Cambiar `.env` no afecta a Fly hasta `deploy_fly.*`.  
- DB: verifica host:puerto, DB creada, usuario WP y SSL (lo establece el script).

---
## 8. Scripts
`scripts/bash/*` y `scripts/pshell/*` son equivalentes e idempotentes.
