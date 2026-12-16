data "terraform_remote_state" "account" { # 1-account outputs
  backend = "s3"
  config = {
    bucket = local.account.state_bucket
    region = local.account.region
    key    = "account/1-account.tfstate"
  }
}

data "terraform_remote_state" "registration" { # AWS: the workspace is created in 3-registration
  backend = "s3"
  config = {
    bucket = local.account.state_bucket
    region = local.account.region
    key    = "account/3-registration/${var.environment}.tfstate"
  }
}

data "terraform_remote_state" "cloud" { # 2-cloud outputs of this environment
  backend = "s3"
  config = {
    bucket = local.account.state_bucket
    region = local.account.region
    key    = "${var.environment}/2-cloud.tfstate"
  }
}
