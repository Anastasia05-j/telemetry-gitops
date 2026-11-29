# Значения по умолчанию соответствуют варианту 31.

variable "kubeconfig_path" {
  description = "Путь к файлу kubeconfig"
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Контекст kubectl кластера kind"
  type        = string
  default     = "kind-gitops-lab-v31"
}

variable "namespace" {
  description = "Namespace приложения по варианту"
  type        = string
  default     = "gitops31"

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]{0,50}[a-z0-9])?$", var.namespace))
    error_message = "Namespace должен быть допустимым именем DNS длиной не более 52 символов."
  }
}

variable "app_name" {
  description = "Имя приложения по варианту"
  type        = string
  default     = "telemetry"
}

variable "app_port" {
  description = "Порт приложения по варианту"
  type        = number
  default     = 8111
}

variable "app_replicas" {
  description = "Число реплик по варианту"
  type        = number
  default     = 3
}

variable "alert_threshold_c" {
  description = "Порог тревоги сервиса телеметрии, градусы Цельсия"
  type        = number
  default     = 35
}

variable "student_id" {
  type    = string
  default = "230267"
}

variable "variant" {
  type    = number
  default = 31
}
