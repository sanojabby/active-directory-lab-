# Appendix — the original README

This is the first version of the repository README, kept unchanged for context. It describes the
same build in the order it was originally written; the step-by-step documentation that follows
replaces it with evidence, and corrects the parts that turned out to be wrong.

---

# active-directory-lab-
Building a Windows Server 2022 Active Directory Domain Controller and joining client workstations (VirtualBox &amp; Azure).
# 🛡️ Active Directory Domain Services (AD DS) Infrastructure Lab

## 📌 Project Overview
Designed, built, and verified an enterprise-grade identity and access management infrastructure. This project demonstrates configuring an **Active Directory Domain Controller (AD DS)** and integrated **DNS Server** on-premises via **VirtualBox**, alongside an architectural mapping to **Microsoft Azure IaaS Virtual Machines**.

---

## 🏗️ Architecture Mapping: On-Premises vs. Azure Cloud

| Infrastructure Layer | On-Premises Setup (VirtualBox) | Microsoft Azure Cloud Equivalent |
| :--- | :--- | :--- |
| **Virtualization Host** | macOS (Oracle VirtualBox) | Azure Region / Hypervisor |
| **Domain Controller** | Windows Server VM (`server`) | Azure Windows Server VM (`vm-dc-01`) |
| **Client Workstation** | Windows Workstation (`jabby`) | Azure Windows Client VM (`vm-client-01`) |
| **Network Interface** | VirtualBox Internal Network | Azure Virtual Network (**VNet**) |
| **Subneting** | `10.0.1.0/24` | Azure Subnet (`snet-domain` - `10.0.1.0/24`) |
| **IP Allocation** | Static IPv4 (`10.0.1.10`) | Static Private IP via Azure NIC (`10.0.1.10`) |
| **Active Directory Domain**| `contoso.com` | `contoso.com` |

---

## 🛠️ Step-by-Step Implementation Guide

### Phase 1: Network & Virtual Machine Provisioning

#### 🖥️ On-Premises (VirtualBox)
1. **Network Isolation:** Configured an isolated internal network (`10.0.1.0/24`) to enable secure communication between the server and client virtual machines.
2. **Static IP Configuration:** Configured adapter properties (`ncpa.cpl`) on `server`:
   * **IP Address:** `10.0.1.10`
   * **Subnet Mask:** `255.255.255.0`
3. **Connectivity Verification:** Executed ICMP ping tests between machines to ensure network-layer reachability.

#### ☁️ Azure Cloud Mapping
1. **Resource Group & VNet Creation:** Create a Resource Group (`rg-ad-lab`) and a Virtual Network (`vnet-ad-lab`) with address space `10.0.0.0/16`.
2. **Deploy VMs:** Provision `vm-dc-01` (Windows Server) and `vm-client-01` into subnet `snet-domain` (`10.0.1.0/24`).
3. **Set Static Private IP:** In Azure, IP addresses are handed out by Azure DHCP by default. To set a static IP for a Domain Controller:
   * Navigate to **`vm-dc-01`** $\rightarrow$ **Networking** $\rightarrow$ Click the **Network Interface (NIC)**.
   * Go to **IP configurations** $\rightarrow$ Click `ipconfig1`.
   * Switch Assignment from **Dynamic** to **Static** and set **`10.0.1.10`**.

---

### Phase 2: Active Directory Role Installation

> **Note:** Binary installation inside the Windows Server OS is identical on-premises and in Azure.

1. Launched **Server Manager** on the target Domain Controller.
2. Initiated **Add Roles and Features Wizard**.
3. Installed **Active Directory Domain Services (AD DS)** and **DNS Server** roles along with Remote Server Administration Tools (**RSAT**).

---

### Phase 3: Domain Controller Promotion

1. Triggered the **Active Directory Domain Services Configuration Wizard** via the notification flag in Server Manager.
2. Configured deployment operation: Selected **Add a new forest** and assigned root domain name **`contoso.com`**.
3. Configured **Domain Controller Options**:
   * Set functional levels to Windows Server 2016+.
   * Enabled **Domain Name System (DNS) server** and **Global Catalog (GC)** capabilities.
   * Specified Directory Services Restore Mode (**DSRM**) administrative password.
4. Verified system **Prerequisite Checks** passed and initiated installation.
5. Executed mandatory server reboot upon completion.

---

### Phase 4: Domain Controller Verification

1. Verified successful Active Directory promotion at logon screen:
   $$\mathbf{CONTOSO}\backslash\mathbf{Administrator}$$
2. Logged in using Active Directory Domain Admin credentials.
3. Verified administrative tools (**ADUC**, **DNS Manager**) were fully operational in Server Manager.

---

### Phase 5: Domain Join Configuration (Client Machine)

#### 🖥️ On-Premises (VirtualBox)
1. Logged into client machine **`jabby`**.
2. Opened network interface properties (`ncpa.cpl`).
3. Set **Preferred DNS Server** to **`10.0.1.10`** so `jabby` resolves `contoso.com` via `server`.

#### ☁️ Azure Cloud Mapping
In Azure, **do not** manually set static DNS inside the client OS adapter properties. Instead, configure DNS at the Virtual Network level so Azure DHCP assigns it:
1. Go to **Virtual Networks** in Azure Portal $\rightarrow$ Select `vnet-ad-lab`.
2. Click **DNS servers** under Settings.
3. Change setting from *Default (Azure-provided)* to **Custom**.
4. Enter IP address: **`10.0.1.10`** $\rightarrow$ Click **Save**.
5. Restart the client VM (`vm-client-01`) to pull the updated DNS settings automatically.

#### 🔗 Joining Domain (Both Platforms)
1. On the client machine, open System Properties (`sysdm.cpl`).
2. Click **Change...** $\rightarrow$ Select **Domain** $\rightarrow$ Enter **`contoso.com`**.
3. Authenticate with Domain Admin credentials (`CONTOSO\Administrator`).
4. Confirmed **"Welcome to the contoso.com domain"** popup and rebooted client.

---

## 🎯 Key Takeaways & Learned Skills
* **Identity Infrastructure:** Built an Active Directory forest, domain controller, and authoritative DNS server from scratch.
* **Network Resolution:** Configured client-side DNS parameters to resolve Active Directory domain controllers across subnets.
* **Hybrid & Cloud Readiness:** Understood the technical mapping between traditional on-premises directory services and Azure Virtual Machine IaaS deployments.

<img width="3024" height="4032" alt="image" src="https://github.com/user-attachments/assets/8ef03a8c-2b75-4d38-be3d-475d19a314af" />
