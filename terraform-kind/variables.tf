variable "kubeconfig_path" {
  description = "Chemin du kubeconfig"
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Contexte kubectl (cluster kind)"
  type        = string
  default     = "kind-juice"
}

variable "namespace" {
  type    = string
  default = "juice-shop"
}

variable "image" {
  description = "Docker image for Juice Shop"
  type        = string
  default     = "localhost/juice-shop:devsecops-v2"
}

variable "replicas" {
  type    = number
  default = 1
}