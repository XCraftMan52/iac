# truenas: NAS VM on pve-madison (2700X / 48GB), clustered with adams but a
# separate box so GPU trouble on adams can't take storage down.
#
# Host prerequisites (done by hand on pve-madison, not managed here):
#   - BIOS: SVM on, IOMMU on, Power Supply Idle Control = Typical Current Idle
#   - Pool disks are passed through by-id after the first apply, because only
#     root@pam itself (not a token) may attach raw host devices:
#       qm set 200 -scsi1 /dev/disk/by-id/ata-WDC_WD40EFRX-68WT0N0_WD-WCC4E1401696,serial=WD-WCC4E1401696
#     The 4TB is temporary; the 12TB replaces it inside the pool (zpool replace).
#   - Never import the pool on the host: only TrueNAS may touch those disks.
#   - Static IP 10.32.100.6 is set in TrueNAS itself (no cloud-init).

resource "proxmox_download_file" "truenas_iso" {
  content_type = "iso"
  datastore_id = "local"
  node_name    = "pve-madison"
  url          = var.truenas_iso_url
}

resource "proxmox_virtual_environment_vm" "truenas" {
  name = "truenas"
  # Renaming the node later: changing node_name here would destroy and
  # recreate the VM. After the rename, `tofu state rm` this resource and
  # `tofu import proxmox_virtual_environment_vm.truenas madison/200` instead.
  node_name = "pve-madison"
  vm_id     = 200

  machine = "q35"
  bios    = "ovmf"

  # First to boot, and give it time to export shares before anything else starts
  on_boot = true
  startup {
    order    = 1
    up_delay = 60
  }

  cpu {
    cores = 4
    type  = "host"
  }

  memory {
    dedicated = 32768 # no ballooning: ZFS uses spare RAM as read cache (ARC)
  }

  # Enable once TrueNAS is installed and the agent is confirmed running;
  # otherwise the provider waits on it until it times out.
  agent {
    enabled = false
  }

  efi_disk {
    datastore_id      = var.proxmox_storage
    type              = "4m"
    pre_enrolled_keys = false # Secure Boot off
  }

  # Boot disk only; pool disks are attached by hand (see above)
  disk {
    datastore_id = var.proxmox_storage
    interface    = "scsi0"
    size         = 32
    ssd          = true
    discard      = "on"
  }

  cdrom {
    file_id = proxmox_download_file.truenas_iso.id
  }

  network_device {
    bridge = var.proxmox_bridge
  }

  # The default std VGA shows only vertical stripes in the console under OVMF
  vga {
    type = "virtio"
  }

  operating_system {
    type = "l26"
  }

  boot_order = ["scsi0", "ide3"]

  lifecycle {
    # disk: the hand-attached passthrough disks must not be removed on apply
    # cdrom: detach the ISO after install without forcing a rebuild
    ignore_changes = [disk, cdrom]
  }
}
