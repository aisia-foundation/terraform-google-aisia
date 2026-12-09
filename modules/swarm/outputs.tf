output "manager_ip" {
  description = "IP publique du manager Swarm (IP privée si manager_public_ip = false)."
  value = (
    var.manager_public_ip
    ? google_compute_instance.manager.network_interface[0].access_config[0].nat_ip
    : google_compute_instance.manager.network_interface[0].network_ip
  )
}

output "manager_private_ip" {
  description = "IP privée du manager (advertise-addr Swarm, rebond SSH vers les workers privés)."
  value       = google_compute_instance.manager.network_interface[0].network_ip
}

output "worker_ips" {
  description = "IPs des workers Swarm : publiques si worker_public_ip = true, privées sinon (défaut)."
  value = [
    for w in google_compute_instance.worker :
    var.worker_public_ip ? w.network_interface[0].access_config[0].nat_ip : w.network_interface[0].network_ip
  ]
}

output "region" {
  description = "Région GCP du déploiement."
  value       = var.region
}

output "node_count" {
  description = "Nombre de workers provisionnés (hors manager)."
  value       = var.node_count
}

output "join_note" {
  description = "Rappel : le join des workers utilise le token du manager (post-apply, worker T7)."
  value       = "docker swarm join-token worker -q  # sur le manager, puis join sur chaque worker"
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

output "gpu_worker_ips" {
  description = "IPs publiques (null si worker_public_ip = false) des workers GPU Swarm, par nœud."
  value       = { for k, w in google_compute_instance.gpu_worker : k => try(w.network_interface[0].access_config[0].nat_ip, null) }
}

output "gpu_swarm_label_commands" {
  description = "À exécuter sur un manager Swarm APRÈS le join de chaque worker GPU : pose les étiquettes de nœud (node.labels.*) qui pilotent le placement des services Ollama et vLLM d'AISIA."
  value = {
    for k, n in local.gpu_nodes : k => join(" ", [
      "docker node update",
      "--label-add aisia.gpu=yes",
      "--label-add aisia.gpu_class=${n.gpu_class}",
      "--label-add aisia.gpu_count=${n.gpu_count}",
      "--label-add aisia.gpu_vendor=${n.vendor}",
      "--label-add aisia.hardware_profile=${n.profile}",
      "--label-add aisia.ollama_cloud=yes",
      "--label-add aisia.vllm=yes",
      n.hostname,
    ])
  }
}
