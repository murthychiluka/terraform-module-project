# Terraform AWS Modules – EC2, VPC & S3

## 1. Introduction

Terraform is an Infrastructure as Code (IaC) tool that allows us to provision and manage cloud infrastructure using configuration files.

In this project, we use Terraform modules to provision the following AWS resources:

- VPC (Virtual Private Cloud)
- Public Subnet
- Internet Gateway
- Route Table
- EC2 Instance
- Security Group
- IAM Role and Instance Profile
- S3 Bucket

### Why Terraform Modules?

Modules help us:
- Reuse infrastructure code.
- Avoid code duplication.
- Organize infrastructure into logical components.
- Maintain infrastructure easily.
- Share modules across multiple projects.
- Standardize infrastructure provisioning.

---

## 2. Terraform Project Architecture

```text
terraform-aws-project/
│
├── backend.tf
├── provider.tf
├── main.tf
├── variables.tf
├── outputs.tf
├── terraform.tfvars
│
└── modules/
    │
    ├── vpc/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── ec2/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    └── s3/
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

### Root Module

The root module is responsible for calling and connecting child modules.

For example:

```hcl
module "vpc" {
  source = "./modules/vpc"
}

module "ec2" {
  source = "./modules/ec2"
}

module "s3" {
  source = "./modules/s3"
}
```

### Child Modules

Each child module manages a specific AWS service.

| Module | Responsibility |
|---|---|
| VPC | Creates networking resources |
| EC2 | Creates compute resources |
| S3 | Creates storage resources |

---

## 3. Understanding Terraform Module Communication

This is one of the most important concepts in Terraform.

Modules communicate through **input variables and output values**.

### Step 1: VPC module creates a subnet

`modules/vpc/main.tf`

```hcl
resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.1.0/24"
}
```

### Step 2: VPC module exposes the subnet ID

`modules/vpc/outputs.tf`

```hcl
output "public_subnet_id" {
  value = aws_subnet.public.id
}
```

### Step 3: Root module receives the output

`main.tf`

```hcl
module "vpc" {
  source = "./modules/vpc"
}
```

### Step 4: Root module passes the subnet ID to EC2

```hcl
module "ec2" {
  source = "./modules/ec2"

  subnet_id = module.vpc.public_subnet_id
}
```

### Step 5: EC2 module receives the input

`modules/ec2/variables.tf`

```hcl
variable "subnet_id" {
  type = string
}
```

And uses it:

```hcl
resource "aws_instance" "main" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  subnet_id     = var.subnet_id
}
```

**Important:** The root module acts as the communication bridge between child modules.

---

## 4. Provider Configuration

`provider.tf`

```hcl
terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = var.common_tags
  }
}
```

Explanation:

- `required_version`: Defines the minimum Terraform version.
- `required_providers`: Specifies the AWS provider.
- `provider`: Configures AWS region.
- `default_tags`: Automatically applies common tags to supported resources.

---

## 5. VPC Module

The VPC module creates:

1. VPC
2. Public Subnet
3. Internet Gateway
4. Route Table
5. Route Table Association

### Important concepts

**VPC:** An isolated virtual network in AWS.

**Subnet:** A smaller network inside the VPC.

**Internet Gateway:** Provides a route between a VPC and the internet.

**Route Table:** Controls where network traffic is directed.

**Route Table Association:** Associates a subnet with a route table.

Example VPC CIDR:

```text
VPC:            10.0.0.0/16
Public Subnet:  10.0.1.0/24
```

---

## 6. EC2 Module

The EC2 module creates:

- EC2 instance
- Security Group
- IAM Role
- IAM Instance Profile
- Encrypted EBS root volume

### Important security practices

**1. IAM Role**

Instead of storing AWS access keys inside an EC2 instance, attach an IAM role.

**2. IMDSv2**

```hcl
metadata_options {
  http_endpoint = "enabled"
  http_tokens   = "required"
}
```

This enforces token-based access to instance metadata.

**3. EBS Encryption**

```hcl
root_block_device {
  volume_type = "gp3"
  encrypted   = true
}
```

**4. AWS Systems Manager**

Attach:

```text
AmazonSSMManagedInstanceCore
```

This allows administrators to connect to EC2 through Systems Manager without exposing SSH port 22.

Note: SSM also requires network connectivity to the Systems Manager endpoints. Private instances can use NAT or suitable VPC endpoints.

---

## 7. S3 Module

The S3 module creates a secure S3 bucket.

### Best practices implemented

**1. Block Public Access**

```hcl
resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
```

**2. Enable Versioning**

Versioning maintains multiple versions of objects.

Benefits:
- Recover deleted objects.
- Recover previous versions.
- Protect against accidental overwrites.

**3. Enable Encryption**

```hcl
sse_algorithm = "AES256"
```

This enables server-side encryption using S3-managed keys.

**4. Lifecycle Management**

Lifecycle policies automatically manage older object versions and help control storage costs.

---

## 8. Terraform Variables

`variables.tf`

Variables make modules reusable.

Example:

```hcl
variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}
```

`terraform.tfvars`

```hcl
aws_region = "ap-south-1"

