# FreeBeerGuard (fbg)
An unbannable, L/FOSS minimal VPN service which is also free as in "free beer"
Highly opinionated. Just works.

Free VPN. Through Frankfurt. Forever.

## Setup
This assumes you know how to install and use wireguard, ssh, and (marginally) terraform in your environment (incl. wsl)  

1. Go to cloud.oracle.com → Create free account → Get compartment OCID
2. `ssh-keygen -t rsa` → Get your public key
3. Install Terraform → Run this:

```bash
export TF_VAR_compartment_id="<your-compartment-ocid>"
export TF_VAR_ssh_public_key="<your-ssh-public-key>"

terraform init && terraform apply -auto-approve

# Copy/paste the output commands.
# Import the resulting fbg-client.conf to WireGuard.
# Or use dynamic SOCKS: ssh -D 8080 ubuntu@<server-ip> + Firefox SOCKS5 localhost:8080
```

**Windows (WSL):**
```powershell
.\fbg.ps1
# Follow prompts.
# Import the resulting fbg-client.conf to (non-WSL) WireGuard.
# Or use dynamic SOCKS: ssh -D 8080 ubuntu@<server-ip> + Firefox SOCKS5 localhost:8080
```
<img width="674" height="449" alt="image" src="https://github.com/user-attachments/assets/4796c019-1f39-4a12-a7fb-ad2ba238c70f" />


## Destroy

`terraform destroy -auto-approve`
