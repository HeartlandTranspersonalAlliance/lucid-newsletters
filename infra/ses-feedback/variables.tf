variable "aws_region" {
  description = "AWS Region containing the SES identities."
  type        = string
  default     = "us-east-2"
}

variable "listmonk_base_url" {
  description = "Public HTTPS base URL of the Listmonk deployment, without a trailing slash."
  type        = string

  validation {
    condition     = can(regex("^https://[^/]+(?:/.*)?$", var.listmonk_base_url))
    error_message = "listmonk_base_url must be a public HTTPS URL."
  }
}

variable "ses_identities" {
  description = "Verified SES domain and email identities whose bounce and complaint notifications reach Listmonk."
  type        = set(string)
  default = [
    "heartlandta.org",
    "info@heartlandta.org",
    "psychedelickc.org",
    "info@psychedelickc.org",
    "safejourneysanctum.org",
    "info@safejourneysanctum.org",
  ]

  validation {
    condition     = length(var.ses_identities) > 0
    error_message = "At least one verified SES identity is required."
  }
}

variable "topic_name" {
  description = "Name of the Standard SNS topic used for SES feedback."
  type        = string
  default     = "lucid-listmonk-ses-feedback"
}

variable "tags" {
  description = "Tags applied to the feedback infrastructure."
  type        = map(string)
  default = {
    Application = "lucid-newsletters"
    ManagedBy   = "OpenTofu"
  }
}
