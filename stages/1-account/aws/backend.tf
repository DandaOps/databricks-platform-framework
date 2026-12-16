terraform {
  # Partial configuration: CI passes bucket, region, key=account/1-account.tfstate.
  backend "s3" {
    use_lockfile = true
  }
}
