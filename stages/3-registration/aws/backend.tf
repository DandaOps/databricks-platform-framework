terraform {
  # Partial configuration: CI passes bucket, region, key=account/3-registration/<env>.tfstate.
  backend "s3" {
    use_lockfile = true
  }
}
