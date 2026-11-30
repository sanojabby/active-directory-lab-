# The scenario this lab answers

This page is the brief, not a build step: it is what every later step is measured against. The
first capture — a machine, a network, an address — belongs to [step 1](01-lab-network.md).

## The company

Contoso Manufacturing Ltd makes industrial fittings. It has a plant in Ghent, a sales office in
Brussels, 88 employees and an IT department of two people. Nobody in the company has ever been a
domain administrator, and until this winter nobody needed to be.

The equipment is ordinary: about eighty Windows 10 and 11 laptops, a NAS that holds the shared
folders, a business router from the ISP, and a handful of printers. Everything works, in the sense
that people can do their jobs.

## What is actually wrong

Four things, all of which show up in the same audit finding.

1. **Every laptop has its own local accounts.** When someone joins, a technician creates a local
   user on that one machine. When someone leaves, the laptop is collected — sometimes. Nobody can
   list who has an account on what.
2. **There is one shared local administrator password**, written on a card in the server cupboard,
   known by everyone in IT and, over four years, by a few people who are no longer in IT.
3. **Files are mapped by IP address.** `\\192.168.1.20\finance` is typed into every new machine.
   When the NAS was replaced last year, forty laptops needed a manual fix.
4. **DNS comes from the ISP router.** It resolves the internet well enough and resolves nothing
   inside the company, so no internal service can ever be given a name.

The audit's question was simple: *who can still authenticate, and where?* The company could not
answer it. That is the gap this project closes.

## The trigger

January brings six new employees in one week: two in finance, two in sales, one in operations and
one IT apprentice. Six laptops, six local accounts, six manual file-share mappings, done by two
people who also have to keep the plant running. The hire wave is the moment to stop building
machines by hand.

## Requirements

| # | Requirement | Why it matters |
| --- | --- | --- |
| R1 | One identity per employee, held centrally | The audit question — who can authenticate — must have an answer |
| R2 | Laptops authenticate against that central identity | A leaving employee loses access when the account is disabled, not when the laptop is returned |
| R3 | Internal DNS that also forwards to the internet | Internal services get names; the ISP router stops being a dependency |
| R4 | A hire wave can be provisioned from one file, in minutes | Six people in one week, two IT staff, no typing |
| R5 | Password and lock-screen policy enforced centrally | A shared local admin password is no longer acceptable |
| R6 | Helpdesk can reset a password without domain admin rights | Two people cannot both be domain admins forever |
| R7 | Every step leaves evidence | A build nobody can audit is a rumour, not a system |
| R8 | The design is reproducible on one laptop | No budget, no server room, no Azure subscription |

## Success criteria

The project is finished when all of these are true, and each one is checked in the step that
builds it:

- `dcdiag` reports every test passing on the new domain controller.
- The forward zone `contoso.com` resolves the controller and the client by name, in both directions.
- Six hire accounts exist in the right organisational units, created from one CSV, in under five
  minutes of wall-clock time.
- `jabby` is joined to `contoso.com` and `whoami` on the client returns a `CONTOSO` identity.
- `gpresult` on the client shows the password and lock-screen policy applied.
- A member of the helpdesk group can reset a user's password and cannot do anything else.
- Each of the steps above has one full-screen capture taken inside the lab.

## The lab, and why it is shaped this way

There is no budget for hardware, so the whole company is two VirtualBox guests on one Mac.

| Machine | Role | Specification | Network |
| --- | --- | --- | --- |
| `server` | domain controller + DNS | Windows Server 2022 (64-bit), 8 GB RAM, BIOS firmware | adapter 1 NAT (updates), adapter 2 internal network `az104-vnet`, static `10.0.1.11/24` |
| `jabby` | client workstation | Windows 11 Pro (64-bit), 4 GB RAM, EFI firmware | adapter 1 NAT, adapter 2 internal network `az104-vnet`, static `10.0.1.20/24`, DNS `10.0.1.11` |
| host | hypervisor | macOS, Oracle VirtualBox 7.2 | — |

Three decisions in that table are deliberate:

**An internal network, not bridged.** `az104-vnet` exists only inside the Mac. The domain
controller is never exposed to the home LAN, and there is no DHCP server on it — VirtualBox's
internal network is a switch, not a router with a DHCP service, so both machines carry static
addresses. That detail is written down in [step 8](08-joining-the-client.md) because it cost an
hour there.

**A NAT adapter on both machines.** The internal network cannot reach Microsoft, and a Windows
Server evaluation install that can never activate or patch is a bad habit to build. NAT is the
only path out, and nothing in the domain depends on it.

**One domain controller, on purpose.** A single DC makes every failure visible: if DNS is wrong,
nothing works, and there is no second server to hide behind. That is what a two-person IT
department would actually deploy first.

## Out of scope for this build

Named here so the documentation does not pretend otherwise: a second domain controller and FSMO
placement, a file server role (the NAS stays where it is for now), certificate services, Azure AD
Connect or any hybrid identity, Exchange, and Wi-Fi authentication. The last page of this
documentation lists each of these with what it would add and roughly what it would cost in time.

## Lessons learned

- **Write the scenario before the first VM.** The requirement list above is what decided the order
  of the build: identity first, DNS with it, policy after the client joins, delegation last. Without
  it the lab becomes a tour of Server Manager features.
- **The measurable success criteria are the useful part.** "Build a domain controller" cannot fail
  in a way you can see. "`dcdiag` passes and `gpresult` shows policy" can.
- **Scope is a design decision, not an apology.** Choosing one DC and no file server is what makes
  this reproducible on a laptop in an afternoon; the out-of-scope list is what keeps the repository
  honest about that choice.
