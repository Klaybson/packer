#CONFIGURACAO PROVIDER
packer {
  required_plugins {
    vsphere = { source = "github.com/hashicorp/vsphere", version = ">= 1.0.0" }
  }
}

variable "vcenter_password" {
  type      = string
  sensitive = true
}

#ESPECIFICACAO MAQUINA
source "vsphere-iso" "ubuntu" {
  # ESXi standalone
  vcenter_server      = "192.168.1.160"
  username            = "root"
  password            = var.vcenter_password
  insecure_connection = true

  host      = "192.168.1.160"
  datastore = "datastore1"

  # Rede
  network_adapters {
    network      = "VM Network"
    network_card = "vmxnet3"
  }

  # VM
  vm_name       = "ubuntu-template"
  CPUs          = 2
  RAM           = 2048
  guest_os_type = "ubuntu64Guest"

  storage {
    disk_size             = 20480
    disk_thin_provisioned = true
  }

  # ISO no datastore
  iso_paths = ["[datastore1] iso/ubuntu-22.04.5-live-server-amd64.iso"]

  # Autoinstall (cloud-init NoCloud via http/)
  boot_order   = "disk,cdrom"
  boot_wait    = "8s"
  boot_command = [
    "<esc><wait>",
    "e<wait>",
    "<down><down><down><wait>",
    "<end><wait>",
    " autoinstall ds=nocloud-net\\;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/<wait>",
    "<f10>"
  ]
  http_directory = "http"

  # Conexão SSH após instalar
  communicator  = "ssh"
  ssh_username  = "packer"
  ssh_password  = "packer123"
  ssh_timeout   = "40m"

  shutdown_command = "sudo /sbin/shutdown -h now"
}

build {
  name    = "ubuntu-template-build"
  sources = ["source.vsphere-iso.ubuntu"]

  # 1) Cria sudoers NOPASSWD usando sudo -S (só aqui usa a senha)
  provisioner "shell" {
    inline = [
      "echo 'packer123' | sudo -S bash -c \"printf '%s\\n' 'packer ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/90-packer\"",
      "echo 'packer123' | sudo -S bash -c \"chmod 440 /etc/sudoers.d/90-packer && visudo -cf /etc/sudoers.d/90-packer\""
    ]
  }

  # 2) Daqui em diante, sudo já não pede senha
  provisioner "shell" {
    inline = [
      "echo 'Packer conectado por SSH ✅'",
      "sudo apt-get update -y",
      "sudo apt-get install -y open-vm-tools"
    ]
  }
}

