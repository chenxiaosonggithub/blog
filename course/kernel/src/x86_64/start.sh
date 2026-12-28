#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# 宿主机运行，来宾使用正常的 DHCP，四张网卡在四个不同的二层网络。
# 在各虚拟机目录执行 bash start.sh，先后顺序不限。
set -euo pipefail

# 内核与虚拟机配置
kernel_version="kernel-for-ai"
code_top_path="/home/chenxiaosong/code"
build_dir="x86_64-build"
build_path="$code_top_path/$kernel_version/$build_dir"
vcpus=4
mem_mib=4096

# 公网 IPv4 反查，留空则关闭反查转发。
ptr_dns=223.5.5.5

# MAC 第五段按 PCI 顺序分配，末段取当前虚拟机目录的编号。
mac_prefix=(00:11:22:33:{44..47})
# 两种模式的网卡、测试网桥和网段一一对应。
bridge=(smbmc1 smbmc2 smbmc3 smbmc4)
subnet=(192.168.54 192.168.55 192.168.56 192.168.57)

usage() {
    cat <<'HELP'
在 root@workspace-fedora 的虚拟机目录执行 bash start.sh
无参数时使用当前目录的 image.qcow2 和可选 raw 盘 1、2，根分区 /dev/vda2。
MAC 和 IP 末段取当前目录 NN.fedora 的两位编号 NN。
启动后由来宾的 DHCP 客户端自动配置网络，不用执行来宾脚本。

默认通过 ens2 联网，smbmc1 的 192.168.54.1 提供默认网关和 DNS。
网卡     交换网络      IP 地址
ens2     smbmc1        192.168.54.NN
ens3     smbmc2        192.168.55.NN
ens4     smbmc3        192.168.56.NN
ens5     smbmc4        192.168.57.NN

--check     仅检查宿主并显示磁盘、网络和内核路径
--snapshot  以临时磁盘快照启动
--private   保留四个测试网段，关闭默认网关、外网和 DNS
切换模式时先正常关闭所有实例，重新启动时应使用同一模式。

宿主需要 KVM、TUN、vhost-net、QEMU 9p 及未被占用的测试网段。
联网需要宿主已开启 IPv4 转发，并允许向默认出口转发流量。
Fedora 可用 dnf install qemu-system-x86 iproute dnsmasq nftables util-linux psmisc
第一个实例建桥并启动专用 DHCP，联网时添加 NAT，最后一个退出时清理。
内核构建路径、CPU 数量和内存大小在脚本开头设置。
正向解析使用宿主的 DNS，公网 IPv4 反查使用脚本开头的 ptr_dns，留空可关闭反查转发。
仅负责启动和网络，不在来宾里启动 ksmbd、设置共享、挂载 CIFS 或传递密码。
HELP
}

die() { printf 'smb-mc: %s\n' "$*" >&2; exit 1; }
case ${1:-} in -h|--help) usage; exit 0 ;; esac
[[ $EUID == 0 ]] || die "请在宿主以 root 执行"
check=0
online=1
extra=()
for arg; do
    case $arg in
        --check) check=1 ;;
        --snapshot) extra=(-snapshot) ;;
        --private) online=0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

