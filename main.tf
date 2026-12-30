provider "aws" {
  region = "${var.region}"
}

# Create VPC
module "vpc" {
  source      = "./modules/vpc"
  cidr_block  = var.cidr_block
  vpc_name    = var.vpc_name
  subnet_cidr_block = var.subnet_cidr_block
  subnet_name = var.subnet_name
}

# Create EC2 instance inside the VPC
module "ec2" {
  source        = "./modules/ec2-instances"
  ami           = "${var.ami}"
  instance_type = "${var.instance_type}"
  subnet_id     = module.vpc.subnet_id
  
  instance_name = var.instance_name
}

# Create S3 Bucket
module "s3" {
  source      = "./modules/s3-bucket"
  bucket_name = var.bucket_name
}
