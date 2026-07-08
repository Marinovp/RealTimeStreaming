provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile # must match the profile you configured

  default_tags {
    tags = {
      Project   = "real-time-streaming"
      ManagedBy = "terraform"
    }
  }
}
