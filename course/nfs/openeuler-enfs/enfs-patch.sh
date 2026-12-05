openeuler_path=/home/chenxiaosong/code/openeuler-kernel
openeuler_patch_path=${openeuler_path}/enfs-patch/

if [ $# -ne 1 ]; then
	echo "用法: bash $0 <revert/format-patch/no-action>"
	exit 1
fi

if [[ ! -d "${openeuler_path}" ]]; then
	echo "openeuler内核仓库不存在"
	exit
fi

operation=$1

enfs_patch_array=(
	46d527053970 # 2026-11-25 2026-11-24 nfs/enfs: protect transport switches while installing iterator policies ChenXiaoSong <chenxiaosong@kylinos.cn>
	d43687ee89d9 # 2026-11-25 2026-11-24 nfs/enfs: preallocate client root records before taking the cache lock ChenXiaoSong <chenxiaosong@kylinos.cn>
	399e984fd352 # 2026-11-25 2026-11-24 nfs/enfs: prepare shard updates to retry NLM recovery ChenXiaoSong <chenxiaosong@kylinos.cn>
	12c80f188b42 # 2026-11-24 2026-11-24 nfs/enfs: consume each destination address once when matching mounts ChenXiaoSong <chenxiaosong@kylinos.cn>
	de22a6c42f82 # 2026-11-24 2026-11-24 nfs/enfs: reject inactive lifview responses ChenXiaoSong <chenxiaosong@kylinos.cn>
	a32d8900782c # 2026-11-25 2026-11-24 nfs/enfs: check client readiness before accessing DNS state ChenXiaoSong <chenxiaosong@kylinos.cn>
	6c9504af1a3d # 2026-11-24 2026-11-24 nfs/enfs: refresh the valid entry count when updating a shard view ChenXiaoSong <chenxiaosong@kylinos.cn>
	23d8a32f20af # 2026-11-24 2026-11-24 nfs/enfs: preserve the main transport while pruning remount paths ChenXiaoSong <chenxiaosong@kylinos.cn>
	fdd067034cde # 2026-11-24 2026-11-24 nfs/enfs: remove obsolete remote paths without explicit local addresses ChenXiaoSong <chenxiaosong@kylinos.cn>
	25517c1178a9 # 2026-11-24 2026-11-24 nfs/enfs: respect the supported automatic local address limit ChenXiaoSong <chenxiaosong@kylinos.cn>
	730fad4fcf7b # 2026-11-24 2026-11-24 nfs/enfs: compact bookkeeping for probes without local addresses ChenXiaoSong <chenxiaosong@kylinos.cn>
	0b01d77fde26 # 2026-11-24 2026-11-24 nfs/enfs: compact bookkeeping for local and remote probe pairs ChenXiaoSong <chenxiaosong@kylinos.cn>
	15157eaac152 # 2026-11-24 2026-11-24 nfs/enfs: sort complete DNS records with the kernel sorter ChenXiaoSong <chenxiaosong@kylinos.cn>
	3eeea13ad6c8 # 2026-11-24 2026-11-24 nfs/enfs: keep address lengths paired during duplicate reordering ChenXiaoSong <chenxiaosong@kylinos.cn>
	80c228ffdcc3 # 2026-11-24 2026-11-24 nfs/enfs: reset removed IP filters and terminate configuration reads ChenXiaoSong <chenxiaosong@kylinos.cn>
	22a610f690c2 # 2026-11-24 2026-11-24 nfs/enfs: detect exactly truncated proc directory names ChenXiaoSong <chenxiaosong@kylinos.cn>
	3c50ec7f4404 # 2026-11-24 2026-11-24 nfs/enfs: require space for the full hexadecimal UUID ChenXiaoSong <chenxiaosong@kylinos.cn>
	ae08a0ee2af3 # 2026-11-25 2026-11-24 nfs/enfs: allocate ping release records atomically ChenXiaoSong <chenxiaosong@kylinos.cn>
	0d8b3b8b1ab0 # 2026-11-25 2026-11-24 nfs/enfs: allocate lookupcache release records atomically ChenXiaoSong <chenxiaosong@kylinos.cn>
	a8ccffe2b1a4 # 2026-11-25 2026-11-24 nfs/enfs: complete shard updates before releasing the RPC client ChenXiaoSong <chenxiaosong@kylinos.cn>
	2cfdaa0d3b17 # 2026-11-24 2026-11-24 nfs/enfs: stop UUID debug lookup on invalid input or shard index ChenXiaoSong <chenxiaosong@kylinos.cn>
	28ee1b3daea6 # 2026-11-24 2026-11-24 nfs/enfs: reserve space for the file handle debug terminator ChenXiaoSong <chenxiaosong@kylinos.cn>
	77f2d3df819e # 2026-11-24 2026-11-24 nfs/enfs: drain shard check work before freeing the route cache ChenXiaoSong <chenxiaosong@kylinos.cn>
	c4811250bc09 # 2026-11-24 2026-11-24 nfs/enfs: handle an empty shard view list during route lookup ChenXiaoSong <chenxiaosong@kylinos.cn>
	57fdf6999f75 # 2026-11-24 2026-11-24 nfs/enfs: release client list locks on shard check allocation failure ChenXiaoSong <chenxiaosong@kylinos.cn>
	fa85d0ba0dbb # 2026-11-24 2026-11-24 nfs/enfs: reject link and mount counter underflow ChenXiaoSong <chenxiaosong@kylinos.cn>
	203b973d6a88 # 2026-11-24 2026-11-24 nfs/enfs: release candidate transports when selection allocation fails ChenXiaoSong <chenxiaosong@kylinos.cn>
	03266a711fad # 2026-11-24 2026-11-24 nfs/enfs: compare ping timestamps in milliseconds ChenXiaoSong <chenxiaosong@kylinos.cn>
	51f96eddfe81 # 2026-11-24 2026-11-24 nfs/enfs: initialize address buffers before parsing path addresses ChenXiaoSong <chenxiaosong@kylinos.cn>
	75528106fec7 # 2026-11-24 2026-11-24 nfs/enfs: unwind initialized subsystems when RPC setup fails ChenXiaoSong <chenxiaosong@kylinos.cn>
	a7cd61330c21 # 2026-11-24 2026-11-24 nfs/enfs: reject transport probes without an ENFS context ChenXiaoSong <chenxiaosong@kylinos.cn>
	95ab5f6c3ac3 # 2026-11-24 2026-11-24 nfs/enfs: unwind shard resources after initialization failures ChenXiaoSong <chenxiaosong@kylinos.cn>
	0be5df75d840 # 2026-11-24 2026-11-24 nfs/enfs: release the DNS workqueue when thread creation fails ChenXiaoSong <chenxiaosong@kylinos.cn>
	519d9952a00d # 2026-11-24 2026-11-24 nfs/enfs: complete mount probes when RPC submission fails ChenXiaoSong <chenxiaosong@kylinos.cn>
	82c3bcd48c9b # 2026-10-23 2026-10-23 nfs/enfs: release RPC references after DNS work ZhangGuoDong <zhangguodong@kylinos.cn>
	a0ef9a9bbf7c # 2026-10-23 2026-10-23 nfs/enfs: free multipath client subobjects ZhangGuoDong <zhangguodong@kylinos.cn>
	5234d7a8e4db # 2026-10-23 2026-10-23 nfs/enfs: unlock RCU on missing transport context ZhangGuoDong <zhangguodong@kylinos.cn>
	205ba411df08 # 2026-10-23 2026-10-23 nfs/enfs: stop DNS work setup after refcount failure ZhangGuoDong <zhangguodong@kylinos.cn>
	6fd9f643d151 # 2026-10-23 2026-10-23 nfs/enfs: assign slots for periodic DNS refresh ZhangGuoDong <zhangguodong@kylinos.cn>
	4d08e906a4f4 # 2026-10-23 2026-10-23 nfs/enfs: free replaced DNS mount options ZhangGuoDong <zhangguodong@kylinos.cn>
	a7c4d14bf8a9 # 2026-10-23 2026-10-23 nfs/enfs: log NFSD links and allow runtime export debug toggling ZhangGuoDong <zhangguodong@kylinos.cn>
	1bcfbf4d1298 # 2026-10-15 2025-12-18 nfs/enfs: wrap some functions and patch formatting ZhangGuoDong <zhangguodong@kylinos.cn>
	97e15adec684 # 2026-10-14 2026-10-14 nfs/enfs: preserve iostat locks when resetting counters ZhangGuoDong <zhangguodong@kylinos.cn>
	4bf2c1cde9ae # 2026-10-14 2026-10-14 nfs/enfs: validate LS cache lookup results ZhangGuoDong <zhangguodong@kylinos.cn>
	23ed373361e6 # 2026-10-14 2026-10-14 nfs/enfs: stop lookup cache work after reference failure ZhangGuoDong <zhangguodong@kylinos.cn>
	f963f4c7660c # 2026-10-14 2026-10-14 nfs/enfs: validate extended RPC reply counts ZhangGuoDong <zhangguodong@kylinos.cn>
	466cdb558c35 # 2026-10-13 2026-09-10 nfs/enfs: pin main transport to its local address ZhangGuoDong <zhangguodong@kylinos.cn>
	ae0e9e4bf804 # 2026-10-08 2026-10-08 nfs/enfs: test recovered path state transitions ZhangGuoDong <zhangguodong@kylinos.cn>
	ad9bfd2d081b # 2026-10-08 2026-10-08 nfs/enfs: keep recovered path normal below reconnect limit ZhangGuoDong <zhangguodong@kylinos.cn>
	538f280e8c36 # 2026-10-08 2026-09-09 nfs/enfs: fix proc path local address after link down ZhangGuoDong <zhangguodong@kylinos.cn>
	b46237072d12 # 2025-10-16 2025-09-28 nfs/enfs: cleanups in pm_set_path_state() ChenXiaoSong <chenxiaosong@kylinos.cn>
	456df8f077c4 # 2025-10-16 2025-09-29 nfs/enfs: prefer normal rpc transport over unstable one ChenXiaoSong <chenxiaosong@kylinos.cn>
	1c9eb515727c # 2025-10-16 2025-09-28 nfs/enfs: introduce reconnect time KUnit tests ChenXiaoSong <chenxiaosong@kylinos.cn>
	e961e79037be # 2025-10-16 2025-09-28 nfs/enfs: set PM_STATE_UNSTABLE if path is unstable ChenXiaoSong <chenxiaosong@kylinos.cn>
	9220b0cf32cf # 2025-10-16 2025-09-28 nfs/enfs: introduce enum PM_STATE_UNSTABLE ChenXiaoSong <chenxiaosong@kylinos.cn>
	9b3a7b07e0df # 2025-09-22 2025-09-22 nfs/enfs: remove duplicate EOPNOTSUPP definition ChenXiaoSong <chenxiaosong@kylinos.cn>
	5797e07079ce # 2025-09-22 2025-09-18 nfs/enfs: remove enfs_tp_common.h ChenXiaoSong <chenxiaosong@kylinos.cn>
	2ce743a252aa # 2025-09-22 2025-09-14 nfs/enfs: remove ping_execute_workq_lock ChenXiaoSong <chenxiaosong@kylinos.cn>
	8f2393a3b9b0 # 2025-09-22 2025-09-14 nfs/enfs: remove lookupcache_workq_lock ChenXiaoSong <chenxiaosong@kylinos.cn>
	6887a78ae29e # 2025-09-22 2025-09-14 nfs/enfs: remove redundant flush_workqueue() before destroy_workqueue() ChenXiaoSong <chenxiaosong@kylinos.cn>
	965d05feb591 # 2025-09-22 2025-09-18 nfs/enfs: return more nuanced error in NfsExtendProcInfoExtendEncode() and NfsExtendProcInfoExtendDecode() ChenXiaoSong <chenxiaosong@kylinos.cn>
	d2f0e013f9f8 # 2025-09-22 2025-09-18 nfs/enfs: handle error returned by NfsExtendProcInfoExtendEncode() ChenXiaoSong <chenxiaosong@kylinos.cn>
	ba6ad67f35cf # 2025-09-22 2025-09-18 nfs/enfs: fix possible null-ptr-deref in exten_call.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	b6300d7bb68a # 2025-09-22 2025-09-18 nfs/enfs: free memory uniformly at the end of function in exten_call.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	b31506834cd7 # 2025-09-22 2025-09-18 nfs/enfs: fix possible memory leak in exten_call.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	c83bfa180d2e # 2025-09-22 2025-09-16 nfs/enfs: reload config when re-adding enfs module ZhangGuoDong <zhangguodong@kylinos.cn>
	01f8a9007306 # 2025-09-22 2025-09-11 nfs/enfs: recreate shard info when re-adding enfs module ChenXiaoSong <chenxiaosong@kylinos.cn>
	960de6c02b85 # 2025-09-05 2025-09-04 nfs/enfs: remove duplicate definitions ChenXiaoSong <chenxiaosong@kylinos.cn>
	22519a440ab8 # 2025-09-05 2025-09-01 nfs/enfs: fix some cleanup issues ChenXiaoSong <chenxiaosong@kylinos.cn>
	96155a2ffed0 # 2025-09-05 2025-09-05 nfs/enfs: fix finding root uuid issue ChenXiaoSong <chenxiaosong@kylinos.cn>
	0fbb6e383e68 # 2025-09-05 2025-09-05 nfs/enfs: introduce is_enfs_debug() ChenXiaoSong <chenxiaosong@kylinos.cn>
	0e7a7ac73257 # 2025-09-05 2025-09-04 nfs/enfs: get rpc procedure number from rpc_procinfo in get_uuid_from_task() ChenXiaoSong <chenxiaosong@kylinos.cn>
	24f295baf843 # 2025-09-05 2025-09-01 sunrpc: do not set enfs transport in rpc_task_set_client() ChenXiaoSong <chenxiaosong@kylinos.cn>
	bc954e6ba5c8 # 2025-08-12 2025-08-12 nfs/enfs: make some functions static in enfs_multipath_client.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	5c582afec128 # 2025-08-12 2025-08-12 nfs/enfs: remove enfs_init() and enfs_fini() ChenXiaoSong <chenxiaosong@kylinos.cn>
	c591cbd93842 # 2025-08-12 2025-08-12 nfs/enfs: format get_ip_to_str() in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	c214f4604204 # 2025-08-12 2025-08-12 nfs/enfs: unlock uniformly at the end of function in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	7d7c14ce5591 # 2025-08-12 2025-08-12 nfs/enfs: support debugging ip and dns list ChenXiaoSong <chenxiaosong@kylinos.cn>
	ef21a71a781b # 2025-08-12 2025-08-12 nfs/enfs: fix error when showing dns list ChenXiaoSong <chenxiaosong@kylinos.cn>
	59da5fcc7897 # 2025-08-12 2025-08-11 nfs/enfs: fix alignment between struct rpc_clnt and rpc_clnt_reserve ChenXiaoSong <chenxiaosong@kylinos.cn>
	0b85eddf5ae7 # 2025-08-12 2025-08-07 nfs/enfs: set CONFIG_SUNRPC_ENFS=y by default ChenXiaoSong <chenxiaosong@kylinos.cn>
	068e87b7ffc2 # 2025-08-12 2025-08-07 nfs/enfs: fix memory leak of shard_view_ctrl when removing nfs module ChenXiaoSong <chenxiaosong@kylinos.cn>
	0f58edce8611 # 2025-07-30 2025-07-28 nfs/enfs: remove unnecessary shard_should_stop in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	11caad69b1bf # 2025-07-28 2025-07-28 nfs/enfs: remove enfs_uuid_debug in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	23ee6e77f816 # 2025-07-27 2025-07-27 nfs/enfs: remove usage of list_entry_is_head() in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	918127ac2167 # 2025-07-27 2025-07-09 sunrpc: remove redundant rpc_task_release_xprt() of enfs ChenXiaoSong <chenxiaosong@kylinos.cn>
	1b175bd74767 # 2025-07-27 2025-07-17 nfs/enfs: remove judgement about enfs_option in nfs_multipath_client_info_init() ChenXiaoSong <chenxiaosong@kylinos.cn>
	d11adecaa2cf # 2025-07-27 2025-07-18 nfs/enfs: remove nfs_multipath_client_info_free_work() ChenXiaoSong <chenxiaosong@kylinos.cn>
	fddc2e489dfb # 2025-07-27 2025-07-24 nfs/enfs: fix typos in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	a08dbac46462 # 2025-07-27 2025-07-24 nfs/enfs: remove unused functions in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	219d679b1436 # 2025-07-27 2025-07-24 nfs/enfs: make some functions static in shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	341daeb30f7a # 2025-07-27 2025-07-26 nfs/enfs: introduce DEFINE_PARSE_FH_FUNC to define parse_fh() ChenXiaoSong <chenxiaosong@kylinos.cn>
	ca593c48d1e1 # 2025-07-27 2025-07-26 nfs/enfs: fix memory leak when free view_table ChenXiaoSong <chenxiaosong@kylinos.cn>
	c91d7a809058 # 2025-07-27 2025-07-26 nfs/enfs: use DEFINE_CLEAR_LIST_FUNC to define enfs_clear_shard_view() ChenXiaoSong <chenxiaosong@kylinos.cn>
	2d5981287b67 # 2025-07-27 2025-07-26 nfs/enfs: introduce DEFINE_CLEAR_LIST_FUNC to define enfs_clear_fs_info() ChenXiaoSong <chenxiaosong@kylinos.cn>
	f42fc08b9416 # 2025-07-27 2025-07-25 nfs/enfs: fix memory leak in enfs_delete_fs_info() ChenXiaoSong <chenxiaosong@kylinos.cn>
	d6f01631a69c # 2025-07-27 2025-07-17 nfs/enfs: fix double free of multipath_client_info ChenXiaoSong <chenxiaosong@kylinos.cn>
	b29f941d7c64 # 2025-07-27 2025-07-24 nfs/enfs: fix null-ptr-deref in shard_update_work() ChenXiaoSong <chenxiaosong@kylinos.cn>
	69ccb9f7620d # 2025-07-26 2025-07-24 nfs/enfs: use enfs_log_error() instead of pr_err() in enfs ChenXiaoSong <chenxiaosong@kylinos.cn>
	de09a3d1076c # 2025-07-26 2025-07-23 nfs/enfs: use enfs_log_info() instead of pr_info() in enfs ChenXiaoSong <chenxiaosong@kylinos.cn>
	4fa937704cd7 # 2025-07-26 2025-07-23 nfs/enfs: cleanups in enfs/shard_route.c ChenXiaoSong <chenxiaosong@kylinos.cn>
	fac67ff637aa # 2025-07-26 2025-07-23 nfs/enfs: use enfs_log_debug() instead of pr_debug() to debug enfs ChenXiaoSong <chenxiaosong@kylinos.cn>
	28504d23f777 # 2025-07-26 2025-07-23 nfs/enfs: remove unused code in enfs/dns_internal.h ChenXiaoSong <chenxiaosong@kylinos.cn>
	74cbdf25fcf1 # 2025-07-26 2025-07-23 nfs/enfs: use enfs_log_debug() instead of dfprintk() to debug enfs ChenXiaoSong <chenxiaosong@kylinos.cn>
	e6faa11b2905 # 2025-07-26 2025-07-23 nfs: use dfprintk() to debug enfs ChenXiaoSong <chenxiaosong@kylinos.cn>
	9ec2dde4a003 # 2025-07-02 2025-07-02 sunrpc, nfs: CONFIG_ENFS should select CONFIG_SUNRPC_ENFS ChenXiaoSong <chenxiaosong@kylinos.cn>
	2b5eae5c990f # 2025-07-02 2025-07-02 sunrpc, nfs: fix build errors when CONFIG_SUNRPC_ENFS=m && CONFIG_ENFS=m && CONFIG_NFS=y ChenXiaoSong <chenxiaosong@kylinos.cn>
	53806d18641c # 2025-07-02 2025-07-01 nfs: fix build errors when CONFIG_ENFS=m && CONFIG_NFS_FS=y ChenXiaoSong <chenxiaosong@kylinos.cn>
	f4f81ee1ead7 # 2025-07-02 2025-07-01 nfs: fix enfs mount failure when CONFIG_ENFS=y ChenXiaoSong <chenxiaosong@kylinos.cn>
	# [[OLK-6.6]fix enfs bug](https://gitee.com/openeuler/kernel/pulls/16775/commits)
	ae72360a5e6b # 2025-06-27 2025-06-27 fix review issue 闫海涛 <yanhaitao2@huawei.com>
	9ef9b8c08d76 # 2025-06-24 2025-06-24 fix enfs bug 闫海涛 <yanhaitao2@huawei.com>
	# [[OLK-6.6][eNFS]add nfs feature to support multipath](https://gitee.com/openeuler/kernel/pulls/16028/commits)
	18e360871c3f # 2025-05-23 2025-05-23 add enfs feature 闫海涛 <yanhaitao2@huawei.com>
)

enfs_revert() {
	local element_count="${#enfs_patch_array[@]}"
	local count_per_line=1
	for ((index=0; index<${element_count}; index=$((index + ${count_per_line})))); do
		local commit=${enfs_patch_array[${index}]}
		git revert ${commit} --no-edit
		if [[ $? != 0 ]]; then
			echo "revert ${commit} fail!!!"
			return
		fi
	done
}

enfs_format_patch() {
	rm ${openeuler_patch_path} -rf
	mkdir ${openeuler_patch_path}
	cd ${openeuler_patch_path}

	local element_count="${#enfs_patch_array[@]}"
	local count_per_line=1
	for ((index=0; index<${element_count}; index=$((index + ${count_per_line})))); do
		local commit=${enfs_patch_array[${index}]}
		git format-patch -1 ${commit} --stdout > ${commit}.patch
	done
}

case "${operation}" in
"revert")
	enfs_revert
	;;
"format-patch")
	enfs_format_patch
	;;
"no-action")
	;;
*)
	echo "operation is wrong"
	exit
;;
esac

