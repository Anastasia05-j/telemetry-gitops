locals {
  slug = "${var.student_id}-v${var.variant}"

  labels = {
    "org.bstu.course"     = "RSIOT"
    "org.bstu.variant"    = tostring(var.variant)
    "org.bstu.student.id" = var.student_id
    "org.bstu.slug"       = local.slug
  }

  # Параметры варианта; ALERT_THRESHOLD_C читают поды приложения.
  stand_params = {
    APP_NAME          = var.app_name
    APP_PORT          = tostring(var.app_port)
    APP_REPLICAS      = tostring(var.app_replicas)
    IAC_TOOL          = "terraform"
    VARIANT           = tostring(var.variant)
    ALERT_THRESHOLD_C = tostring(var.alert_threshold_c)
  }
}

# Namespace приложения. Argo CD его не создаёт (CreateNamespace не включён).
resource "kubernetes_namespace" "stand" {
  metadata {
    name   = var.namespace
    labels = local.labels
  }
}

resource "kubernetes_config_map" "stand_params" {
  metadata {
    name      = "${var.app_name}-stand-params"
    namespace = kubernetes_namespace.stand.metadata[0].name
    labels    = local.labels
  }

  data = local.stand_params
}

# Namespace постепенного выпуска (canary) из отдельного infra-репозитория.
resource "kubernetes_namespace" "canary" {
  metadata {
    name   = "${var.namespace}-canary"
    labels = local.labels
  }
}

resource "kubernetes_config_map" "canary_params" {
  metadata {
    name      = "${var.app_name}-stand-params"
    namespace = kubernetes_namespace.canary.metadata[0].name
    labels    = local.labels
  }

  data = local.stand_params
}
