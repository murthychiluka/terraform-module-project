variable "cidr_block" {
  description = "The CIDR block for the VPC"
  type        = string
}

variable "vpc_name" {
  description = "The name of the VPC"
  type        = string
}
variable "subnet_cidr_block" {
  description = "The CIDR block for the subnet"
  type        = string
}
variable "subnet_name" {
  description = "The name of the subnet"
  type        = string
}
variable "ami" {
  description = "The AMI ID for the EC2 instance"
  type        = string
}
variable "instance_type" {
  description = "The instance type for the EC2 instance"
  type        = string
}
variable "bucket_name" {
  description = "The name of the S3 bucket"
  type        = string
}
variable "instance_name" {
  description = "The name of the EC2 instance"
  type        = string
}
variable "region" {
  description = "The AWS region to deploy resources"
  type        = string
  
}