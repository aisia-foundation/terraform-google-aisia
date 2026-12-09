###############################################################################
# terraform-google-aisia/modules/swarm — workers GPU Swarm (GCE).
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
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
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
  # Un worker par (pool, indice) : hostname stable utilisé par cloud-init et par
  # la commande `docker node update`.
  gpu_nodes = merge([
    for pn, p in local.gpu_pools : {
      for i in range(p.node_count) : "${pn}-${i + 1}" => {
        pool          = pn
        hostname      = "${local.name}-gpu-${pn}-${i + 1}"
        profile       = p.profile
        gpu_class     = p.gpu_class
        gpu_count     = p.gpu_count
        vendor        = p.vendor
        spec          = p.spec
        instance_type = p.instance_type
        disk_gb       = p.model_disk_gb + 100
        spot          = p.spot
      }
    }
  ]...)
}

locals {
  gpu_bootstrap = {
    for k, n in local.gpu_nodes : k => templatefile("${path.module}/templates/gpu-bootstrap.sh.tftpl", {
      admin_user = ""
      gpu_class  = n.gpu_class
      gpu_count  = n.gpu_count
      profile    = n.profile
      model_dir  = "/var/lib/aisia/models"
      # Installeur officiel Google : https://cloud.google.com/compute/docs/gpus/install-drivers-gpu
      # Le script peut redémarrer la VM ; le contrôle nvidia-smi final se rejoue alors à la main.
      driver_step = <<-DRV
        mkdir -p /opt/google/cuda-installer
        cd /opt/google/cuda-installer
        curl -fSsL -O https://storage.googleapis.com/compute-gpu-installation-us/installer/latest/cuda_installer.pyz
        python3 cuda_installer.pyz install_driver
      DRV
    })
  }
}

resource "google_compute_instance" "gpu_worker" {
  for_each     = local.gpu_nodes
  name         = each.value.hostname
  machine_type = each.value.instance_type
  zone         = local.zone
  labels       = merge(local.labels, { aisia_role = "gpu-worker", aisia_hardware_profile = each.value.profile })

  boot_disk {
    initialize_params {
      # Ubuntu 24.04 LTS : système testé par l'installeur de pilotes Google.
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      # Disque racine = OS (100 Gio) + disque local des modèles (model_disk_gb).
      size = each.value.disk_gb
      type = var.gpu_disk_type
    }
  }

  # Les types g2/a2/a3 embarquent leurs GPU : pas de bloc guest_accelerator.
  scheduling {
    on_host_maintenance = "TERMINATE"
    automatic_restart   = each.value.spot ? false : true
    provisioning_model  = each.value.spot ? "SPOT" : "STANDARD"
    preemptible         = false
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.subnet.id

    dynamic "access_config" {
      for_each = var.worker_public_ip ? [1] : []
      content {}
    }
  }

  metadata = {
    ssh-keys       = var.ssh_public_key != "" ? "${var.ssh_user}:${var.ssh_public_key}" : null
    startup-script = local.gpu_bootstrap[each.key]
  }

  depends_on = [google_compute_router_nat.nat, terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]
}
