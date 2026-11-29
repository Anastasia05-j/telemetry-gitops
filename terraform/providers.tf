provider "kubernetes" {
  config_path    = var.kubeconfig_path
  config_context = var.kube_context # см. kubectl config current-context
}
