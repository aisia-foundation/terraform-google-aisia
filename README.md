<!-- GENERATED:09_publications:start -->
<!--
  GÉNÉRÉ — ne pas éditer à la main.
  Source: scripts/generate/09_publications.py
  Régénérer: python3 scripts/aisia.py regen
  Gate deploy: python3 scripts/release/deploy.py <ver> --mode docs
-->

# terraform-google-aisia

> **v6.14.52** — module registry — bootstrap GCP + substrat AISIA

## Cœur d'AISIA (identité produit)

**AISIA** signifie **Artificial Intelligence Smart Integration Architecture**.

AISIA est le **chef d'orchestre IA local-first** en **SaaS, BaaS et PaaS** : une requête entre, le meilleur modèle (local ou cloud) exécute, la réponse sort traçable et gouvernée. Déploiement Terraform sur AWS, Azure, Google Cloud, OVH ou Scaleway — ou instance opérée.

**Fonction première** : orchestrer chaque requête IA en **local-first** (Ollama sur cluster)
puis cloud si nécessaire — via `BanditRouter`, pas un simple reverse-proxy.

**Différenciation** : orchestration local-first — pas un proxy LLM stateless, et pas un proxy d'adresses IP. Le nombre de modèles du tableau est un catalogue daté, pas le nombre de modèles utilisables.

| vs proxy LLM | AISIA |
|--------------|-------|
| 1 provider fixe | **174** moteurs IA |
| Catalogue modèles | **7551** modèles en référence (sans doublon, cloud et local) |
| Modèles locaux configurés (`enabled: true`) | **26** / 103 catalogués |
| Stateless | Qdrant + audit AI Act + multi-tenant |
| SaaS opaque | Déployable Swarm/K8s |

