###############################################################################
# terraform-google-aisia — node pools GPU (GKE).
#
# Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids
# ouverts (Ollama, vLLM) — AISIA v6.14.50. Désactivé par défaut : `gpu_pools = {}`
# ne crée aucune ressource.
#
# Catalogue : types d'instance officiels, vérifiés sur la documentation du
# fournisseur le 2026-12-04. Une classe absente chez ce fournisseur est listée dans
# le README ; aucun type non vérifié n'est proposé. Aucun prix n'est stocké ici :
# la sortie `gpu_pricing_urls` renvoie vers la page de prix officielle.
###############################################################################

locals {
  # Source : https://cloud.google.com/compute/docs/gpus (tableaux G2/A2/A3), relue le 2026-12-04.
  #   G2 (L4)          g2-standard-8 (1×) · -24 (2×) · -48 (4×) · -96 (8×)
  #   A2 Standard      a2-highgpu-1g/2g/4g/8g (A100 40 Go)
  #   A2 Ultra         a2-ultragpu-1g/2g/4g/8g (A100 80 Go)
  #   A3 High (H100)   a3-highgpu-1g/2g/4g : Spot ou Flex-start OBLIGATOIRE (spot = true) ; -8g : standard
  #   A3 Ultra (H200)  a3-ultragpu-8g
  # Absent chez Google : A10G, L40S, MI300X.
  gpu_catalog = {
    "l4-x1" = {
      instance_type = "g2-standard-8"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "l4-x2" = {
      instance_type = "g2-standard-24"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "l4-x4" = {
      instance_type = "g2-standard-48"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "l4-x8" = {
      instance_type = "g2-standard-96"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-40g-x1" = {
      instance_type = "a2-highgpu-1g"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 40
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-40g-x2" = {
      instance_type = "a2-highgpu-2g"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 40
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-40g-x4" = {
      instance_type = "a2-highgpu-4g"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 40
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-40g-x8" = {
      instance_type = "a2-highgpu-8g"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 40
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-80g-x1" = {
      instance_type = "a2-ultragpu-1g"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-80g-x2" = {
      instance_type = "a2-ultragpu-2g"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-80g-x4" = {
      instance_type = "a2-ultragpu-4g"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "a100-80g-x8" = {
      instance_type = "a2-ultragpu-8g"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "h100-x1" = {
      instance_type = "a3-highgpu-1g"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = true
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "h100-x2" = {
      instance_type = "a3-highgpu-2g"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = true
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "h100-x4" = {
      instance_type = "a3-highgpu-4g"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = true
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "h100-x8" = {
      instance_type = "a3-highgpu-8g"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
    "h200-x8" = {
      instance_type = "a3-ultragpu-8g"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 141
      requires_spot = false
      doc_url       = "https://cloud.google.com/compute/docs/gpus"
      pricing_url   = "https://cloud.google.com/compute/gpus-pricing"
    }
  }
}

locals {
  gpu_pools = {
    for name, p in var.gpu_pools : name => merge(p, {
      profile       = "${p.gpu_class}-x${p.gpu_count}"
      spec          = lookup(local.gpu_catalog, "${p.gpu_class}-x${p.gpu_count}", null)
      instance_type = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].instance_type, "unsupported-${p.gpu_class}-x${p.gpu_count}")
      vendor        = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].vendor, "nvidia")
      max_nodes     = coalesce(p.max_nodes, max(p.node_count, 1))
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
}

locals {
  # Labels de nœud : le placement des services Ollama et vLLM d'AISIA cible
  # `aisia_ollama_cloud` / `aisia_vllm` ; le profil est lisible par `aisia_hardware_profile`.
  gpu_node_labels = {
    for name, p in local.gpu_pools : name => {
      aisia_pool             = "gpu"
      aisia_gpu              = "yes"
      aisia_gpu_class        = p.gpu_class
      aisia_gpu_count        = tostring(p.gpu_count)
      aisia_gpu_vendor       = p.vendor
      aisia_hardware_profile = p.profile
      aisia_ollama_cloud     = "yes"
      aisia_vllm             = "yes"
    }
  }
}

# Garde : refuse au plan une classe/combinaison absente du catalogue du fournisseur,
# plutôt que de laisser le fournisseur échouer à l'apply.
resource "terraform_data" "gpu_pool_guard" {
  for_each = local.gpu_pools
  input    = each.value.profile

  lifecycle {
    precondition {
      condition     = each.value.spec != null
      error_message = "Pool ${each.key} : le profil ${each.value.profile} n'existe pas chez ce fournisseur. Profils offerts : ${local.gpu_profiles_available}."
    }

    precondition {
      condition     = !try(each.value.spec.requires_spot, false) || each.value.spot
      error_message = "Le profil ${each.value.profile} n'est proposé par le fournisseur qu'en capacité préemptible/flex : positionner spot = true sur le pool ${each.key}."
    }
  }
}

resource "terraform_data" "gpu_primary_guard" {
  count = var.primary_gpu_pool != "" ? 1 : 0
  input = var.primary_gpu_pool

  lifecycle {
    precondition {
      condition     = contains(keys(var.gpu_pools), var.primary_gpu_pool)
      error_message = "primary_gpu_pool = ${var.primary_gpu_pool} n'est pas un pool déclaré dans gpu_pools."
    }
  }
}

locals {
  # Type d'accélérateur GKE par classe (pages GKE « GPU », relues le 2026-12-04).
  gpu_accelerator_types = { "l4" = "nvidia-l4", "a100-40g" = "nvidia-tesla-a100", "a100-80g" = "nvidia-a100-80gb", "h100" = "nvidia-h100-80gb", "h200" = "nvidia-h200-141gb" }
}

resource "google_container_node_pool" "gpu_pool" {
  for_each = local.gpu_pools

  name               = "${local.name}-gpu-${each.key}"
  location           = var.region
  cluster            = google_container_cluster.gke.name
  initial_node_count = each.value.node_count
  node_locations     = length(var.gpu_node_locations) > 0 ? var.gpu_node_locations : null

  node_config {
    machine_type = each.value.instance_type
    # Disque racine = OS (100 Gio) + disque local des modèles (model_disk_gb).
    disk_size_gb = each.value.model_disk_gb + 100
    disk_type    = var.gpu_disk_type
    spot         = each.value.spot
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]

    guest_accelerator {
      type  = local.gpu_accelerator_types[each.value.gpu_class]
      count = each.value.gpu_count

      # GKE installe le pilote NVIDIA sur le nœud (DEFAULT = version par défaut du canal).
      gpu_driver_installation_config {
        gpu_driver_version = "DEFAULT"
      }
    }

    labels = merge(local.labels, local.gpu_node_labels[each.key])

    # Métadonnées du nœud masquées aux pods (Workload Identity).
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    taint {
      key    = "nvidia.com/gpu"
      value  = "present"
      effect = "NO_SCHEDULE"
    }
  }

  # Autoscaler intégré de GKE : min_node_count = 0 permet la mise à l'échelle à zéro.
  autoscaling {
    min_node_count = each.value.min_nodes
    max_node_count = each.value.max_nodes
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  depends_on = [terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]

  lifecycle {
    ignore_changes = [initial_node_count]
  }
}
