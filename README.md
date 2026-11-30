# Backend simple - Práctica Infraestructura y Cómputo en la Nube

Backend mínimo con Express y dos endpoints, pensado para correr dentro de la VM de Multipass en el puerto 3000.

Video URL  [https://canva.link/udmihwezkxux3k4](https://canva.link/udmihwezkxux3k4) 

## Instalación

```bash
npm install
```

## Ejecución

```bash
npm start
```

El servidor queda escuchando en `http://0.0.0.0:3000`, accesible desde fuera de la VM usando su IP (ej. `http://IP_DE_TU_VM:3000`).

## Ejecución con Docker

```bash
docker build -t backend-simple:1.0 .
docker run --rm -p 3000:3000 backend-simple:1.0
```

Probar:

```bash
curl http://localhost:3000/
curl http://localhost:3000/api/saludo/Fabricio
curl http://localhost:3000/health
```

## Despliegue en AWS (CI/CD)

Cada `push` a `main` ejecuta `.github/workflows/deploy.yml`, que:

1. Construye la imagen Docker.
2. La sube a **Amazon ECR Public** (`public.ecr.aws/j5r6s4e0/backend-simple`) con dos etiquetas: el SHA del commit y `latest`.
3. Crea un nuevo despliegue en **Amazon Lightsail Container Service** (`backend-simple`) con la imagen del commit.
4. Espera a que el despliegue quede `ACTIVE`.

URL pública: https://backend-simple.asq5ahmpek94m.us-east-2.cs.amazonlightsail.com/

Región: `us-east-2` (Ohio) para Lightsail; ECR Public siempre usa `us-east-1` para su API.

> Nota: se usa ECR **Public** porque la cuenta (AWS Free Plan) no permite que Lightsail descargue imágenes de un repositorio ECR privado. La imagen no contiene secretos y el código ya es público en GitHub.

### Configuración en GitHub (Settings → Secrets and variables → Actions)

| Tipo | Nombre | Valor |
|---|---|---|
| Secret | `AWS_ACCESS_KEY_ID` | Access key del usuario IAM `github-actions-deployer` |
| Secret | `AWS_SECRET_ACCESS_KEY` | Secret key del mismo usuario |
| Variable | `AWS_REGION` | `us-east-2` |
| Variable | `ECR_REGISTRY` | `public.ecr.aws/j5r6s4e0` |
| Variable | `ECR_REPOSITORY` | `backend-simple` |
| Variable | `LIGHTSAIL_SERVICE_NAME` | `backend-simple` |

### Comandos AWS usados para crear la infraestructura

```bash
# Región por defecto
aws configure set region us-east-2

# 1. Repositorio público en ECR Public (su API solo existe en us-east-1)
aws ecr-public create-repository --repository-name backend-simple --region us-east-1

# 2. Primera imagen subida manualmente (imagen linux/amd64, sin attestations, como requiere Lightsail)
aws ecr-public get-login-password --region us-east-1 | docker login --username AWS --password-stdin public.ecr.aws
docker build --platform linux/amd64 --provenance=false --sbom=false -t public.ecr.aws/j5r6s4e0/backend-simple:latest .
docker push public.ecr.aws/j5r6s4e0/backend-simple:latest

# 3. Servicio de contenedores en Lightsail (plan nano, 1 nodo)
aws lightsail create-container-service --service-name backend-simple --power nano --scale 1

# 4. Primer despliegue (contenedor "app", puerto 3000, health check en /health)
aws lightsail create-container-service-deployment --service-name backend-simple   --containers file://aws/containers.json --public-endpoint file://aws/endpoint.json

# 5. Usuario IAM para GitHub Actions con permisos mínimos (ECR Public push + Lightsail deploy)
aws iam create-user --user-name github-actions-deployer
aws iam put-user-policy --user-name github-actions-deployer --policy-name DeployBackendSimple   --policy-document file://aws/deployer-policy.json
aws iam create-access-key --user-name github-actions-deployer   # se guarda solo en GitHub Secrets
```


## Pruebas con Postman

La colección `postman/backend-simple.postman_collection.json` incluye las tres peticiones (`/`, `/api/saludo/{{nombre}}`, `/health`) con pruebas automáticas. Importarla en Postman (**File → Import**); la variable `base_url` ya apunta a la URL pública del servicio.

## Endpoints

### 1. GET `/`
Devuelve un mensaje de bienvenida y la hora del servidor.

**Ejemplo de respuesta:**
```json
{
  "mensaje": "Backend de prueba corriendo correctamente",
  "curso": "Infraestructura y Cómputo en la Nube",
  "version": "1.0.0",
  "hora_servidor": "2026-09-15T18:32:10.123Z"
}
```

### 2. GET `/api/saludo/:nombre`
Recibe un nombre por la URL y devuelve un saludo personalizado.

**Ejemplo:** `GET /api/saludo/Fabricio`

**Ejemplo de respuesta:**
```json
{
  "mensaje": "Hola, Fabricio! Bienvenido a la práctica de Node.js."
}
```

### 3. GET `/health`
Endpoint de salud para el servicio de contenedores en la nube.

**Ejemplo de respuesta:**
```json
{ "status": "ok" }
```

## Nota de firewall

Si vas a probar este backend desde Postman fuera de la VM, recuerda abrir el puerto en el firewall:

```bash
sudo ufw allow 3000
```
