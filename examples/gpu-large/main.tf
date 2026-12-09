###############################################################################
# Exemple GPU « large » — terraform-google-aisia (substrat GKE)
#
# Prérequis : credentials GCP + projet cible.
#   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/sa-key.json
#   # ou export GOOGLE_CREDENTIALS="$(cat sa-key.json)"
###############################################################################

terraform {
  required_version = ">= 1.5"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0, < 7.0"
    }
  }
}

provider "google" {
  project = "my-gcp-project"
  region  = "europe-west1"
  # credentials via GOOGLE_CREDENTIALS / GOOGLE_APPLICATION_CREDENTIALS
}

###############################################################################
# L1 — substrat GKE (1 nœud e2-standard-4, profil S)
###############################################################################
module "aisia_google_k8s" {
  # Registre HCP privé (nécessite credentials) :
  #   source = "git::https://github.com/aisia-foundation/terraform-google-aisia.git?ref=v6.14.1"
  source = "../../"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.50"
  tier        = "saas"

  project_id   = "my-gcp-project"
  region       = "europe-west1"
  cluster_name = "aisia-acme"
  node_count   = 1

  # API Kubernetes fermée par défaut (aucune source externe). Autoriser le
  # poste d'administration ou le runner qui exécute le L2 :
  # master_authorized_networks = [
  #   { cidr_block = "203.0.113.10/32", display_name = "admin" },
  # ]
  # GPU optionnel (AISIA v6.14.50) : 8× H100 (a3-highgpu-8g).
  # gpu_pools = {} (défaut) ne crée aucun GPU.
  gpu_pools = {
    local-models = {
      gpu_class     = "h100"
      gpu_count     = 8
      node_count    = 1
      min_nodes     = 0 # mise à l'échelle à zéro quand aucun pod GPU n'est demandé
      max_nodes     = 2
      model_disk_gb = 4000 # 8 GPU : modèles de plusieurs centaines de Go
    }
  }
}

###############################################################################
# L2 — déploiement AISIA (dans votre root module après cet example) :
#
# 1. gcloud container clusters get-credentials aisia-acme \
#      --region europe-west1 --project my-gcp-project
# 2. provider "kubernetes" { config_path = "~/.kube/config" }
# 3. module "aisia_app" { source = "aisia-foundation/cluster/aisia" version = "6.14.50" ... }
###############################################################################

output "kubeconfig_command" {
  value = module.aisia_google_k8s.kubeconfig_command
}

###############################################################################
# L2 GPU (dans votre root module après cet exemple) : profil matériel et
# placement Ollama/vLLM. `aisia_env` transmet AISIA_HARDWARE_PROFILE par extra_env ;
# OLLAMA_CLOUD_HOST, VLLM_CLOUD_URL et VLLM_CLOUD_MODEL sont posés par le module
# d'application (sorties ollama_cloud_url / vllm_cloud_url) quand l'image est renseignée.
#
# module "aisia_app" {
#   source    = "aisia-foundation/cluster/aisia"
#   extra_env = module.aisia_google_k8s.aisia_env
#   ollama_cloud_image = "<image Ollama officielle, tag épinglé>"
#   vllm_cloud_image   = "<image vLLM officielle, tag épinglé>"
#   vllm_cloud_model   = "<modèle à poids ouverts>"
#   gpu_count_per_pod  = 8
# }
###############################################################################

output "aisia_env" {
  description = "À passer à la stack AISIA via extra_env : AISIA_HARDWARE_PROFILE."
  value       = module.aisia_google_k8s.aisia_env
}

output "gpu_pricing_urls" {
  description = "Pages de prix officielles du fournisseur (aucun montant dans le module)."
  value       = module.aisia_google_k8s.gpu_pricing_urls
}
