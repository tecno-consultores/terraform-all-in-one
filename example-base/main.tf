terraform {
  required_version = ">= 1.7.0"
}

variable "environment" {
  type        = string
  description = "Target deployment environment identifier."
  default     = "staging"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of dev, staging, or prod."
  }
}

variable "service_name" {
  type        = string
  description = "Short lowercase service name for resource tagging."
  default     = "qa-smoke"
}

locals {
  resource_prefix = "${var.service_name}-${var.environment}"
}

output "resource_prefix" {
  description = "Deterministic naming prefix derived from service_name and environment."
  value       = local.resource_prefix
}