Documentation : [aisia.fr/docs](https://aisia.fr/docs)

Pages publiques : [passerelle IA](https://aisia.fr/passerelle-ia) ·
[proxy LLM](https://aisia.fr/proxy-llm) ·
[comparatif des passerelles](https://aisia.fr/comparatifs/passerelles-llm) ·
[alternative à OpenRouter](https://aisia.fr/alternatives/openrouter) ·
[Claude Code, Cursor, VS Code](https://aisia.fr/integrations/claude-code-cursor-vscode) ·
[produit](https://aisia.fr/produit) ·
[tarifs](https://aisia.fr/pricing) ·
[API](https://aisia.fr/docs/api) ·
[MCP](https://aisia.fr/mcp)

AISIA n'a pas d'organisation sur Hugging Face. Le monolithe produit n'est pas un dépôt public.

```mermaid
flowchart LR
  App[Application] --> AISIA[AISIA orchestration]
  AISIA --> Local[Ollama local]
  AISIA --> Cloud[Providers cloud]
```


---
<!-- GENERATED:09_publications:end -->

## Architecture

```
GCP Project
  └─ VPC dédié (subnet + ranges secondaires pods/services, VPC-native)
       └─ GKE Cluster (régional, remove_default_node_pool, release_channel=REGULAR)
            ├─ Node pool "primary" (e2-standard-4 × node_count, auto_repair/upgrade)
            └─ Node pool "gpu"    (g2-standard-8 + nvidia-l4, autoscale 0→4, optionnel — gpu_enabled=true)
  ├─ GCS bucket "artifacts" (uniform access, force_destroy)
  ├─ Cloud SQL Postgres 16  (conditionnel — with_managed_db=true)
  └─ Memorystore Redis 7.2  (conditionnel — with_managed_cache=true)
```

Région par défaut : `europe-west1` (conformité RGPD).

## Usage

```hcl
provider "google" {
  project = "my-gcp-project"
  region  = "europe-west1"
  # Credentials via GOOGLE_CREDENTIALS / GOOGLE_APPLICATION_CREDENTIALS
}

# L1 — substrat GKE
module "aisia_gcp" {
  source  = "aisia-foundation/aisia/google"
  version = "6.14.52"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.52"
  tier        = "saas"

  project_id = "my-gcp-project"
  region     = "europe-west1"
  node_count = 2

  # API fermée par défaut : autoriser le poste ou le runner qui exécute le L2.
  master_authorized_networks = [
    { cidr_block = "203.0.113.10/32", display_name = "admin" },
  ]
}

# Récupérer le kubeconfig (voir output kubeconfig_command), puis :
provider "kubernetes" {
  # config_path = "~/.kube/config"  après `gcloud container clusters get-credentials ...`
}

# L2 — déploiement AISIA
module "aisia_app" {
  source  = "aisia-foundation/cluster/aisia"
  version = "6.14.52"

  image_tag = "v6.14.52"
  tier      = "saas"
  domain    = "acme.aisia.fr"
}
```

## Inputs

| Nom | Description | Type | Défaut | Requis |
|-----|-------------|------|--------|--------|
| `org_id` | Identifiant de l'organisation AISIA (tenant) | `string` | — | oui |
| `service_key` | Brique déployée (C1..C11) | `string` | — | oui |
| `project_id` | ID du projet GCP cible | `string` | — | oui |
| `runtime_kind` | edge \| compute \| compute-gpu \| data \| ops \| security | `string` | `"compute"` | non |
| `substrate` | Substrat cible (ce module = k8s) | `string` | `"k8s"` | non |
| `profile` | Profil de dimensionnement (S \| M \| L \| XL) | `string` | `"S"` | non |
| `node_count` | Nombre de nœuds du pool principal GKE | `number` | `1` | non |
| `instance_flavor` | Machine type GCE des nœuds principaux | `string` | `"e2-standard-4"` | non |
| `image_registry` | Registry des images AISIA | `string` | `"registry.aisia.fr"` | non |
| `image_tag` | Tag d'image AISIA à déployer | `string` | `"v6.14.52"` | non |
| `domain` | Domaine custom (vide = *.aisia.fr) | `string` | `""` | non |
| `tier` | Offre tarifaire (saas \| baas \| paas) | `string` | `"saas"` | non |
| `gpu_enabled` | Provisionner un pool GPU GKE | `bool` | `false` | non |
| `region` | Région GCP GKE régional (europe-west1 = RGPD) | `string` | `"europe-west1"` | non |
| `cluster_name` | Préfixe du cluster (vide = dérivé org/service) | `string` | `""` | non |
| `release_channel` | Canal GKE (RAPID \| REGULAR \| STABLE) | `string` | `"REGULAR"` | non |
| `gpu_type` | Accélérateur GPU (nvidia-tesla-t4 \| nvidia-l4 \| nvidia-tesla-a100) | `string` | `"nvidia-l4"` | non |
| `gpu_node_flavor` | Machine type des nœuds GPU (g2-standard-8 = 1× L4) | `string` | `"g2-standard-8"` | non |
| `with_managed_db` | Provisionner Cloud SQL Postgres | `bool` | `false` | non |
| `with_managed_cache` | Provisionner Memorystore Redis | `bool` | `false` | non |
| `master_authorized_networks` | Plages autorisées sur l'API GKE (`0.0.0.0/0` refusé) ; vide = aucune source externe | `list(object({cidr_block=string, display_name=string}))` | `[]` | non |
| `gpu_pools` | Pools de nœuds GPU optionnels pour les modèles à poids ouverts (voir § GPU) ; vide = aucun GPU | `map(object)` | `{}` | non |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (vide = premier par ordre alphabétique) | `string` | `""` | non |
| `gpu_node_locations` | Zones GKE des pools GPU (vide = toutes les zones de la région) | `list(string)` | `[]` | non |
| `gpu_disk_type` | Type de disque des nœuds GPU (pd-ssd, pd-balanced, hyperdisk-balanced) | `string` | `"pd-ssd"` | non |

## Outputs

| Nom | Description | Sensible |
|-----|-------------|----------|
| `cluster_id` | ID du cluster GKE | non |
| `cluster_name` | Nom du cluster GKE | non |
| `cluster_endpoint` | Endpoint API server GKE | oui |
| `cluster_ca_certificate` | CA certificate GKE (base64) | oui |
| `kubeconfig_command` | Commande `gcloud container clusters get-credentials` | non |
| `region` | Région GCP du déploiement | non |
| `node_count` | Taille du pool principal | non |
| `gpu_pool_enabled` | Pool GPU provisionné ? | non |
| `artifacts_bucket` | Bucket GCS d'artefacts | non |
| `db_connection_name` | Connection name Cloud SQL (vide si non provisionné) | non |
| `redis_host` | Host Memorystore Redis (vide si non provisionné) | non |
| `aisia_hardware_profile` | Profil matériel du pool principal (ex. `h100-x8`), valeur de `AISIA_HARDWARE_PROFILE` | non |
| `aisia_env` | Map d'environnement à passer en `extra_env` à la stack AISIA (`AISIA_HARDWARE_PROFILE`) | non |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance, GPUs, VRAM, nœuds, liens doc et prix | non |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool (aucun montant dans le module) | non |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS) | non |

## GPU : modèles à poids ouverts en local (v6.14.50)

Le module sait provisionner des pools de nœuds GPU **optionnels** pour exécuter localement les modèles à poids ouverts d'AISIA (Ollama, vLLM), des plus petits aux plus grands (multi-GPU). `gpu_pools = {}` (défaut) ne crée **aucune** ressource GPU. Substrats couverts : GKE (racine) et `modules/swarm`. L'ancien couple `gpu_enabled` / `gpu_*` (pool unique) est conservé tel quel.

Catalogue des types d'instance, relu sur la documentation officielle du fournisseur le 2026-12-04. Une combinaison absente est **refusée au plan** avec la liste des profils offerts : aucun type non vérifié n'est proposé.

| GPU | GPUs par nœud | Profil AISIA | Type d'instance | Source |
|-----|---------------|--------------|-----------------|--------|
| NVIDIA L4 | 1 | `l4-x1` | `g2-standard-8` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA L4 | 2 | `l4-x2` | `g2-standard-24` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA L4 | 4 | `l4-x4` | `g2-standard-48` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA L4 | 8 | `l4-x8` | `g2-standard-96` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 40 Go | 1 | `a100-40g-x1` | `a2-highgpu-1g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 40 Go | 2 | `a100-40g-x2` | `a2-highgpu-2g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 40 Go | 4 | `a100-40g-x4` | `a2-highgpu-4g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 40 Go | 8 | `a100-40g-x8` | `a2-highgpu-8g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 80 Go | 1 | `a100-80g-x1` | `a2-ultragpu-1g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 80 Go | 2 | `a100-80g-x2` | `a2-ultragpu-2g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 80 Go | 4 | `a100-80g-x4` | `a2-ultragpu-4g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA A100 80 Go | 8 | `a100-80g-x8` | `a2-ultragpu-8g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA H100 | 1 | `h100-x1` | `a3-highgpu-1g` · spot obligatoire | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA H100 | 2 | `h100-x2` | `a3-highgpu-2g` · spot obligatoire | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA H100 | 4 | `h100-x4` | `a3-highgpu-4g` · spot obligatoire | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA H100 | 8 | `h100-x8` | `a3-highgpu-8g` | [doc](https://cloud.google.com/compute/docs/gpus) |
| NVIDIA H200 | 8 | `h200-x8` | `a3-ultragpu-8g` | [doc](https://cloud.google.com/compute/docs/gpus) |

**Classes absentes chez ce fournisseur :** A10G, L40S, MI300X : aucune offre Compute Engine.

### Variables

| Variable | Rôle |
|----------|------|
| `gpu_pools` | Map `nom => { gpu_class, gpu_count, node_count, … }`. `gpu_class` : `l4`, `a10g`, `l40s`, `a100-40g`, `a100-80g`, `h100`, `h200`, `mi300x` ; `gpu_count` : 1, 2, 4 ou 8 ; `node_count` : nombre de nœuds ; `min_nodes` / `max_nodes` (K8s) : bornes de l'autoscaling, `min_nodes = 0` = mise à l'échelle à zéro ; `model_disk_gb` : disque local des modèles (défaut 500 Gio ; disque racine = 100 Gio d'OS + `model_disk_gb`) ; `spot` quand le fournisseur le permet. |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (défaut : premier pool par ordre alphabétique). |

Mise à l'échelle à zéro : GKE : autoscaler intégré, `min_nodes = 0` permet le zéro nœud. Swarm : `node_count = 0` = pool sans nœud.

### Pilotes, toolkit et runtime

GKE : pilote NVIDIA installé par GKE (`gpu_driver_installation_config`), device plugin géré par GKE. Swarm : installeur officiel Google `cuda_installer.pyz install_driver` (Ubuntu 24.04), puis NVIDIA Container Toolkit ; l'installeur peut redémarrer la VM.

### Placement et profil matériel

Le profil `<classe>-x<n>` (ex. `h100-x8`, `l4-x1`) est la valeur de **`AISIA_HARDWARE_PROFILE`**. La sortie `aisia_env` la fournit à la stack : `extra_env = module.<cluster>.aisia_env` sur `terraform-aisia-cluster` ou `terraform-aisia-swarm`.

Étiquettes posées sur les nœuds GPU (à cibler dans les contraintes de placement des services Ollama et vLLM) :

| Substrat | Étiquettes |
|----------|------------|
| Kubernetes | `aisia_pool=gpu`, `aisia_gpu=yes`, `aisia_gpu_class`, `aisia_gpu_count`, `aisia_gpu_vendor`, `aisia_hardware_profile`, `aisia_ollama_cloud=yes`, `aisia_vllm=yes` (clés avec soulignés) ; taint `nvidia.com/gpu=present:NoSchedule` (`amd.com/gpu` pour MI300X). |
| Swarm | Étiquettes **moteur** posées par cloud-init (`engine.labels.aisia.*`) ; étiquettes **de nœud** (`node.labels.aisia.gpu`, `aisia.gpu_class`, `aisia.gpu_count`, `aisia.gpu_vendor`, `aisia.hardware_profile`, `aisia.ollama_cloud=yes`, `aisia.vllm=yes`) à poser depuis un manager avec les commandes de la sortie `gpu_swarm_label_commands` après le join. |

### Stockage des modèles

Les modèles vivent sur le **disque local du nœud** (`/var/lib/aisia/models`, sortie `gpu_model_store_path`), jamais sur NFS/NAS : les datastores et les poids actifs restent sur disque local, conformément à la règle de localité du projet.

### Coût

Aucun prix n'est stocké dans ce module (il dépend de la région, du contrat et du moment). La sortie `gpu_pricing_urls` renvoie, par pool, la page de prix officielle : https://cloud.google.com/compute/gpus-pricing

### Exemples

- `examples/gpu-small` : 1× L4 ;
- `examples/gpu-large` : 8× H100.

### Ce qu'un `validate` ne prouve pas

Quota GPU du compte, disponibilité du type dans la région/zone, pilote réellement chargé (`nvidia-smi -L` sur le nœud) et placement effectif des services. Quota GPU par région/zone (et GPUs « preemptible » si `spot = true`) ; vérifier https://cloud.google.com/compute/docs/gpus/gpu-regions-zones et renseigner `gpu_node_locations`. H100 en 1/2/4 GPU : `spot = true` obligatoire (Spot/Flex-start).

## Prérequis

- OpenTofu >= 1.5 ou Terraform >= 1.5
- Provider `hashicorp/google >= 5.0, < 7.0`
- Credentials GCP via `GOOGLE_CREDENTIALS` ou `GOOGLE_APPLICATION_CREDENTIALS`, et un projet cible
  (`project_id`) avec les APIs `container`, `compute`, `sqladmin`, `redis` activées
- Module `aisia-foundation/cluster/aisia`, à la même version que ce module (voir « Usage »), pour déployer l'application

## Validation sans creds (docs-driven)

```bash
cd examples/basic
terraform fmt -check
terraform init -backend=false
terraform validate
```

L'`apply`/`destroy` réel est **gardé par la présence de credentials** (invariant HONEST-FAILURE) :
sans elles, aucune ressource GCP n'est créée.

## Sécurité par défaut

- **Master authorized networks** actif : l'API Kubernetes n'accepte que les
  plages de `master_authorized_networks` (vide = aucune source externe).
- **Workload Identity** (`<project_id>.svc.id.goog`) et pools en mode
  `GKE_METADATA` : les pods ne lisent plus les identifiants du compte de service
  du nœud. Un pod qui accède à GCP doit passer par un compte de service
  Kubernetes lié à un compte de service Google.
- **Shielded nodes** explicitement activés.
- Sous-module `modules/swarm` : **workers sans IP publique** par défaut
  (`worker_public_ip = false`), sortie par Cloud NAT créé par le module ; le
  manager garde son IP publique (`manager_public_ip = true`, entrée Traefik
  80/443 ; `false` derrière un load balancer ou un VPN). SSH vers un
  worker privé : rebond par le manager (`manager_private_ip`) ou IAP.

> **Mise à niveau d'un déploiement existant** — les pods qui utilisaient le
> compte de service du nœud perdent cet accès (Workload Identity requis). Sur
> le substrat Swarm, les workers perdent leur IP publique et `worker_ips`
> renvoie leurs IP privées ; fixer `worker_public_ip = true` pour l'ancien
> comportement. Cloud NAT est facturé par GCP.

## Licence

[Mozilla Public License 2.0](LICENSE) — Copyright (c) 2026 AISIA (Sébastien Lambert).

## Référence des variables & sorties (auto-générée)

<!-- BEGIN_TF_DOCS -->
### Inputs (parité `variables.tf`)

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `org_id` | `string` | `—` | Identifiant de l'organisation AISIA (tenant). |
| `service_key` | `string` | `—` | Brique déployée (C1..C11). |
| `runtime_kind` | `string` | `"compute"` | edge | compute | compute-gpu | data | ops | security. |
| `substrate` | `string` | `"k8s"` | Substrat cible. Ce module provisionne le substrat 'k8s' (GKE). |
| `profile` | `string` | `"S"` | Profil de dimensionnement (S | M | L | XL). |
| `node_count` | `number` | `1` | Nombre de nœuds du pool principal GKE. |
| `instance_flavor` | `string` | `"e2-standard-4"` | Machine type GCE des nœuds du pool principal (ex : e2-standard-4). |
| `image_registry` | `string` | `"registry.aisia.fr"` | Registry des images AISIA (app déployée via terraform-aisia-cluster). |
| `image_tag` | `string` | `"v6.14.52"` | Tag d'image AISIA à déployer (ex. v6.14.52). |
| `domain` | `string` | `""` | Domaine custom de l'org (vide = *.aisia.fr). |
| `tier` | `string` | `"saas"` | Offre tarifaire AISIA (saas | baas | paas). |
| `gpu_enabled` | `bool` | `false` | Provisionner un pool GPU GKE (runtime compute-gpu / inférence C4). |
| `project_id` | `string` | `—` | ID du projet GCP cible (requis). |
| `region` | `string` | `"europe-west1"` | Région GCP GKE régional (europe-west1 par défaut pour conformité RGPD). |
| `cluster_name` | `string` | `""` | Préfixe logique du cluster GKE (sinon dérivé de org_id/service_key). |
| `release_channel` | `string` | `"REGULAR"` | Canal de release GKE (RAPID | REGULAR | STABLE). |
| `gpu_type` | `string` | `"nvidia-l4"` | Type d'accélérateur GPU (doc GCP : nvidia-tesla-t4 | nvidia-l4 | nvidia-tesla-a100). |
| `gpu_node_flavor` | `string` | `"g2-standard-8"` | Machine type des nœuds du pool GPU optionnel (g2-standard-8 = 1× L4). |
| `with_managed_db` | `bool` | `false` | Provisionner Cloud SQL Postgres (briques data). |
| `with_managed_cache` | `bool` | `false` | Provisionner Memorystore Redis (briques data/ops). |
| `master_authorized_networks` | `list(object({` | `[]` | Plages autorisées sur l'API Kubernetes GKE (IP d'administration, runner CI). Liste vide = aucune source externe ; 0.0.0.0/0 refusé. |
| `gpu_pools` | `map(object({` | `{}` | Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE. |
| `primary_gpu_pool` | `string` | `""` | Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique. |
| `gpu_node_locations` | `list(string)` | `[]` | Zones GKE des pools GPU (ex. ["europe-west4-a"]). Vide = toutes les zones de la région, ce qui échoue si le GPU n'est pas offert dans chacune : à renseigner d'après https://cloud.google.com/compute/docs/gpus/gpu-regions-zones. |
| `gpu_disk_type` | `string` | `"pd-ssd"` | Type de disque des nœuds GPU (pd-ssd, pd-balanced, hyperdisk-balanced). Certaines séries (A3 Ultra) peuvent exiger Hyperdisk : à vérifier dans la documentation Compute Engine de la série choisie. |

### Outputs (parité `outputs.tf`)

| Name | Description |
|------|-------------|
| `cluster_id` | ID du cluster GKE. |
| `cluster_name` | Nom du cluster GKE. |
| `cluster_endpoint` | Endpoint du control plane GKE (sensible). |
| `cluster_ca_certificate` | CA certificate du control plane GKE (base64, sensible). |
| `kubeconfig_command` | Commande gcloud pour récupérer le kubeconfig du cluster. |
| `region` | Région GCP du déploiement. |
| `node_count` | Taille du pool de nœuds principal. |
| `gpu_pool_enabled` | Un pool GPU a-t-il été provisionné ? |
| `artifacts_bucket` | Bucket GCS d'artefacts. |
| `db_connection_name` | Connection name Cloud SQL (vide si non provisionné). |
| `redis_host` | Host Memorystore Redis (vide si non provisionné). |
| `aisia_hardware_profile` | Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE. |
| `aisia_env` | Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU. |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel). |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment. |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS). |
<!-- END_TF_DOCS -->

<!-- TF-MODULE-DOCS:09_publications -->
## Documentation AISIA

- **Documentation produit** : [aisia.fr/docs](https://aisia.fr/docs)
- **Référence API** : [aisia.fr/docs/api](https://aisia.fr/docs/api)
- **Provider Terraform** : [aisia-foundation/aisia](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs)
- **Guide d'implémentation** : [getting-started](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs/guides/getting-started)
- **Version du module** : **v6.14.52**

<!-- TF-REGISTRY-STATUS -->
## Version et registre public

Cette page documente la version **v6.14.52**, commune au provider et aux modules. La page du registre indique la dernière version publiée.

| Artefact | Registre public |
|----------|-----------------|
| Provider `aisia-foundation/aisia` | [page du registre](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs) |
| Module `terraform-aisia-cluster` (`aisia-foundation/cluster/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/cluster/aisia/latest) |
| Module `terraform-aisia-swarm` (`aisia-foundation/swarm/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/swarm/aisia/latest) |
| Module `terraform-aws-aisia` (`aisia-foundation/aisia/aws`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/aws/latest) |
| Module `terraform-azure-aisia` (`aisia-foundation/aisia/azure`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/azure/latest) |
| Module `terraform-google-aisia` (`aisia-foundation/aisia/google`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/google/latest) |
| Module `terraform-ovh-aisia` (`aisia-foundation/aisia/ovh`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/ovh/latest) |
| Module `terraform-scaleway-aisia` (`aisia-foundation/aisia/scaleway`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/scaleway/latest) |

Une version publiée ne dit pas que le produit est complet.

**Niveau de preuve** : seuls `terraform validate` et `terraform plan` sont visés par la preuve ; **aucun `apply` réel** n'a été exécuté sur un cloud (un `apply` sur AWS, Azure et Google est décidé depuis le 2026-11-30 et attend les comptes et le plafond de dépense du fondateur). Preuve reproductible : `scripts/ops/terraform_plan_proof.py --execute` (rapport daté par exemple de module ; un `plan` non rejoué ou qui exige des identifiants reste NON TESTÉ ou ÉCHOUÉ, jamais présenté comme réussi).

