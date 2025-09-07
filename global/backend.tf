terraform {
  backend "s3" {
    bucket       = "tf-state-09032025" 
    key          = "aws-mvp/dev/terraform.tfstate"
    region       = "eu-west-2"
    use_lockfile = true
    encrypt        = true
  }
}