workdir=$(pwd -P)
vm_dir=${workdir##*/}
[[ $vm_dir == [0-9][0-9].fedora ]] || die "请在两位编号的 NN.fedora 目录执行"
id=${vm_dir%.fedora}

build_path=$(realpath -e "$build_path") || die "检查 build_path"
kernel=$build_path/arch/x86/boot/bzImage
for tool in ip dnsmasq qemu-system-x86_64 flock fuser; do
    command -v "$tool" >/dev/null || die "缺少 $tool，见 --help"
done
disks=(image.qcow2)
scsi=()
for f in 1 2; do
    [[ -e $f ]] || continue
    disks+=("$f")
    scsi+=(-drive "file=$f,if=none,format=raw,cache=writeback,id=dd_$f"
           -device "scsi-hd,drive=dd_$f,id=disk_$f,logical_block_size=4096,physical_block_size=4096")
done
for f in "$kernel" "${disks[@]}"; do
    [[ -f $f && -s $f && -r $f ]] || die "找不到可读的 $f"
done
for f in /dev/kvm /dev/net/tun /dev/vhost-net; do
    [[ -c $f && -r $f && -w $f ]] || die "无法使用 $f"
done
exec 9<.
flock -n 9 || die "该虚拟机目录已被锁定"
if fuser -s "${disks[@]}"; then die "虚拟机磁盘正在使用"; fi

net=()
for i in "${!bridge[@]}"; do
    tap=wq$id$i
    mac=${mac_prefix[i]}:$id
    net+=(-netdev "tap,id=n$i,ifname=$tap,script=no,downscript=no,vhost=on"
          -device "virtio-net-pci,netdev=n$i,mac=$mac")
    printf 'ens%d  %s -> %s -> %s  %s\n' "$((i+2))" "$mac" "$tap" "${bridge[i]}" "${subnet[i]}.$id"
done
printf 'qemu%s  系统盘 %s\n内核 %s\n' "$id" "$(realpath -e -- image.qcow2)" "$kernel"

# 各虚拟机共享下面的测试网桥和一个只监听这些桥的 dnsmasq。
# 在 /run 下串行化首次创建和末次释放，启动顺序和退出顺序均不受限。
run=/run/qemu-smb-mc
exec 8>>"$run.lock"
flock -x 8

# 仅对 smbmc1 经宿主默认出口发出的流量做 NAT，独立建表以便清理。
setup_nat() {
    nft "$@" -f - <<EOF
create table ip qemu_smb_mc
add chain ip qemu_smb_mc postrouting { type nat hook postrouting priority srcnat; }
add rule ip qemu_smb_mc postrouting iifname "${bridge[0]}" oifname "$uplink" ip saddr ${subnet[0]}.0/24 counter masquerade
EOF
}
nat_handle() {
    nft -a list table ip qemu_smb_mc | awk 'NR == 1 { print $NF }'
}

uplink=
if (( online )); then
    command -v nft >/dev/null || die "缺少 nft，见 --help"
    [[ $(</proc/sys/net/ipv4/ip_forward) == 1 ]] || die "宿主未开启 IPv4 转发，可选 --private"
    uplink=$(ip -4 route show default | awk '{
        for (i = 1; i < NF; i++) if ($i == "dev") { print $(i+1); exit }
    }')
    [[ $uplink =~ ^[a-zA-Z0-9_.-]+$ ]] || die "未找到宿主 IPv4 默认出口"
    printf '默认网关和 DNS  %s.1  NAT 出口 %s\n' "${subnet[0]}" "$uplink"
else
    ptr_dns=
fi
# 共享 DHCP 按同级虚拟机目录预留地址，启动顺序不影响分配。
hosts=()
for dir in ../[1-9][0-9].fedora; do
    [[ -d $dir ]] || continue
    peer=${dir##*/}
    peer=${peer%.fedora}
    for i in "${!bridge[@]}"; do
        hosts+=("--dhcp-host=${mac_prefix[i]}:$peer,id:*,${subnet[i]}.$peer")
    done
done
signature=$(
    printf '%s\n' "${bridge[@]}" "${subnet[@]}" "${hosts[@]}"
    printf 'uplink=%s\nptr=%s\n' "$uplink" "$ptr_dns"
)
dhcp_running() {
    local pid
    read -r pid 2>/dev/null < "$run/pid" || return 1
    [[ $pid =~ ^[1-9][0-9]*$ && -r /proc/$pid/cmdline ]] &&
        grep -sFzxq -- "--pid-file=$run/pid" "/proc/$pid/cmdline"
}

dhcp=(--conf-file=/dev/null --pid-file="$run/pid" --bind-interfaces
      --except-interface=lo --leasefile-ro --dhcp-option=3 --dhcp-option=6)
if (( online )); then
    [[ -z $ptr_dns || $ptr_dns =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || die "检查 ptr_dns 的 IPv4 地址"
    # dnsmasq 自动给请求打上接收接口的标签，只向 ens2 下发网关和 DNS。
    dhcp+=("--dhcp-option=tag:${bridge[0]},3,${subnet[0]}.1"
           "--dhcp-option=tag:${bridge[0]},6,${subnet[0]}.1"
           --bogus-priv "--server=/in-addr.arpa/$ptr_dns")
else
    dhcp+=(--port=0)
fi
if [[ -d $run ]]; then
    [[ -f $run/config && $(<"$run/config") == "$signature" ]] || die "网络模式或参数与运行中的实例不一致，请先正常关闭旧实例再启动"
    dhcp_running || die "专用 DHCP 未运行，请检查 $run"
    [[ ! -e $run/active$id ]] || die "qemu$id 已启动，请检查 $run"
    if (( online )); then
        [[ -s $run/nat && $(<"$run/nat") == "$(nat_handle)" ]] || die "测试网 NAT 表已变更"
    fi
elif (( online )); then
    setup_nat --check
fi
for i in "${!bridge[@]}"; do
    tap=wq$id$i
    [[ ! -e /sys/class/net/$tap ]] || die "$tap 已存在，保留原接口"
    br=${bridge[i]}
    prefix=${subnet[i]}
    if [[ -d $run ]]; then
        [[ -f $run/$br && -d /sys/class/net/$br/bridge &&
           $(<"$run/$br") == "$(<"/sys/class/net/$br/ifindex")" ]] || die "$br 已变更"
    else
        [[ ! -e /sys/class/net/$br ]] || die "已有 $br，拒绝复用"
        routes=$(ip -4 route show table all match "$prefix.0/24")
        if [[ -n $(ip -4 route show table all root "$prefix.0/24") ]] ||
           grep -qvE '^(default |$)' <<< "$routes"; then
            die "$prefix.0/24 与现有路由重叠"
        fi
    fi
    dhcp+=(--interface="$br" --dhcp-range="$prefix.0,static,255.255.255.0,12h")
done
dhcp+=("${hosts[@]}")
dnsmasq --test "${dhcp[@]}"
(( check == 0 )) || exit 0

delete_tap() {
    local dev=$1 index=$2
    [[ -r /sys/class/net/$dev/ifindex && $(<"/sys/class/net/$dev/ifindex") == "$index" ]] || return 0
    ip tuntap del dev "$dev" mode tap || printf '请检查 %s\n' "$dev" >&2
}
declare -A owned=()
cleanup() {
    local dev pid n
    flock -x 8
    for dev in "${!owned[@]}"; do
        delete_tap "$dev" "${owned[$dev]}"
    done
    rm -f "$run/active$id"
    if compgen -G "$run/active[0-9][0-9]" >/dev/null; then return 0; fi
    if [[ -s $run/nat ]]; then
        # 只删除本次创建的表，保留后来替换的同名表。
        nft delete table ip handle "$(<"$run/nat")" || printf '请检查测试网 NAT 表 qemu_smb_mc\n' >&2
    fi
    if dhcp_running; then
        pid=$(<"$run/pid")
        kill "$pid" || :
        for ((n=0; n<30; n++)); do
            dhcp_running || break
            sleep 0.1
        done
    fi
    for n in "${!bridge[@]}"; do
        dev=${bridge[n]}
        [[ -e $run/$dev ]] || continue
        if [[ -r /sys/class/net/$dev/ifindex && $(<"/sys/class/net/$dev/ifindex") == "$(<"$run/$dev")" ]]; then
            if compgen -G "/sys/class/net/$dev/brif/*" >/dev/null; then
                printf '保留仍有端口的网桥 %s\n' "$dev" >&2
            else
                ip link del dev "$dev" type bridge || printf '请检查 %s\n' "$dev" >&2
            fi
        fi
        rm -f "$run/$dev"
    done
    rm -f "$run/config" "$run/pid" "$run/nat"
    rmdir "$run" || printf '请检查 %s\n' "$run" >&2
}

if [[ ! -d $run ]]; then
    mkdir -m 700 "$run"
    trap cleanup EXIT
    printf '%s\n' "$signature" > "$run/config"
    for i in "${!bridge[@]}"; do
        br=${bridge[i]}
        # 固定网桥自身的 MAC，避免 TAP 退出时来宾的 DHCP 服务器邻居项失效。
        ip link add name "$br" address "02:53:4d:42:00:0${br#smbmc}" type bridge
        cat "/sys/class/net/$br/ifindex" > "$run/$br"
        ip addr add "${subnet[i]}.1/24" dev "$br"
        ip link set dev "$br" up
    done
    if (( online )); then
        setup_nat
        nat_handle > "$run/nat"
    fi
    dnsmasq "${dhcp[@]}" 8>&- 9>&-
    dhcp_running || die "无法启动测试网 DHCP"
fi
trap cleanup EXIT
: > "$run/active$id"
for i in "${!bridge[@]}"; do
    tap=wq$id$i
    ip tuntap add dev "$tap" mode tap
    owned[$tap]=$(<"/sys/class/net/$tap/ifindex")
    ip link set dev "$tap" master "${bridge[i]}"
    ip link set dev "$tap" up
done
flock -u 8

qemu-system-x86_64 -name "smb$id" -enable-kvm -cpu host -smp "$vcpus" -m "$mem_mib" \
    -kernel "$kernel" -nographic -vga none \
    -append "nokaslr console=ttyS0 root=/dev/vda2 rw kmemleak=on kernel_version=$kernel_version" \
    "${net[@]}" "${extra[@]}" \
    -virtfs "local,id=kmod_dev,path=$build_path,mount_tag=9p,security_model=none" \
    -device virtio-scsi-pci \
    -drive file=image.qcow2,if=none,format=qcow2,cache=writeback,id=root \
    -device virtio-blk,drive=root,id=d_root \
    "${scsi[@]}"
