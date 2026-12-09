# Contrat de variables NORMALISÉ v6.14.1 (identique k8s ↔ swarm, tous clouds).
variable "org_id" {
  type = string
}

variable "service_key" {
  type = string
}

variable "runtime_kind" {
  type    = string
  default = "compute"
}

variable "substrate" {
  type    = string
  default = "swarm"
}

variable "profile" {
  type    = string
  default = "S"
}

variable "region" {
  type    = string
  default = "europe-west1"
}

variable "node_count" {
  description = "Nombre de workers Swarm (le manager est en plus)."
  type        = number
  default     = 1
}

variable "instance_flavor" {
  type    = string
  default = "e2-standard-4"
}

variable "image_registry" {
  type    = string
  default = "registry.aisia.fr"
}

variable "image_tag" {
  type    = string
  default = "v6.14.50"
}

variable "domain" {
  type    = string
  default = ""
}

variable "tier" {
  type    = string
  default = "saas"
}

variable "gpu_enabled" {
  type    = bool
  default = false
}

# — Spécifiques GCP —
variable "project_id" {
  type = string
}

variable "zone" {
  description = "Zone GCE (déduite de la région si vide)."
  type        = string
  default     = ""
}

variable "ssh_user" {
  type    = string
  default = "aisia"
}

variable "ssh_public_key" {
  description = "Clé publique SSH pour l'accès aux instances (vide = pas d'accès SSH)."
  type        = string
  default     = ""
}

variable "ssh_allowed_cidrs" {
  description = "CIDRs optionnels autorisés à se connecter en SSH. Une liste vide désactive l'exposition SSH."
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for cidr in var.ssh_allowed_cidrs :
      cidr != "0.0.0.0/0" && can(cidrhost(cidr, 0))
    ])
    error_message = "ssh_allowed_cidrs ne peut contenir 0.0.0.0/0 et chaque valeur doit être un CIDR valide. Une liste vide désactive SSH."
  }
}

variable "manager_public_ip" {
  description = "Attribue une IP publique au manager (point d'entrée Traefik 80/443). Vrai par défaut ; faux si l'entrée passe par un load balancer ou un VPN (sortie via Cloud NAT)."
  type        = bool
  default     = true
}

variable "worker_public_ip" {
  description = "Attribue une IP publique à chaque worker. Faux par défaut : les workers sortent par Cloud NAT et ne sont joignables que depuis le VPC."
  type        = bool
  default     = false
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
#     node_count    Nombre de workers GPU (défaut 1). 0 = pool déclaré mais sans nœud
#                   (mise à l'échelle à zéro manuelle : Swarm n'a pas d'autoscaling d'instances).
#     model_disk_gb Taille (GiB) du disque LOCAL des modèles, monté sur /var/lib/aisia/models
#                   (disque bloc rattaché au nœud, jamais NFS/NAS ; défaut 500).
#     spot          Instances préemptibles/flex (défaut false).
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# Google : A10G, L40S et MI300X absents ; H100 en 1/2/4 GPU exige spot = true. Quota GPU par région/zone à demander.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class     = string
    gpu_count     = optional(number, 1)
    node_count    = optional(number, 1)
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
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && p.model_disk_gb >= 100])
    error_message = "gpu_pools[*] : node_count >= 0 et model_disk_gb >= 100."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}

variable "gpu_disk_type" {
  description = "Type du disque de démarrage des workers GPU (pd-ssd, pd-balanced, hyperdisk-balanced). Certaines séries (A3 Ultra) peuvent exiger Hyperdisk : à vérifier dans la documentation Compute Engine de la série choisie."
  type        = string
  default     = "pd-ssd"
}
