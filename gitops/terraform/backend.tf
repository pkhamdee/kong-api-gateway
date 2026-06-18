# Remote state in S3-compatible object storage (the "S3 Storage" box in the diagram).
# Atlantis uses this so plan/apply share one state. Add a lock table/object for safety.
terraform {
  backend "s3" {
    bucket = "kong-tf-state"
    key    = "kong/terraform.tfstate"
    region = "ap-southeast-1"
    # For self-hosted S3 (e.g. MinIO/Nutanix Objects), set a custom endpoint:
    # endpoints = { s3 = "https://objects.example.internal" }
    # use_path_style = true
    # dynamodb_table = "kong-tf-lock"   # state locking
  }
}
