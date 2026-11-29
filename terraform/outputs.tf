output "namespace" {
  description = "Namespace приложения"
  value       = kubernetes_namespace.stand.metadata[0].name
}

output "canary_namespace" {
  description = "Namespace постепенного выпуска"
  value       = kubernetes_namespace.canary.metadata[0].name
}

output "stand_params_configmap" {
  description = "ConfigMap с параметрами варианта"
  value       = "${kubernetes_config_map.stand_params.metadata[0].namespace}/${kubernetes_config_map.stand_params.metadata[0].name}"
}
