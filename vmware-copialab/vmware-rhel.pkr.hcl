# clone-esxi.pkr.hcl — ESXi standalone + root + govc

packer {
  required_plugins {}
}

variable "vcenter_password" {
  type      = string
  sensitive = true
}

variable "esxi_host" {
  type    = string
  default = "192.168.1.160"
}

variable "datastore" {
  type    = string
  default = "datastore1"
}

variable "template_name" {
  type    = string
  default = "ubuntu-template"
}

variable "vm_name" {
  type    = string
  default = "ubuntu-clone01"
}

# nome do .vmx dentro da pasta do template (ajuste se diferente)
variable "vmx_name" {
  type    = string
  default = "ubuntu-template.vmx"
}

# caminho do binário govc (ajuste se precisar)
variable "govc_bin" {
  type    = string
  default = "govc" # ex.: /opt/homebrew/bin/govc
}

source "null" "local" {
  communicator = "none"
}

build {
  name    = "clone-esxi"
  sources = ["source.null.local"]

  provisioner "shell-local" {
    inline = [<<-EOT
      set -euo pipefail

      export GOVC_URL="https://${var.esxi_host}"
      export GOVC_USERNAME="root"
      export GOVC_PASSWORD="${var.vcenter_password}"
      export GOVC_INSECURE=1

      command -v ${var.govc_bin} >/dev/null || { echo "govc não encontrado no PATH"; exit 127; }

      SRC="[${var.datastore}] ${var.template_name}"
      DST="[${var.datastore}] ${var.vm_name}"
      VMX_REL="${var.vmx_name}"

      echo "Removendo VM existente (se houver)..."
      ${var.govc_bin} vm.info -e "${var.vm_name}" >/dev/null 2>&1 && {
        ${var.govc_bin} vm.power -off "${var.vm_name}" || true
        ${var.govc_bin} vm.destroy   "${var.vm_name}" || true
      } || true

      echo "Se a pasta de destino existir, mover para backup..."
      if ${var.govc_bin} datastore.ls "$DST" >/dev/null 2>&1; then
        TS="$(date +%s)"
        BAK="[${var.datastore}] ${var.vm_name}.backup.$TS"
        ${var.govc_bin} datastore.mv "$DST" "$BAK"
      fi

      echo "Desligando VM base (se estiver ligada)..."
      ${var.govc_bin} vm.power -off "${var.template_name}" || true

      echo "Copiando diretório do template -> destino (sem criar destino antes)..."
      ${var.govc_bin} datastore.cp "$SRC" "$DST"

      echo "Registrando VM a partir do .vmx copiado..."
      ${var.govc_bin} vm.register -name="${var.vm_name}" "$DST/${var.vmx_name}"

      echo "Ligando VM clonada..."
      ${var.govc_bin} vm.power -on -wait "${var.vm_name}"

      echo "Verificando pergunta 'moved or copied'..."
      for i in 1 2 3 4 5; do
        Q="$(${var.govc_bin} vm.question -vm "${var.vm_name}" || true)"
        echo "$Q" | grep -qi "No unanswered questions" && { echo "Sem perguntas pendentes."; break; }
        if echo "$Q" | grep -qi "msg.uuid.altered"; then
          echo "Respondendo: copied"
          ${var.govc_bin} vm.question -vm "${var.vm_name}" -answer copied || true
          break
        fi
        sleep 2
      done

      echo "Clone finalizado: ${var.vm_name}"
    EOT
    ]
  }
}
