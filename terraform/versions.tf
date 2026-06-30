terraform {
  required_version = ">= 1.5.0"

  required_providers {
    signalfx = {
      source  = "splunk-terraform/signalfx"
      version = ">= 9.0.0"
    }
  }
}
