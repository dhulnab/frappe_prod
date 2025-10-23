# Frappe Custom Image Deployment (ERPNext + HRMS + Custom App)

A simple guide to build and deploy a custom Frappe image that bundles **ERPNext**, **HRMS**, and your private **custom** app.

---

## ✅ Requirements

- **OS:** Ubuntu LTS
- **Specs (Recomended):** 4 CPU, 8 GB RAM, 40+ GB disk
- **Access:** sudo user (avoid running as `root`)
- **Installed:** Docker & Docker Compose

---

## 1) Install Docker & Create a Non-Root User

```bash
# Create a new sudo user (if you don't already have one)
sudo adduser ubuntu
sudo usermod -aG sudo ubuntu

# Install Docker (official convenience script or apt—choose one)
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
```

> Tip: log out/in after adding your user to the `docker` group.

---

## 2) Clone Frappe’s Docker Setup

```bash
git clone https://github.com/dhulnab/frappe_prod.git
cd frappe_prod
```

---

## 3) Create `apps.json`

Create the file:

```bash
touch apps.json
```

Paste this **exact** content (placeholders will be replaced in the next step):

```json
[
  {
    "url": "https://github.com/frappe/erpnext",
    "branch": "version-15"
  },
  {
    "url": "https://github.com/frappe/hrms",
    "branch": "version-15"
  },
  {
    "url": "https://{{GITHUB_USERNAME}}:{{GITHUB_PERSONAL_ACCESS_TOKEN}}@github.com/username/custom_app.git",
    "branch": "develop"
  }
]
```

---

## 4) Inject Your GitHub Credentials and Base64-Encode `apps.json`

```bash
# Use a Classic Personal Access Token with repo access
export GITHUB_PERSONAL_ACCESS_TOKEN=your_github_classic_token
export GITHUB_USERNAME=your_github_username

# Replace placeholders inside apps.json
sed -i "s|{{GITHUB_PERSONAL_ACCESS_TOKEN}}|$GITHUB_PERSONAL_ACCESS_TOKEN|g" apps.json
sed -i "s|{{GITHUB_USERNAME}}|$GITHUB_USERNAME|g" apps.json

# Base64-encode apps.json on a single line
export APPS_JSON_BASE64=$(base64 -w 0 ./apps.json)
```

---

## 5) Build the Custom Image

```bash
docker build   --build-arg=FRAPPE_PATH=https://github.com/frappe/frappe   --build-arg=FRAPPE_BRANCH=version-15   --build-arg=NODE_VERSION=18.20.4   --build-arg=APPS_JSON_BASE64=$APPS_JSON_BASE64   --tag=ghcr.io/username/frappe_your_app/prod:1.0.0   --file=images/custom/Containerfile .
```

> This produces an image that already contains ERPNext, HRMS, and your **custom** app (from `apps.json`).

---

## 6) Prepare Environment: `.env`

Copy example file and edit:

```bash
cp example.env .env
```

Example values you can use (put these in `.env`):

```dotenv
# Custom image name and tag
CUSTOM_IMAGE_NAME=ghcr.io/yourusername/frappe-yourapp/prod
CUSTOM_IMAGE_TAG=1.0.0

# CPU architecture for runtime/build:
# To detect: uname -m   # x86_64 => amd64, aarch64 => arm64
SYS_PLATFORM=linux/amd64  # or linux/arm64

# Passwords (quote if they contain special characters)
ADMIN_PASSWORD='S0m3@#P@$$w0rd!'
DB_PASSWORD='your-mariadb-root-pass'

# Apps to install for new site creation (already baked into the image)
INSTALL_COMMAND=--install-app erpnext --install-app hrms --install-app custom_app

# Keep this at it is 
# necessary for site-configuratore container in order to work correctly
DB_HOST=db
DB_PORT=3306
REDIS_CACHE=6379
REDIS_QUEUE=6379

```

**Architecture quick check:**

```bash
uname -m
# x86_64  -> use linux/amd64
# aarch64 -> use linux/arm64
```

---

## 7) Deploy Services

The provided compose file name below matches the original notes. If your compose file differs, adjust accordingly.

```bash
docker compose -f ./pwd.yml up -d
docker logs -f frappe_docker-create-site-1
```

---

## 8) Restarting Services

```bash
docker restart frappe_docker-backend-1 frappe_docker-frontend-1
```
---
After couple minutes it will be live on port 8000

---

## 9) Notes & Tips

- **Image updates:** If you change `apps.json` and rebuild, the financing app revision included in the image will also update (subject to build cache rules).
- **Credentials:** Use **GitHub Classic tokens** with `repo` scope for private repos.
- **Quoting:** Always quote passwords in `.env` if they contain special characters.
- **Resources:** ERPNext builds can consume significant RAM/CPU; ensure you meet the minimum specs or higher.

---

## 10) Troubleshooting

- **Permission errors (Docker):** Ensure your user is in the `docker` group; re-login after changes.
- **Architecture mismatch:** If running on ARM (e.g., aarch64) but image/platform is `linux/amd64`, set `SYS_PLATFORM` correctly or enable emulation (slower).
- **Private repo access issues:** Verify `GITHUB_USERNAME` and `GITHUB_PERSONAL_ACCESS_TOKEN` are correctly injected into `apps.json` before encoding.

---
# 🚀 Deploy on Port 443 (HTTPS) with SSL Certificate

This guide explains how to deploy your **custom Nginx container** with a **Let's Encrypt SSL certificate** for secure HTTPS access (port 443) — and HTTP support (port 80) for the ACME challenge.

- In the frappe_prod directory do this:
```bash
cd nginx
chmod +x docker/entrypoint.sh
cp example.env .env
```
- set your environment:
- Example values you can use (put these in `nginx/.env`):

```dotenv
# Example environment variables for deploy the custom image on 443 80 ports (https/http)

# Set an A record for your domain/subdomain to point to your server IP
# E.g. if your domain is 'example.com' and you want to use 'erp.example.com' as your site domain then create an A record for with name 'erp' to point to your server IP
SITE_SUB_DOMAIN=erp.example.com

# Email for generating SSL certificates through Let's Encrypt
CERT_EMAIL=example@email.com
```
- Build the container
```bash
docker compose --env-file .env build --no-cache
docker compose --env-file .env up -d
# Sanity check
docker compose exec nginx nginx -t
```

- Optinal:

```bash
docker compose exec nginx nginx -s reload

```

---

## License

This deployment guide is provided as-is without warranties. Review Frappe/ERPNext and HRMS licenses before redistribution.
