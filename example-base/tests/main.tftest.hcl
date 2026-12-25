run "default_prefix" {
  command = plan

  assert {
    condition     = output.resource_prefix == "qa-smoke-staging"
    error_message = "Expected default resource_prefix to be qa-smoke-staging."
  }
}

run "prod_override" {
  command = plan

  variables {
    environment  = "prod"
    service_name = "billing"
  }

  assert {
    condition     = output.resource_prefix == "billing-prod"
    error_message = "Expected resource_prefix to be billing-prod."
  }
}
