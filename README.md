# FreeBeerGuard (fbg)
An unbannable, L/FOSS minimal VPN service which is also free as in "free beer"

Free VPN. Through Frankfurt. Forever.

## Setup

1. Go to cloud.oracle.com → Create free account → Get compartment OCID
2. `ssh-keygen -t rsa` → Get your public key
3. Install Terraform → Run this:

```bash
export TF_VAR_compartment_id="<your-compartment-ocid>"
export TF_VAR_ssh_public_key="<your-ssh-public-key>"

terraform init && terraform apply -auto-approve

# Copy/paste the output commands. Done. Import fbg-client.conf to WireGuard.
```

## Destroy

`terraform destroy -auto-approve`