project_name = "my-devops-project"

instance_type = "t3.micro"

vpc_cidr = "10.0.0.0/16"
```

Instead of hardcoding values in resource blocks, we pass values through variables.

---

## 9. Terraform Outputs

Outputs expose useful information after infrastructure provisioning.

Example:

```hcl
output "instance_id" {
  value = aws_instance.main.id
}
```

Root module:

```hcl
output "ec2_instance_id" {
  value = module.ec2.instance_id
}
```

To display outputs:

```bash
terraform output
```

---

## 10. Remote State Management

Terraform maintains a state file that records the relationship between Terraform configuration and real infrastructure.

By default:

```text
terraform.tfstate
```

For team environments, use remote state stored in an S3 bucket.

Example:

```hcl
terraform {
  backend "s3" {
    bucket       = "my-terraform-state-bucket"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

### Why remote state?

- Centralized state management.
- Team collaboration.
- Prevents concurrent state modifications through locking.
- Supports state version recovery when bucket versioning is enabled.

**Important:** Create the backend bucket before running `terraform init`. Keep it separate from the application S3 bucket.

---

## 11. Terraform Execution Commands

### Initialize

```bash
terraform init
```

Downloads providers and initializes the backend.

### Format

```bash
terraform fmt -recursive
```

Formats Terraform configuration files.

### Validate

```bash
terraform validate
```

Checks Terraform configuration syntax and consistency.

### Plan

```bash
terraform plan
```

Shows what Terraform intends to create, modify, or destroy.

### Apply

```bash
terraform apply
```

Creates AWS infrastructure.

### Output

```bash
terraform output
```

Displays resource outputs.

### Destroy

```bash
terraform destroy
```

Destroys managed infrastructure.

Always review the plan before applying or destroying infrastructure.

---

## 12. Terraform Best Practices

| Area | Best Practice |
|---|---|
| Modules | Separate modules for different services |
| Variables | Avoid hardcoding configuration |
| Outputs | Expose required resource attributes |
| Provider | Pin provider version |
| State | Use remote S3 backend |
| Locking | Use S3 native lock files |
| IAM | Follow least privilege |
| EC2 | Use IAM instance profiles |
| Security | Enforce IMDSv2 |
| EBS | Enable encryption |
| S3 | Block public access |
| Tags | Apply common resource tags |
| Secrets | Use AWS Secrets Manager |
| Validation | Run fmt and validate |
| Security scanning | Use Checkov or TFLint |

### Recommended .gitignore

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
*.tfvars
*.tfvars.json
crash.log
```

Do not commit AWS credentials, secrets, or sensitive variable files.

---

## 13. Important Production Improvements

The example project is a learning foundation. Before using it in production, consider:

1. Create public and private subnets across multiple availability zones.
2. Deploy EC2 instances in private subnets.
3. Use NAT Gateway or VPC endpoints for outbound connectivity.
4. Use SSM instead of public SSH.
5. Add Application Load Balancer.
6. Add Auto Scaling Groups.
7. Use KMS encryption when customer-managed keys are required.
8. Configure S3 logging and appropriate lifecycle policies.
9. Implement separate environments such as dev, QA, and production.
10. Integrate Terraform with GitHub Actions for CI/CD.

### Important EC2 networking note

The learning example creates an EC2 instance without a public IP. Its public subnet route alone does not provide internet access to that instance.

For production, use private subnet routing with NAT or appropriate VPC endpoints, including SSM endpoints.

---

## 14. Interview Questions

**Q1. What is a Terraform module?**

A module is a collection of Terraform configuration files that work together to create and manage infrastructure.

**Q2. What is the difference between root and child modules?**

- Root module: Main Terraform configuration that calls other modules.
- Child module: Reusable module responsible for specific infrastructure.

**Q3. How do two Terraform modules communicate?**

Through input variables and output values, usually connected by the root module.

**Q4. Why do we use outputs?**

To expose resource attributes such as VPC ID, subnet ID, EC2 instance ID, and S3 bucket ARN.

**Q5. Why do we use remote state?**

To centrally store state and support team collaboration.

**Q6. What is Terraform state locking?**

It prevents multiple Terraform operations from modifying the same state simultaneously.

**Q7. Can we reuse the same module for dev and production?**

Yes. Pass different input variables and configuration values to the same reusable module.

**Q8. What is the difference between a resource and a module?**

- Resource: Creates an individual infrastructure object.
- Module: Groups resources into a reusable logical unit.

---

## 15. Summary

In this project, we learned how to:

- Build reusable Terraform modules.
- Provision AWS VPC, EC2, and S3.
- Connect modules using variables and outputs.
- Configure AWS providers.
- Manage Terraform state remotely.
- Apply security best practices.
- Execute Terraform lifecycle commands.

**Key takeaway:**

Terraform modules help us build reusable, maintainable, scalable, and standardized cloud infrastructure using Infrastructure as Code.

**Next learning step:** Extend this project to a multi-AZ VPC architecture with public/private subnets, NAT Gateway, VPC endpoints, and EC2 Auto Scaling.
