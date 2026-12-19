terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.33"
    }
  }
}

variable "image" {
  type    = string
  default = "melko-api:local"
}

variable "replicas" {
  type    = number
  default = 2
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "kind-melko"
}

resource "kubernetes_namespace" "melko" {
  metadata { name = "melko-tf" }
}

resource "kubernetes_deployment" "api" {
  metadata {
    name      = "melko-api"
    namespace = kubernetes_namespace.melko.metadata[0].name
    labels    = { app = "melko-api" }
  }
  spec {
    replicas = var.replicas
    selector { match_labels = { app = "melko-api" } }
    template {
      metadata { labels = { app = "melko-api" } }
      spec {
        security_context {
          run_as_non_root = true
          run_as_user     = 10001
        }
        container {
          name              = "api"
          image             = var.image
          image_pull_policy = "IfNotPresent"
          port {
            name           = "http"
            container_port = 8000
          }
          security_context {
            allow_privilege_escalation = false
            read_only_root_filesystem  = true
            capabilities { drop = ["ALL"] }
          }
          resources {
            requests = { cpu = "50m", memory = "64Mi" }
            limits   = { cpu = "250m", memory = "128Mi" }
          }
          liveness_probe {
            http_get {
              path = "/health"
              port = "http"
            }
            period_seconds = 10
          }
          readiness_probe {
            http_get {
              path = "/ready"
              port = "http"
            }
            period_seconds = 5
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "api" {
  metadata {
    name      = "melko-api"
    namespace = kubernetes_namespace.melko.metadata[0].name
  }
  spec {
    selector = { app = "melko-api" }
    port {
      name        = "http"
      port        = 80
      target_port = "http"
    }
  }
}
