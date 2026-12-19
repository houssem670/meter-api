# Melko Meter API — test technique Cloud Engineering

Petite API REST (FastAPI) de relevés de compteurs, **conteneurisée, testée en CI et déployée sur Kubernetes (kind)**.

## Structure

```
app/                 API FastAPI (/health, /ready, /version, /readings)
tests/               tests pytest
Dockerfile           build multi-stage, image slim, utilisateur non root (UID 10001)
.github/workflows/   CI : tests -> build -> smoke test -> déploiement sur kind
k8s/                 Namespace, Deployment (sondes), Service
kind-config.yaml     cluster kind local
terraform/           bonus : même déploiement en Terraform
```

## Lancer le projet

Prérequis : Python 3.12+, Docker, [kind](https://kind.sigs.k8s.io/), kubectl.

```bash
# 1. Tests en local
make test

# 2. Image Docker
make build
docker run --rm -p 8000:8000 melko-api:local
curl localhost:8000/health          # {"status":"ok"}
# doc interactive : http://localhost:8000/docs

# 3. Kubernetes (kind)
make cluster                        # crée le cluster
make deploy                         # build + kind load + kubectl apply + rollout
make forward                        # http://localhost:8080
curl localhost:8080/health

make clean                          # supprime le cluster
```

### Bonus Terraform

```bash
make cluster && make build && kind load docker-image melko-api:local --name melko
cd terraform && terraform init && terraform apply
```
Déploie dans le namespace `melko-tf` pour ne pas entrer en conflit avec les manifestes YAML.

## Pipeline CI (GitHub Actions)

1. **test** : installation des dépendances, `pytest`.
2. **build-and-deploy** (si les tests passent) : build de l'image, smoke test du conteneur (appel `/health` + vérification que le process n'est **pas root**), création d'un cluster kind, `kind load`, `kubectl apply`, attente du rollout, appel de l'API via le Service.

## Mes choix

- **FastAPI** : léger, validation intégrée (Pydantic), docs OpenAPI gratuites.
- **Dockerfile** : multi-stage (les outils de build restent hors de l'image finale), `python:3.12-slim`, dépendances épinglées, `HEALTHCHECK`, UID numérique 10001 (permet à Kubernetes de vérifier `runAsNonRoot`).
- **Sondes** : `/health` pour liveness et startup (le process répond), `/ready` pour readiness (prêt à recevoir du trafic). Séparées pour pouvoir y brancher plus tard des vérifications de dépendances (base de données…) sans redémarrer les pods à tort.
- **Sécurité des pods** : `runAsNonRoot`, `readOnlyRootFilesystem`, `drop ALL capabilities`, `allowPrivilegeEscalation: false`, seccomp `RuntimeDefault`.
- **Déploiement** : 2 réplicas, `RollingUpdate` avec `maxUnavailable: 0` (pas de coupure), requests/limits de ressources.
- **Manifestes numérotés** (`00-`, `10-`, `20-`) pour que `kubectl apply -f k8s/` crée le namespace en premier.
- Stockage **en mémoire** : volontairement simple pour l'exercice.

## Ce que j'améliorerais

- Stockage persistant (PostgreSQL) et sonde `/ready` qui vérifie la connexion.
- Publier l'image dans un registre (GHCR) avec tag = SHA du commit, scan de vulnérabilités (Trivy) et SBOM dans la CI.
- Helm ou Kustomize pour gérer plusieurs environnements ; Ingress + TLS.
- HorizontalPodAutoscaler, PodDisruptionBudget, NetworkPolicy.
- Observabilité : logs JSON, métriques Prometheus (`/metrics`), tracing OpenTelemetry.
- Linter/formatage (ruff), tests d'intégration plus poussés, état Terraform distant, déploiement continu via GitOps (Argo CD).
