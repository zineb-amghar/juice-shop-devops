# OWASP Juice Shop – DevSecOps Deployment

## 1. Project Overview

This repository contains a DevSecOps project based on OWASP Juice Shop, an intentionally insecure web application designed for security education and testing.

The project automates the local deployment of OWASP Juice Shop using Podman, Kind, Kubernetes and Terraform.

The deployment uses a customized Docker image:

`localhost/juice-shop:devsecops-v2`

## 2. Technology Stack

| Technology | Role |
|---|---|
| Podman | Container management |
| Kind | Local Kubernetes cluster |
| Kubernetes | Container orchestration |
| Terraform | Infrastructure automation |
| PowerShell | Deployment and cleanup automation |
| Newman | API testing |
| Trivy | Container image security scanning |
| Jenkins | CI/CD automation |

## 3. Repository Structure

```text
juice-shop-devops/
│
├── scripts/
│   ├── deploy.ps1
│   └── cleanup.ps1
│
├── terraform-kind/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── .terraform.lock.hcl
│
├── k8s/
├── README.md
└── .gitignore
```

## 4. Prerequisites

The following tools must be installed:

- Podman
- Kind
- kubectl
- Terraform
- PowerShell

## 5. Prepare the Environment

### 5.1 Start Podman

```powershell
podman machine start
```

### 5.2 Configure Kind to use Podman

```powershell
$env:KIND_EXPERIMENTAL_PROVIDER = "podman"
```

### 5.3 Verify the Kind cluster

```powershell
kind get clusters
kubectl get nodes
```

The cluster used in this project is named `juice`.

## 6. Import the Juice Shop V2 Image

Load the customized image into Podman:

```powershell
podman load -i .\juice-shop-v2.tar
```

Verify the image:

```powershell
podman images
```

Expected image:

```text
localhost/juice-shop:devsecops-v2
```

## 7. Load the Image into Kind

Export the image:

```powershell
podman save -o "$env:TEMP\juice-shop-v2.tar" localhost/juice-shop:devsecops-v2
```

Load it into the Kind cluster:

```powershell
kind load image-archive "$env:TEMP\juice-shop-v2.tar" --name juice
```

Verify that the image is available inside the Kind node:

```powershell
podman exec juice-control-plane crictl images
```

## 8. Deploy Juice Shop with Terraform

The Terraform configuration is located in `terraform-kind/`.

The default image is configured in `variables.tf`:

```hcl
variable "image" {
  description = "Docker image for Juice Shop"
  type        = string
  default     = "localhost/juice-shop:devsecops-v2"
}
```

### Automated deployment

From the project root, execute:

```powershell
.\scripts\deploy.ps1
```

The deployment script performs the following operations:

1. Checks the required tools.
2. Verifies Podman availability.
3. Checks the local Juice Shop V2 image.
4. Loads the image into the Kind cluster.
5. Configures the Kubernetes context.
6. Initializes Terraform.
7. Executes Terraform plan.
8. Applies the Terraform configuration.
9. Waits for the Kubernetes Deployment to become ready.
10. Displays Pods and Services.

### Manual Terraform deployment

Alternatively:

```powershell
cd terraform-kind

terraform init
terraform plan
terraform apply
```

## 9. Verify the Deployment

Check the Kubernetes Pods:

```powershell
kubectl get pods -n juice-shop
```

Check the Service:

```powershell
kubectl get svc -n juice-shop
```

Check the Deployment:

```powershell
kubectl get deployment -n juice-shop
```

Check the rollout:

```powershell
kubectl rollout status deployment/juice-shop -n juice-shop
```

Expected result:

- Pod status: `Running`
- Pod readiness: `1/1`
- Service: `juice-shop`
- Service type: `ClusterIP`

## 10. Access the Application

Start port forwarding:

```powershell
kubectl port-forward -n juice-shop svc/juice-shop 8080:80
```

Open the application in your browser:

http://localhost:8080

Keep the PowerShell terminal running while accessing the application.

## 11. Cleanup

To remove the Kubernetes resources managed by Terraform:

```powershell
.\scripts\cleanup.ps1
```

The script asks for confirmation before destroying the resources.

To skip confirmation:

```powershell
.\scripts\cleanup.ps1 -AutoApprove
```

The cleanup script removes the Terraform-managed Kubernetes resources but does not delete the Kind cluster or Podman machine.

## 12. Troubleshooting

### Podman machine is not running

```powershell
podman machine start
podman info
```

### Kind cannot find the image

Make sure the Podman provider is configured:

```powershell
$env:KIND_EXPERIMENTAL_PROVIDER = "podman"
```

Then reload the image:

```powershell
podman save -o "$env:TEMP\juice-shop-v2.tar" localhost/juice-shop:devsecops-v2

kind load image-archive "$env:TEMP\juice-shop-v2.tar" --name juice
```

### Check Pod status

```powershell
kubectl describe pods -n juice-shop
kubectl get pods -n juice-shop
```

### Check application logs

```powershell
kubectl logs deployment/juice-shop -n juice-shop
```

## 13. Conclusion

The project provides an automated local deployment workflow for OWASP Juice Shop using Podman, Kind, Kubernetes and Terraform.

The customized V2 image is imported into Podman, loaded into the Kind cluster and deployed through Terraform.

PowerShell scripts automate deployment and cleanup, making the workflow easier to reproduce and validate.

The deployment is verified through Kubernetes resource checks and application accessibility.

## 14. Official References

- OWASP Juice Shop: https://owasp.org/www-project-juice-shop/
- Podman: https://podman.io/
- Kind: https://kind.sigs.k8s.io/
- Kubernetes: https://kubernetes.io/docs/
- Terraform: https://developer.hashicorp.com/terraform/docs
