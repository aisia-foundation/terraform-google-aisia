###############################################################################
# terraform-google-aisia — variables d'entrée.
# Substrat Kubernetes Google GKE (régional). Contrat normalisé v6.9.96.
#
# Auth GCP : le consumer configure `provider "google" { ... }` dans son root
# module (project + region) avec GOOGLE_CREDENTIALS / GOOGLE_APPLICATION_CREDENTIALS.
# Ces credentials ne transitent pas par les variables du module.
###############################################################################

# ── Contrat normalisé (commun à tous les clouds × substrats) ───────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11)."
  type        = string
}

variable "runtime_kind" {
  description = "edge | compute | compute-gpu | data | ops | security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible. Ce module provisionne le substrat 'k8s' (GKE)."
  type        = string
  default     = "k8s"
}

variable "profile" {
  description = "Profil de dimensionnement (S | M | L | XL)."
  type        = string
  default     = "S"
}

variable "node_count" {
  description = "Nombre de nœuds du pool principal GKE."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 0 && floor(var.node_count) == var.node_count
    error_message = "node_count doit être un entier positif ou nul."
  }
}

variable "instance_flavor" {
  description = "Machine type GCE des nœuds du pool principal (ex : e2-standard-4)."
  type        = string
  default     = "e2-standard-4"
}

variable "image_registry" {
  description = "Registry des images AISIA (app déployée via terraform-aisia-cluster)."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer (ex. v6.14.52)."
  type        = string
  default     = "v6.14.52"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre tarifaire AISIA (saas | baas | paas)."
  type        = string
  default     = "saas"
  validation {
    condition     = contains(["saas", "baas", "paas"], var.tier)
    error_message = "tier doit etre 'saas', 'baas' ou 'paas'."
  }
}

variable "gpu_enabled" {
  description = "Provisionner un pool GPU GKE (runtime compute-gpu / inférence C4)."
  type        = bool
  default     = false
}

# ── Spécifiques Google GKE ────────────────────────────────────────────────
variable "project_id" {
  description = "ID du projet GCP cible (requis)."
  type        = string
}

variable "region" {
  description = "Région GCP GKE régional (europe-west1 par défaut pour conformité RGPD)."
  type        = string
  default     = "europe-west1"
}

variable "cluster_name" {
  description = "Préfixe logique du cluster GKE (sinon dérivé de org_id/service_key)."
  type        = string
  default     = ""
}

variable "release_channel" {
  description = "Canal de release GKE (RAPID | REGULAR | STABLE)."
  type        = string
  default     = "REGULAR"
}

variable "gpu_type" {
  description = "Type d'accélérateur GPU (doc GCP : nvidia-tesla-t4 | nvidia-l4 | nvidia-tesla-a100)."
  type        = string
  default     = "nvidia-l4"
}

variable "gpu_node_flavor" {
  description = "Machine type des nœuds du pool GPU optionnel (g2-standard-8 = 1× L4)."
  type        = string
  default     = "g2-standard-8"
}

variable "with_managed_db" {
  description = "Provisionner Cloud SQL Postgres (briques data)."
  type        = bool
  default     = false
}

variable "with_managed_cache" {
  description = "Provisionner Memorystore Redis (briques data/ops)."
  type        = bool
  default     = false
}

variable "master_authorized_networks" {
  description = "Plages autorisées sur l'API Kubernetes GKE (IP d'administration, runner CI). Liste vide = aucune source externe ; 0.0.0.0/0 refusé."
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
  validation {
    condition = alltrue([
      for n in var.master_authorized_networks : can(cidrhost(n.cidr_block, 0)) && !endswith(n.cidr_block, "/0")
    ])
    error_message = "master_authorized_networks : CIDR valides uniquement, jamais 0.0.0.0/0."
  }
}

###############################################################################
# GPU — pools de nœuds pour les modèles à poids ouverts (v6.14.50)
###############################################################################
# Pools de nœuds GPU dédiés aux modèles à poids ouverts (AISIA v6.14.50).
# Map « nom du pool => définition » ; vide par défaut = aucun GPU, aucun coût.
# Nom du pool : minuscules/chiffres/tirets, 12 caractères maximum, commence par une lettre.
#
# Champs :
# gpu_class     Classe de GPU : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x.
# gpu_count     GPUs par nœud : 1, 2, 4 ou 8 (selon le catalogue du fournisseur ;
#               une combinaison absente est refusée au plan, avec la liste des profils offerts).
#     node_count    Nombre de nœuds au démarrage (défaut 1).
#     min_nodes     Borne basse de l'autoscaling (défaut 0 = mise à l'échelle à zéro).
#     max_nodes     Borne haute de l'autoscaling (défaut = max(node_count, 1)).
#     model_disk_gb Taille (GiB) du disque LOCAL des modèles, monté sur /var/lib/aisia/models
#                   (disque bloc rattaché au nœud, jamais NFS/NAS ; défaut 500).
#     spot          Nœuds préemptibles (moins chers, évincables ; défaut false).
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# Google : A10G, L40S et MI300X absents ; H100 en 1/2/4 GPU exige spot = true (Spot/Flex-start). GKE installe lui-même pilote et device plugin NVIDIA. Quota GPU par région/zone à demander.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class     = string
    gpu_count     = optional(number, 1)
    node_count    = optional(number, 1)
    min_nodes     = optional(number, 0)
    max_nodes     = optional(number)
    model_disk_gb = optional(number, 500)
    spot          = optional(bool, false)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for k, _ in var.gpu_pools : can(regex("^[a-z][a-z0-9-]{0,11}$", k))])
    error_message = "gpu_pools : nom de pool en minuscules/chiffres/tirets, 12 caractères maximum, commençant par une lettre."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains(["l4", "a10g", "l40s", "a100-40g", "a100-80g", "h100", "h200", "mi300x"], p.gpu_class)])
    error_message = "gpu_pools[*].gpu_class doit valoir : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains([1, 2, 4, 8], p.gpu_count)])
    error_message = "gpu_pools[*].gpu_count doit valoir 1, 2, 4 ou 8."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && floor(p.node_count) == p.node_count && p.model_disk_gb >= 100 && floor(p.model_disk_gb) == p.model_disk_gb])
    error_message = "gpu_pools[*] : node_count et model_disk_gb doivent être des entiers, respectivement >= 0 et >= 100."
  }

  validation {
    condition = alltrue([
      for p in values(var.gpu_pools) :
      p.min_nodes >= 0 && floor(p.min_nodes) == p.min_nodes &&
      (p.max_nodes == null ? true : floor(p.max_nodes) == p.max_nodes) &&
      p.min_nodes <= p.node_count && p.node_count <= coalesce(p.max_nodes, max(p.node_count, 1))
    ])
    error_message = "gpu_pools[*] : les bornes doivent être entières et respecter min_nodes <= node_count <= max_nodes."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}

variable "gpu_node_locations" {
  description = "Zones GKE des pools GPU (ex. [\"europe-west4-a\"]). Vide = toutes les zones de la région, ce qui échoue si le GPU n'est pas offert dans chacune : à renseigner d'après https://cloud.google.com/compute/docs/gpus/gpu-regions-zones."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "gpu_disk_type" {
  description = "Type de disque des nœuds GPU (pd-ssd, pd-balanced, hyperdisk-balanced). Certaines séries (A3 Ultra) peuvent exiger Hyperdisk : à vérifier dans la documentation Compute Engine de la série choisie."
  type        = string
  default     = "pd-ssd"
}
