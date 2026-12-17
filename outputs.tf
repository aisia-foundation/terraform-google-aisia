###############################################################################
# terraform-google-aisia — outputs (contrat normalisé substrat GKE).
# Utiliser kubeconfig_command pour peupler le kubeconfig local, puis configurer
# les providers kubernetes/helm du root module et appeler terraform-aisia-cluster.
###############################################################################

output "cluster_id" {
  description = "ID du cluster GKE."
  value       = google_container_cluster.gke.id
}

output "cluster_name" {
  description = "Nom du cluster GKE."
  value       = google_container_cluster.gke.name
}

output "cluster_endpoint" {
  description = "Endpoint du control plane GKE (sensible)."
  value       = google_container_cluster.gke.endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "CA certificate du control plane GKE (base64, sensible)."
  value       = one(google_container_cluster.gke.master_auth[*].cluster_ca_certificate)
  sensitive   = true
}

output "kubeconfig_command" {
  description = "Commande gcloud pour récupérer le kubeconfig du cluster."
  value       = "gcloud container clusters get-credentials ${google_container_cluster.gke.name} --region ${var.region} --project ${var.project_id}"
}

output "region" {
  description = "Région GCP du déploiement."
  value       = var.region
}

output "node_count" {
  description = "Taille du pool de nœuds principal."
  value       = google_container_node_pool.primary.node_count
}

output "gpu_pool_enabled" {
  description = "Un pool GPU a-t-il été provisionné ?"
  value       = var.gpu_enabled
}

output "artifacts_bucket" {
  description = "Bucket GCS d'artefacts."
  value       = google_storage_bucket.artifacts.name
}

output "db_connection_name" {
  description = "Connection name Cloud SQL (vide si non provisionné)."
  value       = var.with_managed_db ? google_sql_database_instance.pg[0].connection_name : ""
}

output "redis_host" {
  description = "Host Memorystore Redis (vide si non provisionné)."
  value       = var.with_managed_cache ? google_redis_instance.cache[0].host : ""
}

###############################################################################
# GPU — profil matériel, liens de prix officiels (aucun montant dans ce module)
###############################################################################
output "aisia_hardware_profile" {
  description = "Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE."
  value       = local.aisia_hardware_profile
}

output "aisia_env" {
  description = "Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU."
  value       = local.aisia_hardware_profile != "" ? { AISIA_HARDWARE_PROFILE = local.aisia_hardware_profile } : {}
}

output "gpu_pools" {
  description = "Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel)."
  value = {
    for n, p in local.gpu_pools : n => {
      profile       = p.profile
      instance_type = p.instance_type
      gpu_count     = p.gpu_count
      vendor        = p.vendor
      vram_gb       = try(p.spec.vram_gb, null)
      node_count    = p.node_count
      doc_url       = try(p.spec.doc_url, null)
      pricing_url   = try(p.spec.pricing_url, null)
    }
  }
}

output "gpu_pricing_urls" {
  description = "Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment."
  value       = { for n, p in local.gpu_pools : n => try(p.spec.pricing_url, null) }
}

output "gpu_model_store_path" {
  description = "Chemin des modèles sur les nœuds GPU (disque local, jamais NFS)."
  value       = "/var/lib/aisia/models"
}
