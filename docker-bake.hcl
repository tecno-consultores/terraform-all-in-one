variable "BASE_IMAGE_NAME" {
  default = "sinfallas/base-terraform"
}

variable "ALLINONE_IMAGE_NAME" {
  default = "sinfallas/terraform-all-in-one"
}

variable "TERRAFORM_MINOR" {
  default = "1.17"
}

variable "BUILD_DATE" {
  default = ""
}

variable "HOST_PLATFORM" {
  default = "linux/amd64"
}

variable "PLATFORMS" {
  default = "linux/arm64,linux/amd64"
}

group "default" {
  targets = ["validate-base"]
}

target "_base_common" {
  context    = "."
  dockerfile = "Dockerfile-base"
  pull       = true
  args = {
    BUILD_DATE = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
}

target "validate-base" {
  inherits  = ["_base_common"]
  platforms = [HOST_PLATFORM]
  tags      = ["${BASE_IMAGE_NAME}:validate-${TERRAFORM_MINOR}"]
  output    = ["type=docker,compression=uncompressed"]
}

target "validate-base-arm64" {
  inherits  = ["_base_common"]
  platforms = ["linux/arm64"]
  tags      = ["${BASE_IMAGE_NAME}:validate-arm64-${TERRAFORM_MINOR}"]
  output    = ["type=docker,compression=uncompressed"]
}

target "release-base" {
  inherits  = ["_base_common"]
  platforms = split(",", PLATFORMS)
  tags = [
    "${BASE_IMAGE_NAME}:${TERRAFORM_MINOR}",
    "${BASE_IMAGE_NAME}:stable",
    "${BASE_IMAGE_NAME}:latest",
  ]
}

target "release-allinone" {
  context    = "."
  dockerfile = "Dockerfile"
  pull       = true
  platforms  = split(",", PLATFORMS)
  args = {
    BUILD_DATE = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
  tags = ["${ALLINONE_IMAGE_NAME}:latest"]
}
