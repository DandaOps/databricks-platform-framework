terraform {
  # Partial configuration: CI passes bucket, region, key=<env>/2-cloud.tfstate.
  backend "s3" {
    use_lockfile = true
  }
}
