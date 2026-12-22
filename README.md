OWASP Juice Shop — DevSecOps Deployment
This repository contains a DevSecOps project based on OWASP Juice Shop, an intentionally insecure web application used for security education and testing.

The project adds a local deployment workflow using Podman, Kind, Kubernetes and Terraform. The upstream application documentation and complete feature overview are available in the official OWASP Juice Shop repository.
Table of contents
- Project overview
- Technology stack
- Repository structure
- Deployment with Kind, Podman and Terraform
  - Prerequisites
  - Prepare the environment
  - Deploy Juice Shop
  - Verify the deployment
  - Access the application
  - Cleanup
- Terraform configuration
- Troubleshooting
- References
Project overview
The goal of this project is to automate and validate the deployment of OWASP Juice Shop on a local Kubernetes cluster.

The deployment workflow:
1. Uses a locally available Juice Shop container image.
2. Transfers the image from Podman to the Kind cluster.
3. Uses Terraform to manage the Kubernetes namespace, Deployment and Service.
4. Checks that the application becomes ready.
5. Exposes the application locally through Kubernetes port forwarding.
Technology stack
Technology	Purpose
OWASP Juice Shop	Application under test
Podman	Build and manage the local container image
Kind	Run a local Kubernetes cluster
Kubernetes	Orchestrate the application container
Terraform	Provision and update Kubernetes resources
PowerShell	Automate deployment and cleanup on Windows
Repository structure
The relevant project files are organized as follows:
juice-shop-devops/
├── k8s/
├── scripts/
│   ├── package.mjs
│   ├── deploy.ps1
│   └── cleanup.ps1
├── terraform-kind/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── .terraform.lock.hcl
└── README.md
The deploy.ps1 and cleanup.ps1 files should be present in scripts/ before using the commands documented below.
Deployment with Kind, Podman and Terraform
These instructions describe the local Windows PowerShell workflow used for this project.
Prerequisites
Install and make available in PATH:
- Podman
- Kind
- kubectl
- Terraform
- Windows PowerShell
The workflow also expects:
- A Podman machine that can be started.
- An existing Kind cluster named juice, created with the Podman provider.
- The local image localhost/juice-shop:devsecops.
Note: The image tag must refer to the intended project image. Tagging an existing image with a new name does not rebuild or modify its contents.

Prepare the environment
From the repository root, select Podman as the Kind provider:
$env:KIND_EXPERIMENTAL_PROVIDER = "podman"
Start the Podman machine if it is not already running:
podman machine start
Check that Podman is available:
podman info
Check that the Kind cluster exists:
kind get clusters
Check that the required image is available locally:
podman images
The image list should include:
localhost/juice-shop   devsecops
Deploy Juice Shop
Run the deployment script from the repository root:
.\scripts\deploy.ps1
The deployment script is intended to:
- Check the required command-line tools and local image.
- Export the image from Podman and load it into the Kind cluster.
- Initialize Terraform.
- Display and apply the Terraform plan.
- Wait for the Kubernetes Deployment to become ready.
- Display the resulting Pods and Service.
If you need to perform the Terraform steps manually, use:
Set-Location .\terraform-kind
terraform init
terraform plan
terraform apply
Set-Location ..
Verify the deployment
Check the Pods:
kubectl get pods -n juice-shop
Check the Service:
kubectl get service -n juice-shop
Check the Deployment rollout:
kubectl rollout status deployment/juice-shop -n juice-shop
The Juice Shop Pod should show 1/1 in the READY column and Running in the STATUS column.
Access the application
Start port forwarding:
kubectl port-forward -n juice-shop svc/juice-shop 8080:80
Keep this PowerShell window open while using the application, then open:

http://localhost:8080

To stop port forwarding, press Ctrl+C in the PowerShell window.
Cleanup
To remove the Kubernetes resources managed by Terraform, run:
.\scripts\cleanup.ps1
For non-interactive cleanup:
.\scripts\cleanup.ps1 -AutoApprove
Warning: Cleanup runs terraform destroy for the resources in the terraform-kind working directory. It removes the Terraform-managed Kubernetes resources, including the Juice Shop namespace and the resources inside it. It does not delete the Kind cluster or the Podman machine.

Terraform configuration
Terraform configuration is located in terraform-kind/.
- main.tf defines the Kubernetes namespace, Deployment and Service.
- variables.tf defines the Kubernetes context, namespace, image and replica count.
- outputs.tf exposes the namespace and Service name.
- .terraform.lock.hcl records the selected provider versions and should be committed to Git.
The current configuration uses:
image             = var.image
image_pull_policy = "Never"
The default image is:
localhost/juice-shop:devsecops
Because the image is loaded into the Kind node locally, Kubernetes is configured not to pull it from a remote registry.
Troubleshooting
Kind cannot connect to Docker
If Kind tries to connect to Docker Desktop even though the cluster uses Podman, set the provider in the current PowerShell session:
$env:KIND_EXPERIMENTAL_PROVIDER = "podman"
Then retry the Kind command.
Image is not found in the Kind cluster
Confirm the image exists in Podman:
podman images
Export it and load the archive into the existing cluster:
podman save -o "$env:TEMP\juice-shop-devsecops.tar" localhost/juice-shop:devsecops
kind load image-archive "$env:TEMP\juice-shop-devsecops.tar" --name juice
Confirm that the image is visible inside the Kind node:
podman exec juice-control-plane crictl images
Pod is not ready
Inspect the Pod and its events:
kubectl get pods -n juice-shop
kubectl describe pods -n juice-shop
kubectl logs deployment/juice-shop -n juice-shop
References
- OWASP Juice Shop — official repository
- Kind documentation
- Podman documentation
- Kubernetes documentation
- Terraform Kubernetes provider