terraform {
  # Partial configuration: CI passes bucket, region, key=<env>/4-workspace.tfstate.
  backend "s3" {
    use_lockfile = true
  }
}
