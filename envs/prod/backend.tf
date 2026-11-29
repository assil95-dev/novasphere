terraform {
  backend "s3" {
    # le nom est mis par scripts/bootstrap-backend.sh
    bucket       = "novasphere-tfstate-681085973243"
    key          = "novasphere/prod/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
