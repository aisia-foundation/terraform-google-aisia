# Terraform >= 1.7. Fournisseurs simulés, sans identifiant ni ressource réelle.
mock_provider "google" {}
mock_provider "random" {}

variables {
  org_id      = "acme"
  service_key = "C1"
  node_count  = 2
  project_id  = "test-project"
}

run "capacity_without_gpu" {
  command = plan
  assert {
    condition     = google_container_node_pool.primary.node_count == 2 && length(google_container_node_pool.gpu_pool) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

# État éphémère de terraform test, fournisseurs simulés exclusivement.
run "simulate_provisioning" {
  command = apply
  assert {
    condition     = google_container_node_pool.primary.node_count == 2 && length(google_container_node_pool.gpu_pool) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

run "resize" {
  command = plan
  variables { node_count = 3 }
  assert {
    condition     = google_container_node_pool.primary.node_count == 3
    error_message = "Le redimensionnement doit suivre node_count."
  }
}

run "reject_fractional_capacity" {
  command = plan
  variables { node_count = 1.5 }
  expect_failures = [var.node_count]
}

run "reject_negative_capacity" {
  command = plan
  variables { node_count = -1 }
  expect_failures = [var.node_count]
}

run "normalized_names" {
  command = plan
  assert {
    condition     = google_compute_network.vpc.name == "aisia-acme-c1-vpc" && google_container_cluster.gke.resource_labels.aisia_service == "c1"
    error_message = "Le service C1 doit générer des noms et labels Google en minuscules."
  }
}

run "reject_unrestricted_access" {
  command = plan
  variables { master_authorized_networks = [{ cidr_block = "0.0.0.0/0", display_name = "any" }] }
  expect_failures = [var.master_authorized_networks]
}

run "reject_fractional_gpu_nodes" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", node_count = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_minimum" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", min_nodes = 0.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_maximum" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", max_nodes = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_disk" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", model_disk_gb = 100.5 } }
  }
  expect_failures = [var.gpu_pools]
}
